	page 58,132
;******************************************************************************
	title	ALLOCMEM - allocate memory for EMM Pages Pool
;******************************************************************************
;
;   (C) Copyright MICROSOFT Corp. 1986
;
;	Title:	MEMM.EXE - MICROSOFT Expanded Memory Manager 386 Driver
;
;	Module: AllocMem - allocate memory for EMM Pages Pool
;
;	Version: 0.05
;
;	Date:	May 24,1986
;
;******************************************************************************
;
;	Change Log:
;
;	DATE	 REVISION	Description
;	-------- --------	--------------------------------------------
;	05/24/86 Original
;	06/28/86 0.02		code read changes to various routines
;	07/05/86 0.04		Changes due to segment re-org
;	07/06/86 0.04		Made EXT_RES a define
;	07/06/86 0.04		Changed to DGROUP assume
;	07/10/86 0.05		added NOHIMEM flag
;	06/02/88 pc		change from VDISK allocation to INT-15 method
;	07/26/88 isp		completed work in changing over to int15 alloc
;
;   Functional Description:
;	The EMS physical-page table and the relocated monitor both retain
;	physical addresses. Obtain one XMS block and keep it locked while the
;	driver is installed. The layout, in increasing physical addresses, is:
;
;	    aligned EMS pages | UMB backing | LIM tables | relocation | GEMMIS
;	    The UMB backing and GEMMIS record are only for RAM and NOEMS.
;	    NOEMS omits both EMS pages and LIM tables.
;
;	The XMS manager owns the HMA and the remaining extended memory.
;	SysAlloc accounts separately for conventional pages used by LIM 4.0.
;
;******************************************************************************
.lfcond
.386p
	include vdmseg.inc
	include emm386.inc
	include emmdef.inc

	public	AllocMem, DeallocMem
	public	xbase_addr_l, xbase_addr_h, ext_size, sys_size

XMS_INSTALLED	equ	4300h		; INT 2Fh multiplex functions
XMS_GET_ENTRY	equ	4310h
XMS_QUERY	equ	08h		; XMS far entry functions (AH)
XMS_ALLOC	equ	09h
XMS_FREE	equ	0ah
XMS_LOCK	equ	0ch
XMS_UNLOCK	equ	0dh

DMA_BANK_KB	equ	128		; 16-bit ISA DMA address counter wraps here
PHYSICAL_LIMIT	equ	1000000h	; exclusive limit of 24-bit move descriptors

_DATA	segment
	extrn	pool_size:word
	extrn	msg_flag:word
	extrn	umb_requested:byte

xbase_addr_l	dw	0	; consecutive low word and high byte read by
xbase_addr_h	db	0	; InitEPG as one 24-bit physical address
ext_size	dw	0	; XMS-backed EMS pages, in KiB
sys_size	dw	0	; mappable conventional memory, in KiB
_DATA	ends

R_CODE	segment
	public	GemAddress
GemAddress	dd	0		; physical address, zero for EMS alone
R_CODE	ends

LAST	segment
	assume	cs:LAST, ds:DGROUP, es:nothing
	extrn	mappable_segs:byte
	extrn	memreq:near, pool_initialise:near
	extrn	PlanUmb:near, umb_physical:dword
	extrn	umb_first_seg:word, umb_span_kb:word
	extrn	XmsReleaseError:byte
	extrn	lim_frs:byte, lim_bytes:abs
	public	lim_physical, CopyLimTables
lim_physical	dd	0
lim_move	label	byte			; XMS move descriptor, source = conventional
		dd	lim_bytes
		dw	0
		dw	offset LAST:lim_frs, seg LAST
lim_handle	dw	0
lim_offset	dd	0

; The immutable Windows mapping record follows the relocation pool, so it
; survives even when DOS discards LAST or the BIOS declines relocation.
	extrn	GemTable:byte, GemBytes:abs
	public	CopyGem
gem_move	dd	GemBytes
		dw	0
		dw	offset LAST:GemTable, seg LAST
gem_handle	dw	0
gem_offset	dd	0

; Only failed installation needs to undo the lock. On successful installation
; DOS discards LAST; the physical addresses, not this bookkeeping, are resident.
NO_BLOCK	equ	0
BLOCK_ALLOCATED	equ	1
BLOCK_LOCKED	equ	2
xms_state	db	NO_BLOCK
xms_handle	dw	0
xms_entry	dd	0
reloc_kb	dw	0		; MEMREQ's workspace estimate

;******************************************************************************
; AllocMem - acquire extended backing before initializing the EMS tables.
; Entry: DS = DGROUP, pool_size = requested EMS KiB (whole logical pages).
; Exit:  pool_size includes mappable conventional pages on success. On
;        failure msg_flag contains a fatal bit; Init_MEMM386 calls DeallocMem.
; Uses:  flags only.
;******************************************************************************
AllocMem	proc	near
	pushad
	push	es

	mov	ax,XMS_INSTALLED
	int	2fh
	cmp	al,80h
	je	AM_get_entry
	or	[msg_flag],NO_XMS_MSG
	jmp	short AM_exit
