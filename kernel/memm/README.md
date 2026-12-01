# EMM386.SYS

EMM386 uses 386 paging to expose expanded memory through the EMS page frame. Load an XMS manager first. To request 1 MiB of EMS and use it for DOS disk buffers, add these lines to `CONFIG.SYS`:

```dos
DEVICE=C:\DOS\HIMEM.SYS
DEVICE=C:\DOS\EMM386.SYS 1024
BUFFERS=64 /X
```

The driver selects a page frame automatically unless an `M` option specifies its location. `X:start-end` excludes an inclusive range of hexadecimal segments.

## Using upper memory

Add `RAM` to provide XMS upper memory blocks (UMBs) without disabling EMS. Add `DOS=UMB` if DOS should use those blocks for `DEVICEHIGH` and `LOADHIGH`:

```dos
DOS=UMB
DEVICE=C:\DOS\HIMEM.SYS
DEVICE=C:\DOS\EMM386.SYS 1024 RAM
```

Use `DOS=HIGH,UMB` instead to place the DOS kernel in the HMA as well. With either `RAM` or `NOEMS`, HIMEM retains control of the HMA; EMM386 does not claim it for its own use.

Use `DEVICE=C:\DOS\EMM386.SYS NOEMS` instead if applications do not need expanded memory. `NOEMS` provides UMBs without reserving a 64 KiB frame or allocating EMS pages. It takes precedence over `RAM`, an EMS size or a frame selection. The monitor leaves INT 67h unchanged and does not publish the `EMMXXXX0` device. `DEVICEHIGH` and `LOADHIGH` still work with `DOS=UMB`; `BUFFERS /X` cannot use EMS in this mode.

The [UMB service](memm/umb.asm) considers 16 KiB windows at segments C000–DFFF. It skips exclusions, regions the existing ROM/RAM scan found occupied, and the EMS frame if present. It only maps a remaining window if it reads entirely as `00` or entirely as `FF`. Use `X:` to keep hardware-specific address ranges out of the scan. Reserved UMB windows are not advertised as LIM mappable pages.

XMS function `10h` grants contiguous blocks rounded up to 4 KiB; `11h` releases a grant by its original segment. Other XMS functions go to the previous manager. If no eligible window remains, or a previous manager already handles UMBs, both `RAM` and `NOEMS` refuse installation and leave DOS and the previous manager running. Omit both options for EMS alone.

## Compatibility and memory ownership

The [allocator](memm/allocmem.asm) requests one contiguous XMS block: aligned EMS pages first, optional UMB backing next, and the monitor's [relocation pool](memm/extpool.asm) last. The block stays locked while EMM386 is installed. If space is tight the allocator can reduce the EMS request to whole 16 KiB pages; it never reduces the UMB backing or monitor workspace. All three regions must be above the HMA and end at or below 16 MiB (exclusive end).

If no XMS manager is installed, or the backing cannot be obtained or addressed, DOS continues without EMM386. Failed installation releases any acquired lock and block. There is no fallback to claiming memory through the BIOS.

In `NOEMS`, the XMS request is the span from the first to the last eligible window (including any intervening holes), plus 128 KiB for DMA alignment and the monitor workspace. Only eligible windows are mapped. Preserving the low 17 bits of their addresses lets the virtual DMA handler translate UMB transfers without introducing a physical 64/128 KiB boundary crossing.

The [DOS 5.0 compatibility project](https://github.com/tsupplis/msdos40-kernel/issues/22) extends the existing monitor, not the DOS kernel:

- **Compatibility:** the [EMS dispatcher](emm/emmdisp.asm) covers 40h–5Dh and reports version 4.0. That is not proof of full LIM compliance or support for the VCPI DEh services. Runtime configuration, memory overhead, VCPI clients and Windows interoperability require separate checks.

## Regression

From the repository root, run `test/check_ems MODE`. The harness verifies that the on-image drivers match the build and boots a QEMU 486.

| Mode | Guest assertion |
|---|---|
| `active`, `low` | With native HIMEM, two EMS pages mapped into the same window retain distinct data. A named handle can be found and released. DOS recovers from a read error and the copied file persists byte for byte with `BUFFERS /X` or `/X /L`. |
| `held` | [XMSHOLD](../../test/xmshold.asm) claims and fills an 8 KiB XMS block and the HMA before EMM386 loads. The [probe](../../test/emsheld.asm) verifies every word of both regions and checks that another HMA request is refused before and after the EMS workload. |
| `noxms` | No provider: DOS reaches the guest probe without an EMS device. |
| `rollback` | A test-only XMS entry performs a real HIMEM lock but reports an extent crossing 16 MiB. DOS boots without EMS; free XMS returns to its pre-install value and the earlier client's XMS and HMA data remain intact. |
| `umb` | `RAM` with one free upper window: grants retain data across EMS remapping, do not overlap other LIM windows, reject invalid releases, and can be freed and reused as one grant. |
| `umbhigh` | With `DOS=UMB`, the running `LOADHIGH` probe verifies its own code segment and a `DEVICEHIGH` driver's resident interrupt vector are both in upper memory. |
| `umbnone`, `umbprior` | Excluding the spare window, or preloading another UMB provider, prevents `RAM` from installing. DOS boots; in the latter case the prior provider still grants its original block. |
| `noems` | On the same layout as `umb`, the largest grant grows from 16 to 80 KiB. Check the original INT 67h vector, no EMS device or EMS buffer cache, bounded XMS use after a second install attempt, and a BIOS floppy read into a granted UMB. |
| `noemshigh` | Only 32 KiB remains eligible, too little for an EMS frame. Verify both the loaded program and the resident driver interrupt handler are inside that range. |
| `ramhma`, `noemshma` | With `DOS=HIGH,UMB`, the DOS gateway points into the HMA and both high loads land in UMBs. A second HMA request through the installed XMS entry fails with `91h` (already allocated). With DOS low, `umbhigh` and `noemshigh` instead verify that a client can claim, release and reclaim the HMA. |

All thirteen EMM386 boots run under `test/run_tests --all`. Without `qemu-system-i386` they are skipped (direct invocation returns 77). Separately, [check_himem](../../test/check_himem) attempts to load EMM386 on the PCE XT after PCEHIMEM. The 8086 cannot run the monitor: EMM386 must decline installation, leave PCEHIMEM available, and let DOS boot with its HMA claim intact.
