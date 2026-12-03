

/*  MAPDMA.C   - Ensures DMA Xfer area is physically contiguous. Swaps pages 
 *               if necessary.
 *
 *  Date    Author      Comments
    8/12/88 JHB         updated comments, checking for sufficient pages
                        available in DMA_Pages[] before remappping

    8/18/88 JHB         if incoming parameters appear to be wrong or
                        if any unmapped page found in the transfer area assume 
                        the Address and Count registers do not have valid values
                        and hence return without swapping pages.
                        Removed IFDEF DEBUG code
 */

#include "../emm/emm.h"

#define DMA_DOWN 0x20
#define DMA_WORD 0x40              /* internal controller-width flag */
#define NO_ADDRESS (-1L)

#define HEX4K           0x1000
#define HEX16K          0x4000L
#define HEX64K          0x10000
#define HEX128K         0x20000
#define HEX256K         0x40000L
#define HEX1MB          0x100000L

#define ALIGN128K       ~0x1FFFFL
#define ALIGN64K        ~0x0FFFFL
#define ALIGN16K        ~0x03FFFL

/* macros 
 * PT(a)       - pte from index a
 * INDEX(a)    - index from Linear Adr
 * OFFSET(a)   - offset from Linear Adr
 * LIN2PHY(l)  - Physical Adr from Linear Adr
 * DosPhyPage  - consider 16K pages from 0 to 1MB. Let Page at 256K be page 0.
 * DOSPHYPAGE(a) - DosPhyPage for Adr in 1 MB range
 * PFT(a)      - pick up ith entry in pft386[] 
 */

#define PT(a)           (GetPte((unsigned)(a)))
#define INDEX(a)        ((((long)a)>>12) & 0x3FF)
#define OFFSET(a)       (((long)a) & 0xFFF)
#define LIN2PHY(l)      ((PT(INDEX(l)) & ~0xFFFL)+(long)OFFSET(l))
#define DOSPHYPAGE(a)   (((a)>>14)-16)
#define PFT(a)          (*(long *)(pft386+a))
/* Xlates DosPhyPage into an index in mappable_pages[]. */
extern char EMM_MPindex[];    /* index from 4000H to 10000H in steps of 16K */
extern struct mappable_page mappable_pages[];
extern long *pft386;
extern unsigned DMA_Pages[];
extern unsigned DMA_PAGE_COUNT;                 /* size of DMA_Pages[] */
extern short mappable_page_count;

/* routines imported from elimtrap.asm */
extern long GetPte(unsigned index);                  /* get a PT entry given index */
extern void SetPte(unsigned index, long entry);                       /* set a PT entry */
extern unsigned GetCRSEntry(unsigned window);   /* get CurRegSet entry for given EmmPhyPage */
extern long GetDMALinAdr(long physical);      /* Get Linear Adr for the DMA buffer */
extern void Exchange16K(long first, long second);                  /* exchange page contents */
static void SwapAPage(long linear, unsigned slot, unsigned frame);
static void UpdateUserPTE(long linear, unsigned frame);

/* 
 * SwapDMAPages()
 *    FromAdr - DMA Xfer addr
 *    Len - Xfer length
 *    mode - 8237 direction and internal channel width
 *    Returns the physical starting address, or NO_ADDRESS to mask the channel.
 *
 * Check whether the DMA Xfer area starting at FromAdr is contiguous in 
 * physical memory. If it isn't, make it contiguous by exchanging pages
 * with the DMA buffer.
 */

