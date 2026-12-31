"""Exercise the DOS executable and the allocation/I/O failure build under emu2."""
import os
from pathlib import Path
import re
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

    p = run(testfile, "unknown")
    assert p.returncode != 0 and b"FAIL:" in p.stdout and b"TEST PASS" not in p.stdout, p

    # Each case: the file it starts with, or None, and the file it leaves.
    lines = b"first\r\nlast\x1a"
    mixed = (b"a"*999 + b"\n" + b"b"*998 + b"\r\n") * 104
    long = b"a" * 32000
    same = object()
    cases = {
        "loadmem": (lines, same), "loaderr": (lines, same),
        "save": (lines, b"saved\r\nlast\x1a"), "saveclos": (lines, same), "savewrit": (lines, same),
        "resave": (b"first", b"xyfirst"),
        "newfile": (None, b""), "newtaken": (None, b""), "switch": (b"first", same),
        "clipfail": (lines, same), "largecut": (mixed, mixed.replace(b"\r\n", b"\n").replace(b"\n", b"\r\n")),
        "typing": (b"first", b"abfirst"), "erase": (b"first", same), "growth": (None, None),
        "undotype": (long, same), "search": (long, same),
        "split": (long, b"\r\na\r\n"*50 + b"a"*31950),
        "delete": (b"first\nlast", same), "undofail": (b"first\nlast", same),
        "replace": (b"aa\na", b"\r\n"), "oversize": (b"a\r\n" + b"a"*32766, same),
        "wrap": (b"a"*1024, same), "review": (b"one_two,  a a\r\n\r\na a", same),
    }
    # The capacity case runs below. Every other case must be listed here.
    names = set(re.findall(r'^    \{"(\w+)", \w+, [01]\}', (root / "tests/testfile.c").read_text(), re.M))
    assert names == {name.upper() for name in [*cases, "capacity"]}, names
    # A rejected load must not carry its Ctrl-Z into the active file.
    (drive / "bad.txt").write_bytes(b"partial\r\nbad\x1atext")
    for name, (before, after) in cases.items():
        target.unlink(missing_ok=True)
        if before is not None:
            target.write_bytes(before)
        p = run(testfile, name.upper())
        assert p.returncode == 0 and b"TEST PASS" in p.stdout, (name, p)
        found = target.read_bytes() if target.exists() else None
        assert found == (before if after is same else after), (name, found and found[:80])
        assert not list(drive.glob("*.tmp")), name
    assert (drive / "copy.txt").read_bytes() == b"first" and not (drive / "new.txt").exists()

    p = run(root / "edit.exe", "B:*.TXT")
    assert p.returncode == 1 and b"Invalid parameter" in p.stderr, p

    for data, reason in ((b"a\0b", b"Not a text file."), (b"a\x1ab", b"Not a text file."),
                         (b"x"*32767, b"A line is too long."), (b"\r\n"*8190, b"Too many lines.")):
        target.write_bytes(data)
        p = run(root / "edit.exe", "B:EDIT.TXT")
        assert p.returncode == 1 and b"EDIT: " + reason in p.stderr, p
        assert target.read_bytes() == data

    # The row table bounds the line count. Memory bounds longer lines.
    for count, status in ((8189, 0), (8190, 2)):
        target.write_bytes(b"0123456789\r\n" * count)
        p = run(testfile, "CAPACITY")
        assert p.returncode == status, (count, p)

    # Same compiler, runtime and document implementation as EDIT. Find the
    # last complete load in whole rows for two explicitly sized workloads.
    for width in (78, 1022):
        low, high = 0, 700000//(width+2)
        while high-low > 1:
            count = (high+low)//2
            target.write_bytes((b"x"*width+b"\r\n")*count)
            p = run(testfile, "CAPACITY")
            assert p.returncode == 0 or (p.returncode == 2 and b"Not enough memory." in p.stdout), p
            if p.returncode == 0:
                low = count
            else:
                high = count
        assert low*(width+2) > 65536
        print(f"{width}-byte lines: {low*(width+2):,} bytes loaded, "
              f"{high*(width+2):,} refused")
print("EDIT file, allocation and I/O checks passed")
