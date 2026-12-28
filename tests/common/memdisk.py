"""Build the same cache and RAM-drive probes and check their persisted data."""
import os
from pathlib import Path
import shutil
import subprocess
import time

root = Path(__file__).resolve().parents[2]
image = Path(os.environ.get("IMG", root / "media/msdos40-1440.img"))
native = "device=himem.sys"
ems = "device=emm386.sys 1024 ON"
umb = "device=umbs.sys D000-D100"
smart = "device=smartdrv.sys 128"
ram = "device=ramdrive.sys 128"
payload = bytes((i ^ (i >> 9)) & 255 for i in range(80000))


def put(volume, path):
    subprocess.run(["mcopy", "-o", "-i", volume, path, "::"], check=True)


hold = "device=xmshold.sys"


def prepare(folder, probes, *flags):
    for driver in ("smartdrv", "himem", "ramdrive"):
        if subprocess.check_output(["mtype", "-i", image, "::" + driver + ".sys"]) != (
                root / "kernel" / driver / (driver + ".sys")).read_bytes():
            raise SystemExit(f"{image}: stale {driver}.sys")
    for name in ("cacheio.com", "xmshold.sys", "ramio.com"):
        source = Path(__file__).with_name(Path(name).stem + ".asm")
        subprocess.run(["nasm", *flags, "-f", "bin", source, "-o", folder / name], check=True)
    for probe in probes:
        subprocess.run(["nasm", "-f", "bin", probe.with_suffix(".asm"), "-o", folder / probe.name], check=True)
    (folder / "seed.bin").write_bytes(payload)


def boot(folder, run, name, drivers, mode, ide, blocks=None):
    bootdisk = folder / "boot.img"
    shutil.copyfile(image, bootdisk)
    config = folder / "config.sys"
    config.write_bytes(("\r\n".join(drivers) + "\r\n").encode())
    batch = ["@echo off", "mode com1:9600,n,8,1"]
    if blocks is not None:
        batch.append("cacheio h " + str(blocks))
    if mode == "p":
        batch += [r"copy /b b:\seed.bin c:\saved.bin", "if errorlevel 1 cacheio f",
                  r"copy /b c:\saved.bin b:\back.bin", "if errorlevel 1 cacheio f"]
    batch.append(mode if mode in ("ramio", "ramframe") else "cacheio " + mode)
    batch.append("cacheio f")
    autoexec = folder / "autoexec.bat"
    autoexec.write_bytes(("\r\n".join(batch) + "\r\n").encode())
    for file in (config, autoexec, folder / "cacheio.com", folder / "xmshold.sys",
                 folder / "ramio.com"):
        put(bootdisk, file)
    disk = data = None
    geometry = (7, 255, 17) if mode.endswith(" chs") else (32, 16, 63)
    if ide:
        disk = folder / "ide.img"
        with disk.open("wb") as stream:
            stream.truncate(32 * 16 * 63 * 512)
            if mode.endswith(" chs"):
                for cylinder, count in ((0, 35), (2, 51)):
                    start = (cylinder * 255 + 254) * 17
                    stream.seek(start * 512)
                    for block in range(start, start + count):
                        stream.write(block.to_bytes(2, "little") * 256)
            else:
                for block, value in ((1, 0x35), (64, 0x76)):
                    stream.seek(block * 512)
                    stream.write(bytes([value]) * 512)
    elif mode == "p":
        data = folder / "b.img"
        subprocess.run(["mformat", "-C", "-f", "1440", "-i", data, "::"], check=True)
        put(data, folder / "seed.bin")
    start = time.monotonic()
    run(folder, bootdisk, disk, geometry, data)
    if ide and mode in ("b", "x", "e"):
        with disk.open("rb") as stream:
            stream.seek(512)
            if stream.read(512) != bytes([0xa7]) * 512:
                raise SystemExit(f"{name}: write did not reach IDE disk")
    if mode == "p":
        if subprocess.check_output(["mtype", "-i", data, "::back.bin"]) != payload:
            raise SystemExit(f"{name}: RAM disk round trip differs")
    print(f"PASS {name} ({time.monotonic()-start:.1f}s)", flush=True)