long SwapDMAPages(long StartAdr, long Len, unsigned mode)
{
   long mask = (mode & DMA_WORD) ? ALIGN128K : ALIGN64K;
   long low = StartAdr, high, linear, pte, physical;
   unsigned first, last, i, j, count, slot;
   unsigned frames[8];
   int window;

   if (StartAdr < HEX256K || StartAdr >= HEX1MB)
      return StartAdr;                  /* these banks are identity mapped */
   if (mode & DMA_DOWN)
      low -= Len - ((mode & DMA_WORD) ? 2 : 1);
   high = low + Len - 1;
   first = INDEX(low);
   last = INDEX(high);
   if ((low & mask) != (high & mask)) {
      /* Preserve native 8237 wraparound on identity-mapped memory. */
      for (i = first; i <= last; ++i) {
         linear = (StartAdr & mask) | (((long)i << 12) & ~mask);
         if ((PT(INDEX(linear)) & ~0xffeL) != (linear | 1))
            return NO_ADDRESS;
      }
      return StartAdr;
   }

   /* Use live PTEs for movable LIM windows and fixed UMBs alike. */
   pte = PT(first);
   if (!(pte & 1))
      return NO_ADDRESS;
   physical = (pte & ~0xfffL) + OFFSET(low);
   if ((physical & mask) == ((physical + Len - 1) & mask)) {
      pte = (pte & ~0xfffL) | 1;
      for (i = first+1; i <= last; ++i) {
         pte += HEX4K;
         if ((PT(i) & ~0xffeL) != pte)
            break;
      }
      if (i > last)
         return physical + (StartAdr - low);
   }

   /* Validate the complete exchange before changing any mapping. The
    * register pair can temporarily describe duplicate or unmapped frames. */
   linear = low & ALIGN16K;
   count = (unsigned)(((high & ALIGN16K) - linear) >> 14) + 1;
   for (i = 0; i < count; ++i) {
      window = EMM_MPindex[DOSPHYPAGE(linear)+i];
      if (window < 0)
         return NO_ADDRESS;
      frames[i] = GetCRSEntry(mappable_pages[window].physical_page);
      if (frames[i] == 0xffff)
         return NO_ADDRESS;
      for (j = 0; j < i; ++j)
         if (frames[j] == frames[i])
            return NO_ADDRESS;
   }

   /* Keep the original per-bank slot assignment for independent windows. */
   slot = (unsigned)((linear & ~mask) >> 14);
   if (slot + count > DMA_PAGE_COUNT)
      return NO_ADDRESS;
   physical = PFT(DMA_Pages[slot]) + (low - linear);
   if ((physical & mask) != ((physical + Len - 1) & mask))
      return NO_ADDRESS;
   for (i = 0; i < count; ++i, linear += HEX16K)
      if (frames[i] != DMA_Pages[slot+i])
         SwapAPage(linear, slot+i, frames[i]);

   return physical + (StartAdr - low);
}

/* Swap the 16K page(4 4K pages) at LinAdr with the kth DMA Page.
 * Update the Emm Data Structures to reflect this remapping.
 * Update the Page Table too.
 */
static void SwapAPage(long LinAdr, unsigned k, unsigned UserPFTIndex)
{
long DMAPhyAdr;
unsigned i, mapped;

/* UserPFTIndex was checked before the first exchange. */
/* exchange pft386 entries at UserPFTIndex and DMA_Pages[k] */

   DMAPhyAdr = PFT(DMA_Pages[k]);
   PFT(DMA_Pages[k]) = PFT(UserPFTIndex);
   PFT(UserPFTIndex) = DMAPhyAdr;

/* The exchange bank is in identity-mapped extended memory. Exchange its
 * contents once, then rebuild every live alias of either frame by index.
 * Saved contexts store indices and pick up the new addresses on restore. */
   Exchange16K(LinAdr, GetDMALinAdr(DMAPhyAdr));
   for (i = 0; i < mappable_page_count; i++) {
      mapped = GetCRSEntry(mappable_pages[i].physical_page);
      if (mapped == UserPFTIndex || mapped == DMA_Pages[k])
         UpdateUserPTE((long)mappable_pages[i].page_seg << 4, mapped);
   }
   
/* UserPFTIndex is present in DMA_Pages[] we should exchange the entries in
 * DMA_Pages[] */
   for (i = 0; i < DMA_PAGE_COUNT; i++)   {
      if (DMA_Pages[i] == UserPFTIndex)   {
         DMA_Pages[i] = DMA_Pages[k];
         break;
      }
   }

/* Now, DMA_Pages[k] has a different index into the pft386[] array */
   DMA_Pages[k] = UserPFTIndex; 
}

/* Update PT entry for LinAdr to map to pft386[UserPFTIndex] */
static void UpdateUserPTE(long LinAdr, unsigned UserPFTIndex)
{
unsigned index;
long pte;

   index = INDEX(LinAdr);

   pte = PFT(UserPFTIndex) & ~0xfff;   /* Pg Frame Adr in 20 MSBs */

   SetPte(index, pte);
   SetPte(index+1, pte+HEX4K);
   SetPte(index+2, pte+HEX4K*2);
   SetPte(index+3, pte+HEX4K*3);
}




