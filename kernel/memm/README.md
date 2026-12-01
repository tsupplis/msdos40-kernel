# EMM386.SYS

EMM386 uses 386 paging to expose expanded memory through the EMS page frame. Load an XMS manager first. To request 1 MiB of EMS and use it for DOS disk buffers, add these lines to `CONFIG.SYS`:

```dos
DEVICE=C:\DOS\HIMEM.SYS
DEVICE=C:\DOS\EMM386.SYS 1024 ON
BUFFERS=64 /X
```

The driver can select a page frame automatically. The `M` options select a frame location, and `X:start-end` excludes a range of segments. The current driver does not implement the DOS 5.0 `RAM` or `NOEMS` modes or supply UMBs for `DEVICEHIGH`.

## Compatibility and memory ownership

The [allocator](memm/allocmem.asm) requests one contiguous XMS block. It aligns the EMS pages within that block and gives the rest of the usable extent to the monitor's [relocation pool](memm/extpool.asm). Both keep physical addresses, so the block stays locked while EMM386 is installed. If space is tight the allocator can reduce the EMS request to whole 16 KiB pages; it never reduces the monitor workspace. Both regions must be above the HMA and end at or below 16 MiB (exclusive end).

If no XMS manager is installed, or the backing cannot be obtained or addressed, DOS continues without EMM386. Failed installation releases any acquired lock and block. There is no fallback to claiming memory through the BIOS.

The [DOS 5.0 compatibility project](https://github.com/tsupplis/msdos40-kernel/issues/22) extends the existing monitor, not the DOS kernel:

- **Upper memory:** map unused ranges without overlapping video memory, BIOS, adapter ROMs or the EMS frame. Provide XMS UMB allocation and release (10h/11h) and forward other calls. Verify simultaneous EMS and UMBs in `RAM` mode and frame-free UMBs in `NOEMS` mode with DOS, `DEVICEHIGH` and `LOADHIGH`.
- **Compatibility:** the [EMS dispatcher](emm/emmdisp.asm) covers 40h–5Dh and reports version 4.0. That is not proof of full LIM compliance or support for the VCPI DEh services. Runtime configuration, memory overhead, VCPI clients and Windows interoperability require separate checks.

## Regression

From the repository root, run `test/check_ems MODE`. The harness verifies that the on-image drivers match the build and boots a QEMU 486.

| Mode | Guest assertion |
|---|---|
| `active`, `low` | With native HIMEM, two EMS pages mapped into the same window retain distinct data. A named handle can be found and released. DOS recovers from a read error and the copied file persists byte for byte with `BUFFERS /X` or `/X /L`. |
| `held` | [XMSHOLD](../../test/xmshold.asm) claims and fills 8 KiB before EMM386. The [probe](../../test/emsheld.asm) checks the XMS reservation and verifies every word in the earlier block before and after the EMS workload. |
| `noxms` | No provider: DOS reaches the guest probe without an EMS device. |
| `rollback` | A test-only XMS entry performs a real HIMEM lock but reports an extent crossing 16 MiB. DOS boots without EMS; free XMS returns to its pre-install value and the earlier block is intact. |

All five boots run under `test/run_tests --all`. Without `qemu-system-i386` they are skipped (direct invocation returns 77). PCE remains the prerequisite emulator for the broader suite; it cannot execute EMM386.
