"""Shared GW-BASIC probe inputs, scratch disk setup and reference comparisons."""
import argparse
from collections import Counter
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys

from .work import scratch

root = Path(__file__).resolve().parents[2]

cases = {}
for line in (root / "tests/common/gwcases.txt").read_text().splitlines():
    if line and not line.startswith("#"):
        key, body = line.split("|", 1)
        cases[int(key)] = body

# File reports survive screen changes and keep banner differences out of pixel tests.
streams = {53, 70, 72, 81, 102, 113, 114, 120, 149, 157, 162, 163, 170, 331, 369, 372}
direct = {
    4: 'AUTO 100,5\nPRINT 1\n',
    20: '10 STOP\n20 OPEN "VALUE.OUT" FOR OUTPUT AS #2:PRINT #2,42:CLOSE:SYSTEM\nRUN\nCONT',
    38: '10 REM OLD\nEDIT 10',
    83: '10 REM FIRST\n20 REM LAST\nLIST',
    276: 'PRINT 3+4',
    277: 'PRINT "STDIN"',
    290: '10 PRINT "NUMBERED"\nRUN',
    291: '10 PRINT "OLD"\n10 PRINT "NEW"\nRUN',
    292: '10 PRINT "OLD"\n20 PRINT "KEPT"\n10\nRUN',
    293: 'PRINT 6*7',
    382: '10 REM FIRST\n20 REM SECOND\n30 REM THIRD\nLIST 20-30',
    383: '10 REM FIRST\n20 REM SECOND\nLIST .',
}
switches = {275: "", 278: "", 279: "", 280: "/D", 281: "/I/F:2/S:64", 282: "/C:256",
            283: "/F:6", 284: "/S:256", 285: "/M:49152", 286: "/M:49152,4096"}
cases.update(dict.fromkeys(direct, ""))
for n in switches:
    cases.setdefault(n, 'PRINT "RUNNING";LEN(MKS$(SIN(1#))):PRINT #1,"RUNNING"')


# BIOS-keyboard cases are evaluated at the live Ok prompt in VGA text mode.
# Snapshots include the character cells and BIOS cursor, excluding the key bar.
editor = {
    53: "f|i|l|e|s|Return",
    4: "auto 100,5|ret|print 7|ret",
    20: '10 stop|ret|20 print 42|ret|run|ret|cont|ret',
    38: '10 rem OLD|ret|edit 10|ret',
    276: 'print 7|ret',
    83: "10 rem A|ret|20 rem B|ret|list|ret",
    290: "10 print 7|ret|run|ret",
    291: "10 print 1|ret|10 print 2|ret|run|ret",
    292: "10 print 1|ret|20 print 2|ret|10|ret|run|ret",
    293: "print 7|ret",
    382: "10 rem A|ret|20 rem B|ret|list 20|ret",
    383: "10 rem A|ret|20 rem B|ret|list .|ret",
    294: 'ABCDE|left|left|X|up|down|right',
    295: 'ABC DEF|ctrl-left|X|ctrl-right',
    296: 'ABC|home|end',
    297: 'ABCDE|left|left|insert|X|delete',
    298: 'ABCDE|backspace|X',
    299: 'ABCDE|esc|XYZ',
    300: 'ABC|tab|X|shift-tab',
    301: 'f1|esc|f2|esc|f3|esc|f4|esc|f5|esc|f6|esc|f7|esc|f8|esc|f9|esc|f10',
    302: '',  # PCE breaks a running loop, assigns F in direct mode, then CONT
    303: 'ABC DEF|ctrl-b|X',
    304: '',  # PCE types gweditpce.WRAPPED, then edits across the wrap
    358: "a|a|z",
    389: 'ABCDE|left|left|ctrl-end',
    390: 'ABCDE|ctrl-home|Q',
    391: 'ABC|ctrl-ret|XYZ',
    392: 'ctrl-s|ctrl-numlock|space',  # PCE runs a counter; see gweditpce.py
    393: 'ctrl-KP_Star|ABC|ctrl-KP_Star|DEF|+Shift KP_Star -Shift|G',
    394: 'ctrl-g',
}


