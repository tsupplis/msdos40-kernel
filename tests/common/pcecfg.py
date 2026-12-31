"""Bind the test PCE configuration to a prepared scratch floppy."""
from pathlib import Path
import os
import re
import shutil
import sys
import subprocess

root = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(root / "tests"))
from common.work import scratch


def command_image(image, case, *, overlay=""):
    """Build a scratch boot floppy with the commands declared for this case.

    With IMG, preserve the caller's disk and replace only the workspace
    binaries this case explicitly installs on its private copy.
    """
    from common.inputs import command_boot, command_files, media

    source = os.environ.get("IMG")
    if source:
        shutil.copyfile(source, image)
        names = overlay
    else:
        subprocess.run(["mformat", "-C", "-f", "1440", "-B", root / "boot/bootsec.bin",
                        "-i", image, "::"], check=True)
        # DOS requires IO.SYS and MSDOS.SYS in the first two root entries.
        names = command_boot + " " + command_files[case]
    for name in names.split():
        subprocess.run(["mcopy", "-o", "-i", image, root / media[name], "::" + name], check=True)
    if not source:
        subprocess.run(["mattrib", "-i", image, "+s", "+h", "+r", "::IO.SYS", "::MSDOS.SYS"],
                       check=True)


def work_dir():
    """Use the same scratch disks as the batch runner, including parallel jobs."""
    work = Path(os.environ.get("PCE_TEST_WORK", root / "tests/work")).resolve()
    work.mkdir(parents=True, exist_ok=True)
    return work


def write_config(folder, *hard_disks, readonly_boot=False, readonly_b=False, at_kib=None, speed=16, boot_drive=0,
                 geometry=None):
    folder = Path(folder).resolve()
    boot = folder / "boot.img"
    if not boot.is_file():
        raise FileNotFoundError(boot)
    config = Path(os.environ.get("PCE_TEST_CONFIG", root / "tests/common/msdos-high.cfg")).read_text()
    # Replace only the file field of drive A, regardless of its default image.
    drive_a = r'(?ms)(^disk\s*\{\s*drive\s*=\s*0x00\s*\n[^}]*?^\s*file\s*=\s*)"[^"]*"'
    boot_file = f'"{boot}"'
    if readonly_boot:
        boot_file += '\n readonly = 1'
    config, count = re.subn(drive_a, lambda m: m[1] + boot_file, config)
    if count != 1:
        raise ValueError("expected exactly one drive A in the test configuration")
    for old, new in [('"rom"', f'"{root}/rom"'), ('"fd1.img"', f'"{folder}/b.img"')]:
        config = config.replace(old, new)
    if readonly_b:
        disk_b = f'"{folder}/b.img"'
        config = config.replace(disk_b, disk_b + "\n readonly = 1")
    for name in ("ser1.out", "par1.out", "par2.out"):
        config = config.replace("file=" + name, f"file={folder / name}")
    for drive, hard_disk in enumerate(hard_disks, 0x80):
        disk = Path(hard_disk).resolve(strict=True)
        layout = 'type = "auto"'
        if geometry:
            c, h, s = geometry
            layout = f'type = "image"\n c = {c}\n h = {h}\n s = {s}'
        config += f'\ndisk {{\n drive = {drive:#x}\n {layout}\n file = "{disk}"\n}}\n'
    if boot_drive:
        config = config.replace("boot = 0", f"boot = {boot_drive}")
    # The AT needs native reset for 286 protected-mode returns. Let the PCEX
    # INT 13h handler expose the geometry of scratch hard disks to DOS.
    if at_kib is not None:
        config = (config.replace('"5160"', '"5170"').replace('"8086"', '"80286"')
                       .replace("patch_bios_init  = 1", "patch_bios_init  = 0")
                       .replace("ibm-xt-1986-05-09.rom", "ami-at-158c.rom")
                       .replace("rtc  = 1", "rtc  = 0").replace("patch_bios_int19 = 1", f"patch_bios_int19 = {int(bool(hard_disks))}")
                       .replace("speed = 16", f"speed = {speed}").replace("xms_size = 4M", "xms_size = 0")
                       + (f"\nram {{ address = 0x100000 size = {at_kib}K }}\n" if at_kib else "")
                       + "wd1003 {}\n"
                       + '\ncmos { floppy0_type = 4\n floppy1_type = 4\n start = "2000-01-02 12:00:00"\n}\n')
    (folder / "pce.cfg").write_text(config)


def build_result(folder, *, batch=False):
    """Assemble the terminal status routine consumed by the PCE probes."""
    subprocess.run(["nasm", *(["-DBATCH"] if batch else []), "-f", "bin",
                    Path(__file__).with_name("result.asm"),
                    "-o", folder / "result.bin"], check=True)


# PCE's guest exit hook requests a clean shutdown and flushes the floppy.
EXIT_PCE = bytes.fromhex("b80101 bb0000 d500 f4")


def run_guest(folder, *disks, timeout=60, **config):
    """Run a prepared scratch DOS boot to guest exit, returning the COM1 bytes."""
    write_config(folder, *disks, **config)
    serial = folder / "ser1.out"
    serial.unlink(missing_ok=True)
    with (folder / "pce.log").open("wb") as log:
        subprocess.run([os.environ.get("PCE_HEADLESS") or "pce-ibmpc",
                        "-c", "pce.cfg", "-t", "null", "-g", "vga", "-R"],
                       cwd=folder, stdout=log, stderr=log, check=True, timeout=timeout)
    return serial.read_bytes()


if __name__ == "__main__":
    write_config(*sys.argv[1:], readonly_boot=os.environ.get("PCE_TEST_BOOT_READONLY") == "1")
