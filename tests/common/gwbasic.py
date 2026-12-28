"""GW-BASIC inputs and DOS-file assertions shared by emu2 and PCE."""
from pathlib import Path

fixtures = Path(__file__).resolve().parent

# Write to the default drive. The DOS batch runs on the scratch B: drive.
program = """10 OPEN "RESULT.TXT" FOR OUTPUT AS #1
20 PRINT #1,2+2
30 PRINT #1,INSTR("HELLO","LL")
40 FOR I=1 TO 3:S=S+I:NEXT:PRINT #1,S
50 SOUND 440,1:PRINT #1,"SOUND"
60 ON ERROR GOTO 100
70 OPEN "COM1:9600,N,8,1" AS #2
80 PRINT #1,"SERIAL OPEN":CLOSE:SYSTEM
100 PRINT #1,ERR:CLOSE:SYSTEM
"""


def check_text(result, expected):
    # An FCB write can pad the last 128-byte record after the DOS text EOF.
    data, eof, _ = result.partition(b"\x1a")
    if data != expected or not eof:
        raise SystemExit(f"Expected {expected!r} and DOS EOF, got {result!r}")


# The same fixtures and expected reports are used for the build and the DOS
# reference. Compare through the DOS text EOF, including spaces from PRINT USING.
def check_shared(read_file):
    check_text(read_file("lang.out"),
               b"arrays and control flow\r\nmath and conversions\r\n"
               b"strings and garbage collection\r\n  3.14\r\n -5.0\r\nh\r\n"
               b"sequential files\r\nrandom records\r\nresume and error line\r\nCOMPLETE\r\n")
    check_text(read_file("prog.out"),
               b"renumbered branch\r\nmerged line\r\nchain 5 hi 0 \r\nCOMPLETE\r\n")
    listing = read_file("edit.bas").split(b"\x1a", 1)[0].splitlines()
    if len(listing) != 2 or listing[0] != b"100 GOTO 130" or not listing[1].startswith(b"130 OPEN "):
        raise SystemExit(f"Unexpected RENUM/DELETE listing {listing!r}")
    if read_file("tok.bas")[:1] != b"\xff":
        raise SystemExit("SAVE did not produce a tokenized DOS BASIC program")


def dos_text(path):
    return path.read_text(encoding="ascii").replace("\n", "\r\n").encode("ascii")


def prepare(folder):
    bas = folder / "smoke.bas"
    bas.write_bytes(program.replace("\n", "\r\n").encode("ascii") + b"\x1a")
    lang = folder / "gwlang.bas"
    lang.write_bytes(dos_text(fixtures / "gwlang.bas") + b"\x1a")
    prog = folder / "gwprog.txt"
    prog.write_bytes(dos_text(fixtures / "gwprog.txt"))
    return bas, lang, prog


def check_smoke(result, serial):
    # PCE provides a UART. The emu2 guest has no serial adapter.
    expected = b" 4 \r\n 3 \r\n 6 \r\nSOUND\r\n" + (b"SERIAL OPEN\r\n" if serial else b" 57 \r\n")
    check_text(result, expected)
    print("PASS program file, arithmetic, INSTR, FOR/NEXT, SOUND, COM availability and SYSTEM")
