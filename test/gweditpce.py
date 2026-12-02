"""Compare live GW-BASIC editor screens and BIOS cursor positions in one PCE boot."""
import os
from pathlib import Path
import subprocess
import time

from pcecfg import write_config


# Cases exercised at the live Ok prompt. The audit supplies the same input
# sequences to its historical and PCE runners.
cases = {53, 294, 295, 297, 299, 301, 302, 304, 358, 389, 390, 392, 393}

# Case 304: one logical line of 87 characters, 80 on the first screen row.
WRAPPED = "10 rem " + "abcdefghij" * 8


def counter(screen):
    rows = screen.split("\n")
    return rows[2].strip() if len(rows) > 2 else ""


def key_names(sequence):
    for part in sequence.split("|"):
        if part.startswith("ctrl-"):
            yield "+Ctrl " + part[5:] + " -Ctrl"
        elif part.isupper():
            for char in part:
                yield "Space" if char == " " else "+Shift " + char.lower() + " -Shift"
        else:
            yield part


def editor_results(folder, boot, data, sequences, put, read):
    batch = ["@echo off", "b:"]
    if 294 in sequences:
        for version in ("ref", "exe"):
            marker = version.upper() + " READY"
            prefix = f'5 KEY OFF:CLS:PRINT "{marker}"\n'
            nested = Path(__file__).with_name("gwnested.bas").read_text()
            put(data, folder, version + "nest.bas", prefix + nested)
            # Place the unexpected ')' on the second physical screen row.
            put(data, folder, version + "wrap.bas", prefix + "10 A=1:" + " " * 78 + "B=2+)\n")
            batch.extend([f"{version} {version}nest.bas", f"{version} {version}wrap.bas"])
    for version in ("ref", "exe"):
        for case in sequences:
            program = f"{version}{case}.bas"
            if case == 301:
                # Read the expansion of each BIOS function key before entering direct mode.
                body = (f'10 OPEN "{version}.KEY" FOR OUTPUT AS #1:FOR F=1 TO 10\n'
                        '20 DEF SEG=&H40:POKE 26,30:POKE 28,30:POKE 30,0:POKE 31,58+F:POKE 28,32:DEF SEG\n'
                        '30 A$=INKEY$:IF LEN(A$) THEN PRINT #1,ASC(A$);:GOTO 30\n'
                        '40 PRINT #1,:NEXT:CLOSE:SYSTEM\n')
                put(data, folder, version + "key.bas", body)
                batch.append(f"{version} {version}key.bas")
            ready = f"{version[0].upper()}{case:04d}"
            body = f'10 KEY OFF:CLS:PRINT "{ready}":END\n'
            if case == 358:
                body = (f'10 KEY OFF:CLS:ON ERROR GOTO 200:KEY 15,CHR$(0)+CHR$(30):ON KEY(15) GOSUB 100\n'
                        f'20 KEY(15) ON:PRINT "{ready}"\n'
                        '30 A$=INKEY$:IF A$="" THEN 30\n'
                        '40 IF A$<>"z" THEN PRINT "INPUT ";A$:GOTO 30\n'
                        '50 PRINT "HITS";H:END\n'
                        '100 H=H+1:KEY(15) OFF:RETURN\n'
                        f'200 PRINT "ERROR";ERR:PRINT "{ready}":RESUME 30\n')
            if case == 302:
                # Loops until direct mode changes F; no timing assumption.
                body = (f'10 KEY OFF:CLS:PRINT "{ready}"\n'
                        '20 IF F=0 THEN 20\n'
                        '30 PRINT "DONE";F\n')
            if case == 392:
                # A running counter shows whether input suspends the program.
                body = (f'10 KEY OFF:CLS:PRINT "{ready}"\n'
                        '20 FOR I=1 TO 2500:LOCATE 3,1:PRINT I:NEXT\n'
                        '30 PRINT "DONE"\n')
            put(data, folder, program, body)
            if case == 53:
                batch.extend(["a:", r"cd \GWFILES", f"b:{version} b:{program}", "cd ..", "b:"])
            else:
                batch.append(f"{version} {program}")
    put(boot, folder, "autoexec.bat", "\n".join(batch + ["echo EDIT-DONE"]) + "\n")
    data.rename(folder / "b.img")
    write_config(folder)
    pce = os.environ.get("PCE_HEADLESS") or "pce-ibmpc"
    with (folder / "editor.log").open("wb") as log, subprocess.Popen(
        [pce, "-c", "pce.cfg", "-t", "null", "-g", "vga"], cwd=folder,
        stdin=subprocess.PIPE, stdout=log, stderr=log, text=True
    ) as vm:
        def send(cmd):
            vm.stdin.write(cmd + "\n")
            vm.stdin.flush()

        def snapshot(cycles):
            # The cursor dump is written last and signals completion of both saves.
            cursor = folder / "cursor.bin"
            cursor.unlink(missing_ok=True)
            send(f'c {cycles}\nsave "screen.bin" bin b800:0 fa0\nsave "cursor.bin" bin 40:50 2')
            deadline = time.monotonic() + 5
            while not cursor.exists() or cursor.stat().st_size != 2:
                if vm.poll() is not None or time.monotonic() >= deadline:
                    raise RuntimeError("PCE monitor did not complete the screen capture")
                time.sleep(.005)
            cells = (folder / "screen.bin").read_bytes()[0:3840:2].decode("cp437")
            return {"screen": "\n".join(cells[i:i+80].rstrip() for i in range(0, len(cells), 80)).rstrip(),
                    "cursor": list(cursor.read_bytes())}

        def expect(marker, *, ending="", cursor=None):
            deadline = time.monotonic() + 10
            while True:
                obs = snapshot(200000)
                if (marker in obs["screen"] and obs["screen"].endswith(ending)
                        and (cursor is None or obs["cursor"] == cursor)):
                    return obs
                if time.monotonic() >= deadline:
                    raise RuntimeError(f"Expected {marker!r}, last capture {obs!r}")

        def key(name):
            send(f"key {name}\nc 20000")

        try:
            results = [[], []]
            if 294 in sequences:
                for version in ("ref", "exe"):
                    marker = version.upper() + " READY\n"
                    line = "110 IF ERL=65535 THEN RESUME 140"
                    diag = "Syntax error in 110\nOk\n"
                    for message, pos in ((diag + line, [15, 3]),
                                         (diag + "system\n" + diag + line, [15, 6]),
                                         ("Syntax error in 10\nOk\n10 A=1:\n     B=2+)", [9, 4])):
                        screen = marker + message
                        obs = expect(screen, ending=screen, cursor=pos)
                        if obs["screen"] != screen:
                            raise RuntimeError(f"{version} error editor: expected {pos}, got {obs!r}")
                        for k in ("esc", *"system", "Return"):
                            key(k)
            for version, observations in zip(("ref", "exe"), results):
                for case, sequence in sequences.items():
                    ready = f"{version[0].upper()}{case:04d}"
                    expect(ready if case in (302, 358, 392) else ready + "\nOk")
                    if case == 392:
                        # Record transitions, not counts: the interpreters differ in speed.
                        # Ctrl-S is ordinary input to a running program; Ctrl-Num Lock
                        # holds it until another key is pressed.
                        def sample(cycles):
                            return counter(snapshot(cycles)["screen"])

                        first, second = sample(200000), sample(200000)
                        key("+Ctrl s -Ctrl")
                        after_s, later_s = sample(200000), sample(400000)
                        key("+Ctrl NumLock -Ctrl")
                        held, later = sample(400000), sample(2000000)
                        key("Space")
                        resumed = sample(400000)
                        expect("DONE\nOk")  # Unconsumed keys may follow the prompt.
                        obs = snapshot(200000)
                        obs["screen"] = obs["screen"].replace(ready, "READY", 1)
                        obs["pause"] = {"running": first != second, "ctrl-s held": after_s == later_s,
                                        "pause held": held == later, "resumed": resumed != later}
                        observations.append(obs)
                        key("esc")  # Discard unconsumed keys left on the Ok line.
                        for name in "system":
                            key(name)
                        key("Return")
                        continue
                    if case == 393:
                        port = folder / "par1.out"
                        port_start = port.stat().st_size
                    intermediate = []
                    if case == 302:
                        # Ctrl-Break is Ctrl-Scroll Lock on the XT keyboard. CONT must
                        # resume line 20 with the value assigned in direct mode.
                        snapshot(200000)
                        key("+Ctrl ScrollLock -Ctrl")
                        expect("Break in 20", ending="\nOk")
                        sequence = "f|Equal|7|Return|c|o|n|t|Return"
                    if case == 304:
                        # Pace input so the 15-key BIOS buffer cannot overflow, and
                        # require both rows before editing across the wrap.
                        for start in range(0, len(WRAPPED), 10):
                            for char in WRAPPED[start:start + 10]:
                                key("Space" if char == " " else char)
                            snapshot(200000)
                        expect(WRAPPED[:80] + "\n" + WRAPPED[80:])
                        sequence = "backspace|Z|up|X|Return|l|i|s|t|Space|1|0|Return"
                    for name in key_names(sequence):
                        key(name)
                        if case in (294, 295, 297) and name in ("+Shift x -Shift", "up"):
                            step = snapshot(100000)
                            step["screen"] = step["screen"].replace(ready, "READY", 1)
                            intermediate.append(step)
                    if case == 302:
                        expect("DONE 7", ending="\nOk")
                    if case == 304:
                        # Return on the first row stores the whole edited logical line.
                        listed = "10 REM X" + WRAPPED[8:80] + "\n" + WRAPPED[80:-1] + "Z"
                        expect(listed + "\nOk")
                    if case == 53:
                        expect("\nfiles\n", ending="\nOk")
                    if case == 358:
                        expect("HITS")
                    if case == 301:
                        expect("Ok")  # F10 executes SCREEN and returns to direct mode.
                    if case == 393:
                        # G is delivered only after the synchronous BIOS screen dump returns.
                        expect("ABCDEFG")
                    obs = snapshot(200000)
                    obs["screen"] = obs["screen"].replace(ready, "READY", 1)
                    if case == 393:
                        printed = port.read_bytes()[port_start:].decode("cp437")
                        lines = printed.replace(ready, "READY", 1).split("\r\n")
                        obs["printer"] = [line.rstrip(" ") for line in lines]
                    if intermediate:
                        obs["steps"] = intermediate
                    observations.append(obs)
                    key("Return")
                    for name in "system":
                        key(name)
                    key("Return")
            expect("EDIT-DONE")
        finally:
            if vm.poll() is None:
                try:
                    send("quit")
                    vm.wait(timeout=2)
                except subprocess.TimeoutExpired:
                    vm.kill()
                    vm.wait()
    if 301 in sequences:
        index = list(sequences).index(301)
        for version, observations in zip(("ref", "exe"), results):
            report = read(folder / "b.img", version + ".KEY")
            if report is None or len(report.splitlines()) != 10:
                raise RuntimeError(f"Incomplete {version} function key report")
            observations[index]["macros"] = [bytes(map(int, row.split())).decode("ascii")
                                               for row in report.splitlines()]
    return results
