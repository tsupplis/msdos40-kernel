# Media Directory

The root `make` target creates seven system disks and seven developer
disks here with `mformat`. System disks use `autoexec.bat` and `config.sys`.
The PCE launcher adds the [guest utilities](../pce/) and [PCE configuration](../pceconfig.sys)
to a separate working image. Emulator ROMs live in [rom/](../rom/).

`make dist` packages the 1,440 KB system and developer disks as
`msdos40-1440.img` and `msdos40_dev-1440.img`. Smaller disks carry the
capacity and a volume number, for example `msdos40-720-1.img` and
`msdos40_dev-720-1.img`. Boot from system disk 1. Developer files keep
their directory paths across volumes.

`make dist` writes four archives to the repository root. `disks.zip`
contains the floppy images. `gwbasic.zip`, `edit.zip` and `cpm86.zip` each
contain the corresponding DOS executables and their license.
