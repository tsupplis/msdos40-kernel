# HIMEM.SYS

The native driver provides XMS discovery, A20 control, HMA ownership and
extended-memory block allocation on AT-compatible systems. The distribution and full floppies carry HIMEM.SYS. SELECT copies it
to the chosen DOS directory. With the default directory, enable it in
CONFIG.SYS to load the relocatable DOS code into the HMA.

```ini
DOS=HIGH
DEVICE=C:\DOS\HIMEM.SYS
```

| Interface | Current behavior |
| --- | --- |
| DOS device initialization | Requires a 286 or later. Declines to install over an existing XMS provider. |
| INT 2Fh, AX=4300h / 4310h | Reports installation and returns the far XMS entry point. Unrecognized requests chain to the previous interrupt handler. |
| INT 2Fh, AX=4308h | Identifies the A20 handler without changing the gate: AL=43h, BL=1 (IBM AT keyboard controller), BH=1 (no extra hardware delay). The driver polls the gate itself. |
| XMS 00h | Returns XMS interface version 0200h in AX, HIMEM compatibility revision 0401h in BX and DX=1 if an HMA exists. Before the first grant, this is a BIOS size estimate. |
| XMS 01h / 02h | Request or release the whole HMA. Errors include 81h for a legacy conflict, 82h for A20 failure, 90h for insufficient memory, 91h for an existing owner and 93h for release without an owner. |
| XMS 03h / 04h | Acquire or release the global A20 hold. Repeated enables count once. Global disable returns BL=94h if the gate remains on. |
| XMS 05h / 06h | Acquire or release a local A20 hold. Holds nest. An unmatched release, counter overflow or controller failure returns BL=82h. |
| XMS 07h | Test physical address wrap and return AX=1 for on or AX=0 for off, with BL=0. |
| XMS 08h | Returns the largest new allocation in AX and total free KiB in DX. When all handles are in use, AX is zero. |
| XMS 09h / 0Ah | Allocate or free a block in KiB. A zero-length block uses one handle. |
| XMS 0Bh | Move an even number of bytes between two real-mode or XMS addresses. Either operand may be an unlocked handle. Overlap works in both directions. |
| XMS 0Ch / 0Dh | Lock or unlock a block. Lock returns its physical byte address in DX:BX. |
| XMS 0Eh / 0Fh | Read length, lock count and remaining handle count, or resize an unlocked block. |
| INT 2Fh, AX=4309h | Returns the descriptor table used by `MEM` to count allocated KiB. |
| Other XMS functions | Return AX=0, BL=80h (unimplemented). |

The assembled image is 3,048 bytes. DOS retains 2,864 bytes (179 paragraphs)
and discards the initialization code and diagnostics.

A20 control uses the IBM AT-compatible 8042 keyboard controller. The first
hold records whether HIMEM enabled the gate. The last release restores that
state. A local enable returns with A20 on so its caller can access the HMA.
Interrupt clients must pair their own enable and disable before returning.
Each hardware request has a bounded wait and checks physical address
wrap before committing ownership. Once the output-port command is issued,
HIMEM gives a slow controller a second wait for its data byte. A controller
that stays busy returns error 82h. Machines requiring a different gate
mechanism will need a separate hardware handler.

The first non-version XMS call hooks INT 15h to preserve A20 across BIOS
block moves. BIOS size queries continue to chain until the first successful
pool reservation, then return zero. HIMEM checks the VDISK and RAMDRIVE
signatures when reserving the pool and again at the first HMA grant if the
pool was reserved earlier. A late conflict blocks new allocations, locks,
A20 acquisitions and A20 queries. Existing clients can still release A20
holds, inspect their handles, unlock them and free them.

On a 286 the physical address ceiling is 16 MiB. With at least 64 KiB
of extended RAM, the HMA reservation occupies the first 64 KiB above
1 MiB and the block pool starts at physical address 110000h. Smaller
ranges can supply blocks from 100000h and cannot supply an HMA.

The driver has 16 stable handles. Allocation takes the first contiguous
gap large enough for the request. A locked block keeps its address until
its final unlock. Resize can shrink a block, grow it into the adjacent
gap or give an empty handle its first extent. Growth that would require
moving live data returns A0h and preserves the existing block.