AM_get_entry:
	mov	ax,XMS_GET_ENTRY
	int	2fh
	mov	word ptr cs:[xms_entry],bx
	mov	word ptr cs:[xms_entry+2],es

	cmp	[umb_requested],0
	je	AM_size
	call	PlanUmb			; reserves windows before EMS enumerates them
	jnc	AM_size
	or	[msg_flag],NO_UMB_MSG
	jmp	short AM_exit
AM_size:
	call	xbuf_chk
	jc	AM_no_memory
	call	ExtAlloc
	jc	AM_no_memory
	cmp	[umb_requested],UMB_NOEMS
	je	AM_exit			; no conventional pages in a LIM pool either
	call	SysAlloc
	jmp	short AM_exit
AM_no_memory:
	or	[msg_flag],MEM_ERR_MSG
AM_exit:
	pop	es
	popad
	ret
AllocMem	endp

;******************************************************************************
; xbuf_chk - fit EMS, optional UMB backing and relocation in a single block.
; Entry: DS = DGROUP, xms_entry is valid.
; Exit:  CF clear: DX = KiB to allocate, ext_size = EMS portion in KiB.
;        CF set: fixed reservations do not fit, or EMS mode has no page left.
; Uses:  AX, BX, CX, DX, flags.
;******************************************************************************
xbuf_chk	proc	near
	call	memreq
	mov	cs:[reloc_kb],cx
	mov	ah,XMS_QUERY
	call	cs:[xms_entry]		; AX = largest contiguous free block, KiB
	mov	dx,cs:[reloc_kb]
	cmp	cs:[umb_span_kb],0
	je	xb_ems
	add	dx,cs:[umb_span_kb]
	add	dx,DMA_BANK_KB + 1	; alignment and one KiB for GEMMIS
	cmp	[umb_requested],UMB_NOEMS
	jne	xb_ems
	cmp	ax,dx			; CF = insufficient XMS, including query failure
	ret
xb_ems:
	add	dx,LIM_TABLE_KB
	add	dx,EMS_PAGE_KB		; lock address need not be page aligned
	sub	ax,dx
	jbe	xb_too_small
	and	ax,NOT (EMS_PAGE_KB-1)
	jz	xb_too_small
	cmp	ax,[pool_size]
	jae	xb_size_ok
	mov	[pool_size],ax
	or	[msg_flag],SIZE_ADJ_MSG
xb_size_ok:
	mov	ax,[pool_size]
	mov	[ext_size],ax
	add	dx,ax
	clc
	ret
xb_too_small:
	stc
	ret
xbuf_chk	endp

;******************************************************************************
; ExtAlloc - acquire and partition the XMS block sized by xbuf_chk.
; Entry: DS = DGROUP, DX = block size in KiB.
; Exit:  CF clear: xbase_addr identifies EMS, umb_physical the following UMB
;        backing, and Pool_Initialise has the remaining relocation workspace.
;        CF set: none of these regions may be used.
;        xms_state records exactly which resources DeallocMem must release.
; Uses:  EAX, EBX, ECX, EDX, flags.
;******************************************************************************
ExtAlloc	proc	near
	mov	ah,XMS_ALLOC
	call	cs:[xms_entry]
	cmp	ax,1
	jne	EA_failed
	mov	cs:[xms_handle],dx
	mov	cs:[xms_state],BLOCK_ALLOCATED
	mov	ah,XMS_LOCK
	call	cs:[xms_entry]		; DX:BX = physical byte address
	cmp	ax,1
	jne	EA_failed
	mov	cs:[xms_state],BLOCK_LOCKED

; Check the full-width address before rounding or storing the 24-bit base.
; Whole 16 KiB boundaries also keep EMS pages from straddling a DMA boundary.
	movzx	eax,dx
	shl	eax,16
	mov	ax,bx
	cmp	eax,PHYSICAL_LIMIT
	jae	EA_failed
	mov	cs:[lim_offset],eax	; lock base, for the block-relative XMS move
	mov	cs:[gem_offset],eax
	cmp	[umb_requested],UMB_NOEMS
	je	EA_umb
	add	eax,EMS_PAGE_BYTES-1
	and	eax,NOT (EMS_PAGE_BYTES-1)
	cmp	eax,ABOVE_HMA
	jb	EA_failed
	mov	ebx,eax
	mov	[xbase_addr_l],bx
	shr	ebx,16
	mov	[xbase_addr_h],bl
	movzx	edx,[ext_size]
	shl	edx,10
	add	eax,edx
	cmp	cs:[umb_span_kb],0
	je	EA_workspace
EA_umb:
	; Preserve guest bits 0..16, so a legal 64/128 KiB DMA transfer
	; through a UMB cannot wrap the physical controller address counter.
	movzx	ecx,cs:[umb_first_seg]
	shl	ecx,4
	sub	eax,ecx
	add	eax,DMA_BANK_KB*1024-1
	and	eax,NOT (DMA_BANK_KB*1024-1)
	mov	edx,eax
	add	edx,UMB_FIRST*16	; MapUmb walks from UMB_FIRST, gaps included
	mov	cs:[umb_physical],edx
	add	eax,ecx			; first selected window's physical address
	cmp	eax,ABOVE_HMA
	jb	EA_failed
	movzx	edx,cs:[umb_span_kb]
	shl	edx,10
	add	eax,edx
