# VCPI in EMM386

The Virtual Control Program Interface (VCPI) lets a 386 DOS extender use
protected mode while EMM386 is running. EMM386 already owns the processor's
paging and runs DOS in virtual-8086 mode (V86). A client asks EMM386 for
physical pages, supplies its own processor tables, and calls the server to
switch between the two environments. DOS remains the V86 environment; a
client returns there before making a DOS call.

VCPI is not required by ordinary EMS applications. It is also **not a
protection boundary**: a protected-mode VCPI client runs at ring 0. Use it
for trusted DOS software. It does not provide DPMI or Windows compatibility.

## Configuration

```dos
DEVICE=C:\DOS\HIMEM.SYS
DEVICE=C:\DOS\EMM386.SYS 1024 RAM
```

This requests 1 MiB of extended backing for EMS, enables VCPI, and supplies
UMBs. `RAM` is optional: VCPI is also on with EMS alone. The examples below
are alternatives for the **same** EMM386 line, not additional drivers.

| EMM386 arguments | Result |
|---|---|
| `1024` or `1024 VCPI` | EMS and VCPI; no UMB service. |
| `1024 RAM NOVCPI` | EMS and UMBs still work; VCPI detection fails. |
| `NOEMS` | UMBs only. The temporary [Windows startup vector](README.md#windows-31) offers no EMS or VCPI services. Adding `VCPI` does not override `NOEMS`. |

`VCPI` and `NOVCPI` are boot options. If both occur, the last of those two
wins. A working XMS provider is still required; enabling VCPI does not
give EMM386 another source of memory.

## Calling the server

**From DOS/V86:** use INT 67h with `AH=DEh` and the subfunction in `AL`.
Test **AH**, not the whole of AX: zero means success. For detection, first
establish that an EMS provider is installed before invoking its vector;
portable extenders can hold a LIM page to keep auto-mode providers active.
`AX=DE00h` returns `BX=0100h` here. A successful LIM version query alone is
not evidence of VCPI.

**From protected mode:** use the **32-bit far call** obtained from `DE01h`,
not INT 67h. This entry implements `DE03h`, `DE04h`, `DE05h` and `DE0Ch`.
The three page calls return normally, preserving the client's segment
registers. A successful mode switch transfers control instead of returning
to the following instruction.

| AX | V86 input | Successful result / effect |
|---|---|---|
| `DE00h` | None | `BH:BL` = major:minor version. |
| `DE01h` | `ES:DI` = 4 KiB page-table buffer; `DS:SI` = three consecutive client GDT slots | Installs the shared low mappings and descriptors. `DI` points past the last PTE written; `EBX` is the server entry offset in the first slot. |
| `DE02h` | None | `EDX` = physical base of the highest 4 KiB page this server could allocate, not the top of installed RAM. |
| `DE03h` | None | `EDX` = number of currently allocatable 4 KiB pages. |
| `DE04h` | None | `EDX` = physical byte address of one allocated 4 KiB page. This is **not** a pointer in the client's address space. |
| `DE05h` | `EDX` = physical address returned by `DE04h` | Releases the page. The low 12 bits are ignored; freeing a page not currently allocated by VCPI fails. |
| `DE06h` | `CX` = linear page number `0..255` | `EDX` = current physical base. This uses the live PTE, including EMS remapping; do not assume conventional addresses are identity-mapped. |
| `DE07h` | None | `EBX` = CR0. |
| `DE08h` / `DE09h` | `ES:DI` = eight DWORD slots indexed by debug register number | Read / write DR0-3, DR6 and DR7. Slots 4 and 5 are unused. This monitor does not allow `DE09h` to enable DR7 general-detect. |
| `DE0Ah` | None | `BX` / `CX` = master / slave PIC vector bases; normally `08h` / `70h`. |
| `DE0Bh` | `BX` / `CX` = new PIC bases; interrupts disabled | **Notifies** the monitor of a client-performed hardware remap. This call changes interrupt reflection, not the PIC hardware. |
| `DE0Ch` | `ESI` = linear address of the switch block; interrupts disabled | Loads the client's tables and transfers to its protected-mode entry. See below for the different return convention. |

Useful errors in `AH`: `84h` = function unavailable (`NOVCPI` with this EMS
driver); `8Fh` = unsupported subfunction; `88h` = no allocatable page;
`8Ah` = invalid release; `8Bh` = invalid low page or PIC mapping. In
`NOEMS`, INT 67h does not belong to this driver, so do not expect a
particular return code from it.

## Following a client into protected mode and back

1. **Establish shared mappings (`DE01h`).** Supply a page table and three
   GDT slots. Install this table as page table zero in the client directory.
   This server fills 256 PTEs (the first MiB), advances `DI` by 1,024 bytes,
   and clears PTE software bits 9-11 in the copy. Leave those mappings in
   place. A portable client uses the **returned DI**, not a hard-coded
   count. The three descriptors here are server code, server data and flat
   data. Keep the returned offset and the selector of the first slot as the
   far pointer. Do not substitute the monitor's internal selector numbers.
2. **Prepare the switch block.** Put it and the GDTR/IDTR pseudo-descriptors
   in shared low memory. CR3 is a **physical** address; the two pointers
   below are **linear** addresses. Confusing the two can fault at the switch.

   | Offset | Size | Value |
   |---|---:|---|
   | `00h` | 4 | Physical address of the client page directory |
   | `04h` | 4 | Linear address of the six-byte GDTR value |
   | `08h` | 4 | Linear address of the six-byte IDTR value |
   | `0Ch` | 2 | LDT selector (zero if unused) |
   | `0Eh` | 2 | Client TSS selector in its GDT |
   | `10h` | 4 + 2 | Protected-mode entry offset (EIP), then code selector (CS) |

3. **Enter (`INT 67h`, `AX=DE0Ch`).** With interrupts disabled, pass the
   block's linear address in `ESI`. The server saves its own tables, loads
   the client's CR3 and descriptor tables, clears the client's TSS busy
   bit before `LTR`, and jumps to the supplied entry. **Set up client
   SS:ESP and data selectors before enabling interrupts.** The inherited
   stack is only transition space.
4. **Return (`far call`, `AX=DE0Ch`).** Disable interrupts. Use a stack
   in shared low memory and a data selector with base zero covering that
   memory. Build a V86 IRET frame of **nine DWORDs**. In push order these
   are `GS, FS, DS, ES, SS, ESP, reserved-flags, CS, EIP`; the 32-bit
   far call itself puts its return address above them. The server discards
   that address, restores its CR3, GDT, IDT and task state, fills the flags
   slot, and executes `IRETD`. Execution resumes at the supplied DOS
   `CS:EIP` with **IF clear**. Re-enable interrupts before calling DOS.

The [guest client](../../tests/common/vcpi.asm) is a runnable example: it supplies
its own tables and stack, maps an allocated page, calls the protected-mode
allocator, returns to DOS, and repeats using the same client TSS.

## Memory and interrupt ownership

VCPI borrows **whole 16 KiB frames** from the existing LIM free list and
hands them out in **4 KiB quarters**. For example, when a client obtains the
first quarter of a previously free frame, LIM free space drops by 16 KiB,
but VCPI free space drops by only 4 KiB. The remaining three quarters are
available to VCPI. LIM gets the frame back only after its last quarter is
freed. `MEM` and `DE03h` are therefore not interchangeable measurements.

Only XMS-backed EMS frames **outside the ISA DMA exchange bank** are
eligible. The bank (up to 128 KiB) remains available to LIM, which can move
its contents when a DMA transfer needs contiguous memory. VCPI cannot move
a physical address already given to a client. For a small EMS pool this
can mean `DE03h` reports zero even with LIM pages free. The HMA,
conventional LIM frames, UMB backing and monitor workspace are also
excluded. Clients must free their own pages before exit.

For IRQ relocation, the client programs the PICs and tells the server the
new vector bases **without enabling interrupts between those operations**.
It must restore both the hardware and the server's view before exit.
This implementation requires distinct, eight-vector-aligned banks, avoids
CPU exception vectors except for the normal BIOS master, and rejects banks
covering INT 67h.

## Maintenance and verification

| Start here | Responsibility |
|---|---|
| [init.asm](memm/init.asm), [emm.asm](memm/emm.asm) | Parse the options and route `DEh` without changing ordinary LIM dispatch. PIC notifications must reach the monitor before V86 interrupt reflection. |
| [vcpi.asm](memm/vcpi.asm) | V86 and far-call entry points, shared PTEs, descriptor handoff, subpage ownership and relocated IRQ gates. |
| [allocmem.asm](memm/allocmem.asm), [emmfunct.c](emm/emmfunct.c) | Acquire the backing and maintain LIM's whole-frame free list. A VCPI-owned frame must never simultaneously appear on that list. |
| [tabdef.asm](memm/tabdef.asm), [vdmsel.inc](vdmsel.inc) | Monitor descriptors and IDT storage. The low mappings must cover code, data and stack throughout both CR3 changes. |

From the repository root, run `make` to refresh the distribution image,
then run `tests/test_qemu_ems` with one of these arguments:

| Test | What it checks on a QEMU 486 |
|---|---|
| `vcpi` | Default EMS configuration. Two protected-mode round trips, mapped data, IF on return, debug registers and invalid frees. With VCPI exhausted, LIM still supplies DMA frames; a floppy-sector read checks physical continuity and both live aliases. The guest releases the grants, verifies the counts, and also checks a real PIT interrupt at relocated vector `88h`. |
| `vcpiram` | The same client with `RAM NOVCPI VCPI`: explicit re-enabling, UMB grants, EMS and VCPI coexist. |
| `novcpi` | With `RAM VCPI NOVCPI`, VCPI detection fails while LIM still works. |
| `noems` | Explicit `VCPI` cannot override UMB-only mode or take over the previous INT 67h vector. |

These boots continue with a DOS disk workload and check the copied data.
They do not certify third-party extenders, every IRQ mapping or physical
hardware.

**Interface reference:** Phar Lap / Quarterdeck,
[Virtual Control Program Interface, version 1.0, June 12, 1989](https://www.hornet.org/code/hardware/pmode/vcpi.doc).
Section 4 describes the V86 INT 67h calls; section 5 describes calls made
through the protected-mode entry. In particular, the two `DE0Ch` calling
conventions are not interchangeable.
