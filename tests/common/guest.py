"""Headless 486 for tests requiring a 32-bit CPU or physical addresses."""
import shutil

from .work import scratch


def command(boot, *floppies, memory=8, serial="none", monitor="none", debug_exit=False,
            snapshot=False, no_network=False):
    if not shutil.which("qemu-system-i386"):
        raise SystemExit("qemu-system-i386 is required for 386+ tests")
    args = ["qemu-system-i386", "-machine", "pc,accel=tcg", "-cpu", "486", "-m", str(memory),
            "-display", "none", "-serial", serial, "-monitor", monitor, "-no-reboot", "-boot", "a"]
    if no_network:
        args += ["-nic", "none"]
    if snapshot:
        args += ["-snapshot"]
    if debug_exit:
        args += ["-device", "isa-debug-exit,iobase=0xf4,iosize=4"]
    for index, disk in enumerate((boot, *floppies)):
        args += ["-drive", f"file={disk},if=floppy,index={index},format=raw"]
    return args