Function 0Bh validates both ranges before writing. It pins the operands
for the duration of the call and copies up to 4 KiB per BIOS transfer.
Handle zero selects a segment:offset address. A firmware error stops the
move and releases both pins. Earlier chunks may already have been copied.

For overlaps less than 32 bytes apart, each chunk travels through a
256-byte resident buffer so the BIOS always sees disjoint ranges. A
nested move uses its own 32-byte stack buffer while that buffer is busy.
Moving 8,196 bytes by one byte takes 66 BIOS calls, down from 514.

## Integration

* `kernel/bios/fcbload.asm` already discovers XMS, requests the HMA with
  DX=FFFFh and enables A20 locally. It releases the HMA if the enable fails.
  Its conventional-memory gateway enables A20 on entry to high code and
  releases its hold on return.
* `kernel/umbs/umbs.asm` can provide UMBs independently. Load HIMEM first
  and UMBS second to expose both through the same XMS entry. UMBS alone
  advertises a provider, so reversing that order leaves UMBS in charge.
  UMBS handles XMS 10h by giving DOS whole mapped ranges. DOS manages
  allocations within them. Direct XMS 11h release is unsupported.
* HIMEM initialization messages come from `messages/usa-ms.msg`.
  `NOSRVBLD` generates the assembler include from `himem.skl`, as for
  XMAEM. Only the discardable initialization module includes the messages.
* PCEHIMEM delegates XMS services to the emulator. Its guest shim and host
  implementation carry GPLv2 notices. It serves as a behavioral reference.
  The native driver is independently written under the repository's MIT
  license.

Run `make regression` for the XT and AT coverage. The [XT test](../../tests/test_pce_himem)
checks discovery and the PCEHIMEM version and HMA response. The
[286 test](../../tests/test_pce_himem_at) checks both UMBS load orders,
physical A20 wrap, nested holds, busy controller handling, HMA ownership,
RAMDRIVE conflicts, BIOS block moves and DOS placement. It compares available
conventional memory on otherwise identical low and high boots.
The [installation test](../../tests/test_pce_install) runs SELECT on a
scratch disk and checks HELP and DOS placement after reboot.

The same target runs a [32 MiB machine](../../tests/test_qemu_himem)
to verify the XMS driver's 24-bit limit. The machine needs more address
space than a 286 provides.

The one-off 80386 regression passed all 23 AT cases on DOSBox-X 2026.10.01
with `core=normal`, `cputype=386` and the full release floppy. A guest
probe toggled EFLAGS.AC on the 486 control and confirmed it stayed clear
on the 386. The kernel layout probe also confirmed placement in the HMA.
The tests reported results through port E9h. For the busy-controller case,
a guest trace supplied 65,536 busy status reads. Hardware testing is deferred.

Block tests cover fragmentation, exhaustion, zero-size handles, nested
locks, failed growth and re-entry during the BIOS reservation. A BIOS
block move writes and reads back a word at the returned physical address.
The function 0Bh probe checks transfers across 64 KiB, overlapping ranges,
nested calls, and cleanup after BIOS failures with DOS low, DOS high and
UMBS chaining. The 24-bit ceiling test copies the last addressable word.

## Phase 8: extended-memory driver compatibility

Loading HIMEM and claiming the XMS pool are separate events. Until the first
reservation, a driver can take memory from the top of the BIOS range and
reduce the size reported by INT 15h/88h. HIMEM then sees the reduced range.
After reservation, HIMEM reports zero through that BIOS call.

| Driver and mode | Observation on the QEMU 486 with 8 MiB |
| --- | --- |
| RAMDRIVE /E | Load an XMS manager first. Each instance allocates its own block. Conventional mode needs no manager. RAMDRIVE /A uses EMS. |
| SMARTDRV | An IDE cache uses XMS by default or EMS with /A. The track buffer stays in conventional memory and fits within one physical 64 KiB DMA page. |
| EMM386 | Load HIMEM first. EMM386 allocates and locks its EMS and monitor backing through XMS, including when a previous client has already claimed the pool. Without an XMS manager EMM386 declines to install. |
| XMAEM and XMA2EMS | XMAEM sizes its backing memory through INT 15h/88h. XMA2EMS has an XMA adapter path and can reduce the BIOS memory report. The test machine lacked a supported system unit and adapter, so neither installed. |

See the [EMM386 regression cases](../memm/README.md#regression) for held-block
integrity, EMS mapping and failed-install cleanup.
