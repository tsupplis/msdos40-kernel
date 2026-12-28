"""Exercise the DOS executable and the allocation/I/O failure build under emu2."""
import os
from pathlib import Path
import struct
import subprocess
import sys

root = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(root.parent / "tests"))
from common.work import scratch

testfile = root / "tests/work/testfile.exe"
# LINK 3.65 silently ignores /STACK after the library field.
for program in (root / "edit.exe", testfile):
    assert struct.unpack_from("<H", program.read_bytes(), 0x10)[0] == 8192, program

with scratch(root / "tests/work") as folder:
    work = Path(folder)
    drive = work / "b"
    drive.mkdir()
    target = drive / "edit.txt"
    env = dict(os.environ, EMU2_DRIVE_B=str(drive), EMU2_DRIVE_C=folder)

    def run(program, *args):
        return subprocess.run([os.environ.get("EMU2", "emu2"), str(program), *args], cwd=work,
                              env=env, capture_output=True, timeout=20)

    for invalid in ("99", "abc"):
        p = run(testfile, invalid)
        assert p.returncode != 0 and b"FAIL:" in p.stdout and b"EDIT PASS" not in p.stdout

    for mode in [0, 1, 2, *range(10, 14), 16, 17]:
        original = b"first\r\nlast\x1a"
        target.write_bytes(original)
        p = run(testfile, str(mode))
        assert p.returncode == 0 and b"EDIT PASS" in p.stdout, (mode,p)
        assert target.read_bytes() == (original if mode else b"saved\r\nlast\x1a")

    for mode, data in [(31, b"first\r\nlast\x1a"),
                       (32, (b"a"*999+b"\n"+b"b"*998+b"\r\n")*104)]:
        target.write_bytes(data)
        p = run(testfile, str(mode))
        assert p.returncode == 0 and b"EDIT PASS" in p.stdout, p
        assert target.read_bytes() == data.replace(b"\r\n", b"\n").replace(b"\n", b"\r\n")

    for mode in (33, 34, 36, 37, 38, 39, 40, 41, 42, 43, 44):
        target.unlink(missing_ok=True)
        if mode == 44:
            target.write_bytes(b"one_two,  a a\r\n\r\na a")
        if mode == 39:
            target.write_bytes(b"aa\na")
        if mode == 41:
            target.write_bytes(b"a"*1024)
        if mode == 40:
            target.write_bytes(b"a\r\n" + b"a"*32766)
        if mode == 38:
            target.write_bytes(b"first\nlast")
        if mode in (33, 42):
            target.write_bytes(b"first")
        if mode == 42:
            # A rejected load must not carry its Ctrl-Z into the active file.
            (drive / "bad.txt").write_bytes(b"partial\r\nbad\x1atext")
        if mode == 34:
            target.write_bytes(b"a"*32000)
        p = run(testfile, str(mode))
        assert p.returncode == 0 and b"EDIT PASS" in p.stdout, p
        if mode == 39:
            assert target.read_bytes() == b"\r\n"
        if mode == 34:
            assert target.read_bytes() == (b"\r\na\r\n"*50 + b"a"*31950)
        if mode == 42:
            assert target.read_bytes() == (drive / "copy.txt").read_bytes() == b"first"
            assert not (drive / "new.txt").exists()
        assert not list(drive.glob("*.tmp"))

    for data in (b"a\0b", b"a\x1ab", b"x"*32767):
        target.write_bytes(data)
        p = run(root / "edit.exe", "B:EDIT.TXT")
        assert p.returncode == 1 and b"Cannot load complete" in p.stderr, p
        assert target.read_bytes() == data

    # Same compiler, runtime and document implementation as EDIT. Find the
    # last complete load in whole rows for two explicitly sized workloads.
    for width in (78, 1022):
        low, high = 0, 700000//(width+2)
        while high-low > 1:
            count = (high+low)//2
            target.write_bytes((b"x"*width+b"\r\n")*count)
            p = run(testfile, "30")
            assert p.returncode in (0,2), p
            if p.returncode == 0:
                low = count
            else:
                high = count
        assert low*(width+2) > 65536
        print(f"{width}-byte lines: {low*(width+2):,} bytes loaded, "
              f"{high*(width+2):,} refused")
print("EDIT file, allocation and I/O checks passed")
