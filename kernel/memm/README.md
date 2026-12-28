# EMM386.SYS

EMM386 uses 386 paging to expose expanded memory through the EMS page frame. Load an XMS manager first. To request 1 MiB of EMS and use it for DOS disk buffers, add these lines to `CONFIG.SYS`:

```dos
DEVICE=C:\DOS\HIMEM.SYS
DEVICE=C:\DOS\EMM386.SYS 1024
BUFFERS=64 /X
```

The driver selects a 64 KiB EMS page frame automatically unless an `M` option specifies its location. An explicit frame must be usable in full; the driver refuses installation rather than overriding an exclusion or hardware reservation.

## Using upper memory

Add `RAM` to provide XMS upper memory blocks (UMBs) without disabling EMS. Add `DOS=UMB` if DOS should use those blocks for `DEVICEHIGH` and `LOADHIGH`:

```dos
DOS=UMB
DEVICE=C:\DOS\HIMEM.SYS
DEVICE=C:\DOS\EMM386.SYS 1024 RAM
```

Load EMM386 itself with `DEVICE`, not `DEVICEHIGH`. DOS needs a UMB large enough for the entire driver file **before** it calls the driver. HIMEM alone does not provide UMBs, and EMM386 cannot use the ones it is about to create. Use `DEVICEHIGH` for drivers that follow it.

Use `DOS=HIGH,UMB` instead to place the DOS kernel in the HMA as well. With either `RAM` or `NOEMS`, HIMEM retains control of the HMA; EMM386 does not claim it for its own use.

Use `DEVICE=C:\DOS\EMM386.SYS NOEMS` instead if applications do not need expanded memory. `NOEMS` provides UMBs without reserving a 64 KiB frame or allocating EMS pages. It takes precedence over `RAM`, an EMS size or a frame selection. Outside an Enhanced Mode session, the monitor leaves INT 67h unchanged and keeps `EMMXXXX0` hidden. `DEVICEHIGH` and `LOADHIGH` still work with `DOS=UMB`; `BUFFERS /X` cannot use EMS in this mode.

### Include and exclude ranges

`I=mmmm-nnnn` and `X=mmmm-nnnn` take four-digit hexadecimal segments from `A000` to `FFFF`. Both endpoints are inclusive and round **down** to a 4 KiB page boundary. For example, `I=CCF1-CD20 X=CD70-CD99` requests pages `CC00` and `CD00`, then excludes `CD00`. Reversing the switches has the same effect: `X` always wins. Other usable pages remain eligible. The original `X:start-end` spelling also works, including its conventional-memory exclusions for LIM.

The [UMB service](memm/umb.asm) uses safe pages at segments `C000`–`DFFF`. `I` cannot override video, BIOS, detected adapter ROM or occupied RAM. The remaining non-excluded contents of each candidate 16 KiB window must be uniformly `00` or uniformly `FF`. With `RAM`, an explicit safe inclusion reserves the page for UMBs before the EMS frame is chosen. With `NOEMS`, all safe non-excluded pages are already UMB candidates. With neither mode, `I` does not enable UMBs or force occupied memory into EMS.

An excluded or UMB-reserved 4 KiB page makes its whole 16 KiB LIM window unavailable to EMS. The other safe pages in that window can still be granted as UMBs.

XMS function `10h` grants contiguous blocks rounded up to 4 KiB; `11h` releases a grant by its original segment. Other XMS functions go to the previous manager. If no eligible page remains, or a previous manager already handles UMBs, both `RAM` and `NOEMS` refuse installation and leave DOS and the previous manager running. Omit both options for EMS alone.

## Compatibility and memory ownership

The [allocator](memm/allocmem.asm) locks one contiguous XMS block. It holds aligned EMS pages, optional UMB backing, the LIM tables when EMS is enabled, and the monitor's [relocation pool](memm/extpool.asm). UMB modes reserve one extra KiB at the end for the Windows import record. If space is tight, only the EMS request can shrink, in whole 16 KiB pages. All regions must be above the HMA and end at or below 16 MiB (exclusive end).

