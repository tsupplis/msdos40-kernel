# CPM86 tests and sources

Build with `make cpm` in the root directory. To test, build the floppies first:

```
make
make -C cpm test
```

The tests need Python 3, NASM, mtools, `emu2` and `pce-ibmpc`. `IMG=floppy.img` names
another 1.44 MB MS-DOS 4.01 boot floppy. `make regression` includes these tests.

Each test program runs on DOS without the TSR, with it in conventional and in
upper memory, with `SHARE`, and under `emu2`. Its output is compared with
`tests/expected`, which was recorded on CP/M-86 1.1. Further tests cover DOS-only
cases, a write-protected disk and a resident BDOS from another build.

To record `tests/expected` again, give a built `cpm86-kernel` tree. This also
needs cpmtools:

```
cpm/tests/run_tests --record KERNEL
```

## Layout

| Directory | Contents |
|---|---|
| `bdos/` | The BDOS, as eight modules. `bdos.inc` is its interface |
| `cpm86/`, `cpmbdos/` | The two programs, each linked with the BDOS |
| `build.mk` | Tools, rules and the list of BDOS modules, for the three Makefiles |
| `tests/programs/` | CP/M-86 test programs. Those in `dos/` cover DOS-only cases |

## BDOS modules

A module uses only routines, and only those of modules further down. `make test`
checks this.

| Module | Job |
|---|---|
| `entry` | INT E0h: function table, start and end of programs, vector |
| `file` | FCB functions and directory search |
| `disk` | Drive selection, write protection, the invented disk |
| `loader` | Load a `.CMD` file |
| `memory` | Memory functions |
| `system` | System data area: DMA address, user number, clock |
| `console` | Characters, ^C, error messages |
| `screen` | Screen codes and special keys |