for n in editor:
    cases.setdefault(n, "")

def command(*argv, **kwargs):
    return subprocess.run(argv, check=True, stdout=subprocess.DEVNULL, **kwargs)


def install(image, host, name):
    command("mcopy", "-o", "-i", image, host, "::" + name)


def put(image, folder, name, content):
    host = folder / name
    host.write_bytes(content.replace("\n", "\r\n").encode("ascii"))
    install(image, host, name)


def read(image, name):
    r = subprocess.run(["mtype", "-i", image, "::" + name], capture_output=True)
    if r.returncode:
        return None
    return r.stdout.partition(b"\x1a")[0].decode("cp437").replace("\r\n", "\n").rstrip("\n")


# These probes report through #1 and return to the harness. They need no
# interactive input, separate command line, or persistent device/file change.
share_cases = {249, 250}
grouped = {
    5, 8, 27, 30, 31, 32, 33, 35, 45, 46, 51, 57, 58, 61, 63, 68, 69, 73, 105, 110,
    111, 119, 122, 123, 128, 133, 134, 135, 160, 164, 166, 167, 168,
    191, 192, 193, 194, 196, 198, 215, 216, 217, 218, 219, 220, 221, 223, 224, 225, 226, 227, 228, 230, 231, 232, 233, 234, 241, 242, 243, 247, 251, 255,
    259, 263, 264, 265, 266, 267, 271, 272, 273, 274, 305, 307, 308, 328, 329, 343, 344, 348, 351, 354, 356, 362, 373, 374, 375, 376, 377, 379, 381,
    385, 386, 387, 388, 395, 396, 397, 398, 399, 400, 401, 402, 403,
}


def prepare_group(ids, folder, drive):
    # RUN clears BASIC variables and opens the next fixture. Keeping the
    # original line numbers preserves ERL and the targets of GOTO and RESUME.
    programs = []
    for i, n in enumerate(ids):
        lines = ['10 OPEN "GROUP.OUT" FOR APPEND AS #1:ON ERROR GOTO 10000',
                 f'20 PRINT #1,"CASE {i}"']
        lines.extend(f"{100+j*10} {line}" for j, line in enumerate(cases[n].split("~")))
        lines.extend(['9800 PRINT #1,"DONE":GOTO 10010',
                      '10000 PRINT #1,"ERROR";ERR;ERL:RESUME 10010'])
        next_case = f'RUN "P{i+1}.BAS"' if i+1 < len(ids) and n != 46 else "SYSTEM"
        lines.append("10010 CLOSE:" + next_case)
        program = folder / f"P{i}.BAS"
        program.write_bytes(("\r\n".join(lines) + "\r\n").encode("ascii"))
        programs.append(program)
    command("mcopy", "-i", drive, *programs, "::")


def group_results(ids, drive, filename):
    output = read(drive, filename) or ""
    parts = re.split(r"^CASE (\d+)\n", output, flags=re.M)
    if parts[0] or parts[1::2] != list(map(str, range(len(ids)))):
        raise RuntimeError(f"{filename}: incomplete BASIC batch")
    return [{"RESULT.TXT": part.rstrip("\n")} for part in parts[2::2]]


# These cases need their own DOS command line, but share the program batch's boot.
# A sentinel command makes a spurious return to the BASIC prompt observable.
command_inputs = {40: "", 53: "", 70: "A,17", 81: "one, two", 102: "", 120: "203", 145: "", 146: "EXIT", 151: "CONT", 277: direct[277], 280: "", 281: "", 286: ""}


# Cases exercised at the live Ok prompt. The audit supplies the same input
# sequences to its historical and PCE runners.
editor_cases = {53, 294, 295, 297, 299, 301, 302, 304, 358, 389, 390, 392, 393}


def audit_parser(description):
    parser = argparse.ArgumentParser(description=description)
    parser.add_argument("ids", nargs="*", type=int, help="inventory rows (default: all probes)")
    parser.add_argument("--check", action="store_true",
                        help="enforce matched inventory cases against the recorded reference")
    return parser