EMS-only and `RAM` use two 4 KiB XMS pages for the 255 handle records, handle names, saved maps, and 16 alternate register sets. The protected-mode LIM dispatcher and DMA lookup access them through a private data selector, not through a UMB. `NOEMS` does not reserve those pages or install the mapping. The initial table contents in the driver file are discarded after installation.

The monitor moves its paging tables, 386 task-state segment (TSS), and 512-byte LOADALL buffer into that locked block before returning unused conventional memory to DOS. The buffer follows the 8 KiB I/O permission bitmap and its terminator. Both LOADALL handlers reach it through the TSS data selector. The hardware TSS limit ends at the terminator. If the BIOS declines the move, all three structures remain in conventional memory.

The 512-byte interrupt stack stays resident. The separate 1 KiB EXE startup stack lives in the discardable part of the driver: `DEVICE=` does not use it, and EXE startup uses it only until the installer terminates and stays resident.

If no XMS manager is installed, or the backing cannot be obtained or addressed, DOS continues without EMM386. Failed installation releases any acquired lock and block. There is no fallback to claiming memory through the BIOS.

In both `RAM` and `NOEMS`, UMB backing covers the span from the first to the last eligible page (including any intervening holes), plus 128 KiB of alignment space. Only eligible pages are mapped. Preserving the low 17 address bits keeps a legal contiguous UMB transfer in the same 64/128 KiB DMA bank. Unlike a movable LIM window, a UMB uses its fixed page-table mapping for DMA.

