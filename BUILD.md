# Build and test decisions

These decisions address two recurring problems. A change to one shared helper
used to invalidate 113 jobs even though only four used it. Several tests also
repeated the same assertions on every memory layout.

## Current practice

- **Make targets.** `make check` verifies the build without Python. `make test`
  builds just the catalog and three commands so it can run on a clean tree
  without building the kernel or disks. `make regression` adds
  component and integration coverage. Use `make regression FORCE=1` when every
  job must run regardless of its previous result.
- **SDK paths.** [sdk/paths.mk](sdk/paths.mk) defines `SDK` as the SDK root.
  `SDKBIN`, `SDKINC` and `SDKLIB` independently override its `bin`, `include`
  and `lib` directories for compilation and developer disks. Use absolute
  paths in recursive builds. If tools or headers sit outside the project,
  emu2 maps those directories to G: and H: so DOS tools can find them.
- **Boot inputs.** [The boot build](boot/Makefile) owns `boot/boot.inc`.
  SYS and FORMAT read it from `BOOTDIR`, which defaults to `boot/`.
  FORMAT also reads `boot.cl1` there. The boot build treats `ASMINC` as read-only.
- **Test locations.** Keep command tests and integration tests in [tests/](tests/).
  EDIT, GW-BASIC and CPM86 each own a `tests/` directory. Put the emulator in the
  filename once, as in `tests/test_emu2_sort`. DOS batch cases live in
  [tests/cases/](tests/cases/). Keep shared tools and fixtures in [tests/common/](tests/common/).
- **Emulators.** Start with emu2 for a program and redirected I/O. Use PCE when
  the assertion needs a booted kernel, BIOS or devices. Reserve QEMU for
  requirements beyond a 286. Repeat a test only when the configuration changes
  the code path or expected result, such as where DOS places SHARE.
- **Registration.** [inputs.py](tests/common/inputs.py) lists the jobs in
  scheduling order with the programs, fixtures and host tools each consumes.
  The scheduler and cache use those same declarations. A change to one job's
  inputs leaves the other results reusable.
- **Standard kernel image.** [command_image](tests/common/pcecfg.py) formats a
  private floppy with the built boot sector, IO.SYS, MSDOS.SYS, COMMAND.COM,
  MODE.COM and the commands named in the test declaration. The batch runner
  supplies CONFIG.SYS and AUTOEXEC.BAT. An explicit `IMG` supplies the base
  image instead. Keep the distribution disks for installation, delivery and
  checks that depend on the directory contents or geometry.
- **Documentation.** Keep [commands and prerequisites](README.md#build-and-verify)
  in one place. Record the reasons for the layout here to guide future changes.

## Follow-up

- **Tools.** Identify test-only utilities to move alongside their tests. Keep
  build tools with their owner so production builds stay independent of the harness.
- **Cross-project fixtures.** Compare CP/M-86 and CCP/M-86 test assets for
  reusable inputs. Share a fixture only when its meaning and expected result
  agree across systems.