EA_workspace:
	cmp	[umb_requested],UMB_NOEMS
	je	EA_monitor
	mov	cs:[lim_physical],eax	; EMS and UMB backing both end on a page
	sub	eax,cs:[lim_offset]
	mov	cs:[lim_offset],eax
	mov	eax,cs:[lim_physical]
	add	eax,LIM_TABLE_KB*1024
EA_monitor:
	movzx	ecx,cs:[reloc_kb]
	mov	edx,ecx
	shl	edx,10
	add	edx,eax
	cmp	cs:[umb_span_kb],0
	je	EA_limit
	push	es
	push	seg R_CODE
	pop	es
	mov	es:[GemAddress],edx
	pop	es
	neg	cs:[gem_offset]
	add	cs:[gem_offset],edx
	add	edx,1024
EA_limit:
	cmp	edx,PHYSICAL_LIMIT	; the last usable byte must fit, too
	ja	EA_failed

	call	pool_initialise
	clc
	ret
EA_failed:
	stc
	ret
ExtAlloc	endp

; Copy the initialized LIM image before DOS discards LAST. Independent of
; the optional BIOS move: even the low paging-table fallback uses XMS here.
CopyLimTables proc near
	mov	ax,cs:[xms_handle]
	mov	cs:[lim_handle],ax
	mov	si,offset LAST:lim_move
	jmp	short CopyBlock
CopyLimTables endp

CopyGem	proc	near
	mov	ax,cs:[xms_handle]
	mov	cs:[gem_handle],ax
	mov	si,offset LAST:gem_move
CopyBlock:
	push	ds
	push	cs
	pop	ds
	mov	ah,0bh
	call	cs:[xms_entry]
	pop	ds
	cmp	ax,1
	je	CLT_done
	or	[msg_flag],MEM_ERR_MSG
CLT_done:
	ret
CopyGem	endp

;******************************************************************************
; DeallocMem - unwind a failed installation, in reverse acquisition order.
; Entry: called even if the CPU check or XMS discovery failed. Do not execute
;        a 386 instruction or call XMS unless there is a block to release.
; Exit:  no block owned, or a diagnostic if the provider refuses cleanup.
; Uses:  flags only.
;******************************************************************************
DeallocMem	proc	near
	cmp	cs:[xms_state],NO_BLOCK
	je	short DM_done		; also reached on an unsupported CPU
	push	ax
	push	bx
	push	dx
	mov	dx,cs:[xms_handle]
	cmp	cs:[xms_state],BLOCK_LOCKED
	jne	DM_free
	mov	ah,XMS_UNLOCK
	call	cs:[xms_entry]
	cmp	ax,1
	jne	DM_failed
	mov	cs:[xms_state],BLOCK_ALLOCATED
DM_free:
	mov	dx,cs:[xms_handle]
	mov	ah,XMS_FREE
	call	cs:[xms_entry]
	cmp	ax,1
	jne	DM_failed
	mov	cs:[xms_state],NO_BLOCK
	jmp	short DM_restore
DM_failed:
	push	ds
	push	cs
	pop	ds
	mov	dx,offset LAST:XmsReleaseError
	mov	ah,09h
	int	21h
	pop	ds
DM_restore:
	pop	dx
	pop	bx
	pop	ax
DM_done:
	ret
DeallocMem	endp

;******************************************************************************
;
;	SysAlloc - account for mappable system memory in the LIM 4.0 pool.
;
;	entry:	DS pts to DGROUP
;	exit:	sys_size = mappable conventional KiB, also added to pool_size.
;	used:	none.
;
;	written:   ISP 07/28/88 This allocates the system memory from 0000H
;				to A000h to the EMM pool. This is for the LIM
;				4.0 implementation.
;
;******************************************************************************

SysAlloc	proc	near
;
	push	ax
	push	bx
	push	cx
;
; find end of memory reported by bios int 12 and round this to upper 16k.
;
	int	12h
	add	ax,0000fh	    ;
	and	ax,0fff0h	    ; round it 16k figure
;
; convert this to the a page #
;
	shr	ax, 4		    ; number of 16k pages
;
; start search for pages which can be reclaimed from the system mem. region
;
	mov	cx,ax		    ; number of pages from pg0 to be examined
	mov	[sys_size],0	    ; initialise the system memory allocate
	xor	bx,bx		    ; page #

	jcxz	find_sys_done
find_sys_page:
	cmp	cs:mappable_segs[bx], PAGE_MAPPABLE
	jne	find_next_sys
	add	[sys_size],16	    ; page found add 16k to system mem size
find_next_sys:
	inc	bx
	loop	find_sys_page
find_sys_done:

	mov	ax,[sys_size]	    ; find the total memory found
	add	[pool_size],ax	    ; add this to the pool size

;
	pop	cx
	pop	bx
	pop	ax
	ret

SysAlloc	endp

LAST	ends				; End of segment
	end				; End of module