The [DOS 5.0 compatibility project](https://github.com/tsupplis/msdos40-kernel/issues/22) extends the existing monitor, not the DOS kernel:

- **VCPI 1.0:** enabled with EMS (including `RAM`); use `NOVCPI` to disable it without losing EMS. `NOEMS` remains UMB-only. See the [VCPI guide](VCPI.md) for configuration, register contracts, a protected-mode round trip, memory ownership and test coverage.
- **LIM 4.0:** the [public API probe](../../tests/common/lim40.asm) exercises the existing [dispatcher](emm/emmdisp.asm) through INT 67h. The regression boots check allocation and accounting, named handles, single and multiple mappings, full and partial map save/restore, map-and-jump/call, cross-page move/exchange, and OS/E access control. `49h`/`4Ah` return unsupported rather than emulating hardware registers; the driver advertises volatile handles only and no dedicated DMA register sets. These are source-based functional checks, not independent certification of every subfunction, memory layout or error path. VCPI (`DEh`) and Windows clients are outside this audit.

## Windows 3.1

See the [Windows 3.1 compatibility matrix](../../README.md#windows-31-compatibility)
for tested configurations. For Standard Mode with EMM386, leave VCPI
enabled and use `1024 RAM` if you need UMBs.

Manual test with Windows 3.10.103 on a QEMU 11.1.4 486 with 8 MiB, VGA,
`BUFFERS=20` and `FILES=80 /L`. Check the mode in Program Manager's About
dialog, save `win31 ok` in Notepad, exit to DOS and verify the eight bytes.
With HIMEM alone, two Enhanced Mode DOS sessions kept separate current
directories and VERIFY settings across switches. With DOS high, a raw
console read preserved Ctrl-Z between two ordinary characters.

The [DOS kernel](../dos/win386.asm) gives Windows DOSMGR the resident
kernel offsets and per-session data ranges at startup. DOS preserves
the VM identifier and polls raw console input on request, even with code
in the HMA. `tests/run_tests c_win386` checks startup, patch requests and
shutdown without Windows. It also switches between two partial reads of
`CON` to verify that each session keeps its line and read position.

With `EMM386.SYS 1024`, Windows can take control of the processor while
EMS is idle. After the startup broadcast (`INT 2Fh/1605h`), its loader
calls the [EMM386 entry point](memm/elimfunc.asm) with `AX=0101h`.
The driver leaves V86 mode and keeps its XMS backing locked. The shutdown
broadcast (`1606h`) restores paging and EMS. Live EMS handles, including
`BUFFERS /X`, and allocated VCPI pages prevent the handoff.

`RAM` and `NOEMS` use the [Windows 3.1 V86 callback](https://dos-help.soulsphere.org/ddag31qh.hlp/Interrupt_2Fh_Function_1605h.html).
The driver builds a [GEMMIS 1.10 import record](https://files.mpoli.fi/unpacked/software/programm/general/inter54b.zip/interrup.f)
from the UMB page mappings at installation. Grants and releases leave
those mappings fixed. Windows must read the address from `EMMXXXX0`
(`INT 21h/4402h`, subfunction 1, six bytes) before disabling V86.
The callback restores paging on exit. The shutdown broadcast also
handles cancelled startup. Live EMS and VCPI allocations still block
the switch.

On the [return to real mode](memm/rrtrap.asm), EMM386 restores the guest
stack before re-enabling non-maskable interrupts. A six-byte `IRET` frame
restores the return address and flags together.

For detection, `NOEMS` temporarily publishes `EMMXXXX0` and an INT 67h
stub. It restores the prior vector and device name on shutdown. In a
DOS-low test, a client held all 80 KiB of UMBs across `WIN /3`. All 20
pages mapped to their original physical pages in Program Manager and
retained their contents after exit. With `DOS=HIGH,UMB`, Windows remapped
three pages in the NOEMS run. The resident driver stayed mapped. For
both `RAM` and `NOEMS`, `DEVICEHIGH=XMSHOLD.SYS` and `LOADHIGH EMSUMB`
confirmed upper-memory placement before and after `WIN /3`.

## Regression

From the repository root, run `tests/test_qemu_ems MODE`. The harness verifies that the on-image drivers match the build and boots a QEMU 486.

| Mode | Guest assertion |
|---|---|
| `active`, `low` | With native HIMEM, two EMS pages mapped into the same window retain distinct data. A named handle can be found and released. DOS recovers from a read error and the copied file persists byte for byte with `BUFFERS /X` or `/X /L`. |
| `winems`, `winram`, `winnoems` | With DOS high, the [handoff probe](../../tests/common/emswin.asm) checks two suspend/resume cycles, A20 and restored services. Live EMS or VCPI pages must block suspension. UMB cases check cancellation, truncated queries, INT 67h, stack and interrupt state. While paging is off, BIOS reads follow the GEMMIS descriptors to verify a distinct signature on each of 4 RAM or 20 NOEMS pages. |
| `winpartial` | Exclude `CC00` and `CD00` in the first 16 KiB NOEMS window. Check that the import record maps only `CE00` and `CF00` there and verify all 18 granted pages before and after resuming V86. |
| `held` | [XMSHOLD](../../tests/common/xmshold.asm) claims and fills an 8 KiB XMS block and the HMA before EMM386 loads. Before and after the EMS workload, the [probe](../../tests/common/emsheld.asm) checks every word, verifies that a second HMA request is refused, and checks guest `ESI`, `ECX` and direction after trapped `OUTSB`/`OUTSW`, including zero-count `REP`. |
| `noxms` | No provider: DOS reaches the guest probe without an EMS device. |
| `rollback` | A test-only XMS entry performs a real HIMEM lock but reports an extent crossing 16 MiB. DOS boots without EMS; free XMS returns to its pre-install value and the earlier client's XMS and HMA data remain intact. |
| `limcopyfail`, `gemcopyfail` | Reject the XMS copy of the LIM tables or the NOEMS import record. DOS must boot without EMS, recover the full pre-install free XMS, and preserve the earlier client's data. |
| `ptfallback` | A test driver declines the BIOS move of EMM386's page tables. DOS must boot with the low tables, complete the EMS disk workload, and preserve the earlier client's XMS block and HMA. |
| `umb` | `RAM` with one free upper window: grants retain data across EMS remapping, do not overlap other LIM windows, reject invalid releases, and can be reused as one grant. A BIOS floppy read across two 4 KiB UMB pages must match the conventional-memory read byte for byte. |
| `umbhigh` | With `DOS=UMB`, the running `LOADHIGH` probe verifies its own code segment and a `DEVICEHIGH` driver's resident interrupt vector are both in upper memory. |
| `umbnone`, `umbprior` | Excluding the spare window, or preloading another UMB provider, prevents `RAM` from installing. DOS boots; in the latter case the prior provider still grants its original block. |
| `noems` | On the same layout as `umb`, the largest grant grows from 16 to 80 KiB. Check the original INT 67h vector, no EMS device or EMS buffer cache, bounded XMS use after a second install attempt, and a BIOS floppy read into a granted UMB. |
| `noemshigh` | Only 32 KiB remains eligible, too little for an EMS frame. Verify both the loaded program and the resident driver interrupt handler are inside that range. |
| `ramhma`, `noemshma` | With `DOS=HIGH,UMB`, the DOS gateway points into the HMA and both high loads land in UMBs. A second HMA request through the installed XMS entry fails with `91h` (already allocated). With DOS low, `umbhigh` and `noemshigh` instead verify that a client can claim, release and reclaim the HMA. |
| `ramrange`, `noemsrange` | [Probe](../../tests/common/emsrange.asm) obtains exactly 4 KiB at `CC00` and 8 KiB at `CE00`, separated by the excluded `CD00` page. Opposite switch orders give the same grants; video and ROM inclusions and an overlength exclusion add or remove no pages. |
| `raminclude`, `framex` | An explicit inclusion alone moves the automatic frame from `CC00` to `D000`; an explicit frame overlapping an exclusion refuses installation. |
| `emsonlyrange` | LIM function `58h` advertises neither the conventional windows removed by legacy `X:` nor the upper window containing one excluded page. |
| `lim40` | Checks registers, page contents, contexts and target/return mappings across `55h`/`56h`. Shrinking or releasing a handle must retire its mappings from live windows, alternate register sets and handle-saved contexts. `57h` checks include a cross-page transfer and conventional intervals at the page frame and the 1 MiB boundary. |
| `memems` | With a 1 MiB EMS request, `MEM /C` must report at most 23,856 conventional bytes for EMM386. The test compares `MEM` totals to `42h` before, during and after a named 48 KiB allocation and checks the handle in `MEM /DEBUG`. The `noems` boot checks a 23,184-byte ceiling and verifies the absence of the EMS pool and LIM table reservation. |
| `exestack` | Start the same binary as an EXE after DOS boots with HIMEM alone. After the installer returns, check the TSR's conventional size with `MEM /C` and exercise its resident INT 67h services with the LIM probe. |
| `loadall`, `llfallback` | Exercise both LOADALL handlers with XMS backing and with BIOS relocation declined. The [guest probe](../../tests/common/loadall.asm) forwards the virtual-8086 invalid opcode to EMM386 and halts at the final ring-0 LOADALL fault on the QEMU 486. The [host check](../../tests/common/loadall.py) reads RAM and loaded registers together from a QEMU ELF dump (x86 CPU state version 1). It verifies the opcode, register image, address, hardware TSS limit and data selector coverage. |
| `vcpi`, `vcpiram`, `novcpi` | A [VCPI client](../../tests/common/vcpi.asm) switches to its own protected-mode environment and back twice, checks page ownership and pool recovery, and receives a relocated timer IRQ. `RAM NOVCPI VCPI` enables the interface; `RAM VCPI NOVCPI` disables it without disabling LIM. |

`make regression` runs these EMM386 boots with `qemu-system-i386`. It also includes the [XT refusal test](../../tests/test_pce_himem), which loads PCEHIMEM first. The 8086 cannot run the monitor. EMM386 must decline installation, leave PCEHIMEM available, and let DOS boot with its HMA claim intact.