def audit(parser, args, ids, machine, run, *, adapter="vga", live_editor=False):
    if set(ids) - cases.keys():
        parser.error("no probe for one or more IDs")
    if args.check:
        inventory = (root / "gwbasic/EQUIVALENCE.md").read_text()
        statuses = {int(n): status for n, status in re.findall(
            r"^\| (\d+) \| [^|]+ \| [^|]+ \| (\w+) \|", inventory, re.M)}
        baseline = {r["id"]: r.get("adapters", {}).get(adapter, r) for r in map(json.loads,
                    (root / "tests/common/gwaudit.jsonl").read_text().splitlines())}
        if live_editor and 53 in ids:
            baseline[53] = baseline[53]["console"]
        if baseline.keys() != cases.keys():
            parser.error("probe IDs differ from the recorded baseline")
        for n in ids:
            if statuses.get(n) not in ("Matched", "Different", "Inconclusive", "Intentional"):
                parser.error(f"case {n} has no recognized inventory status")
        counts = Counter()
    with scratch() as tmp:
        folder = Path(tmp)
        template, data = folder / "boot.img", folder / "data.img"
        shutil.copyfile(os.environ.get("IMG", root / "media/msdos40-1440.img"), template)
        put(template, folder, "CONFIG.SYS", "FILES=30\nBUFFERS=20\n")
        put(template, folder, "AUTOEXEC.BAT", "@echo off\necho AUDIT READY\npause >nul\nb:\\run.bat\n")
        command("mformat", "-C", "-f", "1440", "-i", data, "::")
        put(data, folder, "SAMPLE.TXT", "ALPHA\n")
        put(data, folder, "TARGET.BAS", '10 GOTO 20\n20 OPEN "VALUE.OUT" FOR OUTPUT AS #2:PRINT #2,"TARGET";X:CLOSE:SYSTEM\n')
        for ext in ("ref", "exe"):
            install(data, root / ("gwbasic/gwbasic." + ext), ext + ".EXE")
        if 53 in ids:
            command("mmd", "-i", template, "::GWFILES", "::GWFILES/SUBFOLDR")
            for name in ("LONGNAME.TXT", "MATCH1.BAS", "MATCH12.BAS", "NOEXT"):
                install(template, folder / "SAMPLE.TXT", "GWFILES/" + name)
        ref_results, exe_results = run(ids, folder, template, data)
        if len(ref_results) != len(ids) or len(exe_results) != len(ids):
            raise RuntimeError(f"{machine}: incomplete audit results")
        for n, ref, exe in zip(ids, ref_results, exe_results):
            result = {"id": n, "ref": ref, "exe": exe}
            if not args.check:
                print(json.dumps(result, sort_keys=True), flush=True)
                continue
            status = statuses[n]
            if any(not obs or obs.get("incomplete") for obs in (ref, exe)):
                reason = "incomplete observation"
            elif status == "Matched" and ref != exe:
                reason = "4.01N differs from 3.23"
            elif status == "Matched" and ref != baseline[n]["ref"]:
                reason = "both outputs differ from the recorded reference"
            elif status == "Different" and ref != baseline[n]["ref"]:
                reason = "reference observation changed"
            elif status == "Different" and exe != ref and exe != baseline[n]["exe"]:
                reason = "known difference changed"
            else:
                counts[status] += 1
                if status == "Different" and ref == exe:
                    print(f"REVIEW case {n}: previously different, now matches")
                continue
            counts["Failed"] += 1
            print(f"FAIL case {n}: {reason}; expected={baseline[n]!r} "
                  f"ref={ref!r} exe={exe!r}", file=sys.stderr, flush=True)
        if args.check:
            print(f"GW-BASIC {machine} audit: " + ", ".join(
                f"{counts[k]} {k.lower()}" for k in
                ("Matched", "Different", "Inconclusive", "Intentional", "Failed")))
            # Report a mismatch while the failed guest's disks still exist.
            if counts["Failed"]:
                raise SystemExit(1)
            return 0

