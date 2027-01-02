"""Boot MS-DOS or the reference CP/M-86 in PCE and run commands at the prompt."""
from contextlib import contextmanager
import itertools
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import time

CPM = Path(__file__).resolve().parents[1]
ROOT = CPM.parent
sys.path.insert(0, str(ROOT / "tests"))
from common.console import Monitor  # noqa: E402
from common.pcecfg import write_config  # noqa: E402

DATA_SECTOR = 33                # of a 1.44 MB floppy

KEYS = {" ": "Space", ":": "+Shift Semicolon -Shift", ".": "Period", "/": "Slash", "+": "+Shift Equal -Shift",
        "*": "+Shift 8 -Shift", "?": "+Shift Slash -Shift", ">": "+Shift Period -Shift", "$": "+Shift 4 -Shift",
        "\r": "Return", "\b": "Backspace",
        "\x03": "+Ctrl c -Ctrl", "⇱": "Home", "↑": "Up", "⇞": "PageUp", "←": "Left", "→": "Right", "⇲": "End",
        "↓": "Down", "⇟": "PageDown", "⎀": "Insert", "⌦": "Delete", "①": "F1"}


class Machine:
    def __init__(self, monitor, prompt, rows):
        self.monitor, self.prompt, self.rows = monitor, prompt, rows

    def type(self, text):
        for character in text:
            self.monitor.key(KEYS.get(character, character.lower()))

    def screen(self):
        cells = self.monitor.capture(time.monotonic() + 15)
        text = cells[::2].decode("cp437").replace("\0", " ")
        lines = [text[i:i + 80].rstrip() for i in range(0, self.rows * 80, 80)]
        while lines and not lines[-1]:
            lines.pop()
        return lines

    def wait(self, done, seconds=12):
        deadline = time.monotonic() + seconds
        while time.monotonic() < deadline:
            lines = self.screen()
            if done(lines):
                return lines
        raise AssertionError("Timeout. Screen:\n" + "\n".join(lines))

    def run(self, command, answers=(), seconds=12):
        """Run a command, typing each (text to wait for, keys). Return its output lines."""
        echo = (self.prompt + command).upper()
        count = sum(line.upper() == echo for line in self.screen())
        self.type(command + "\r")

        def output(lines):
            last = max(i for i, line in enumerate(lines) if line.upper() == echo)
            return lines[last + 1:]

        def started(lines):
            return sum(line.upper() == echo for line in lines) > count or \
                any(line.upper() == echo for line in lines[-20:]) and lines[-1].upper() != echo
        for text, keys in answers:
            self.wait(lambda lines: started(lines) and lines[-1].endswith(text), seconds)
            self.type(keys)
        def ended(lines):
            return started(lines) and lines[-1] == self.prompt
        # Look twice: between two commands of a submit file the prompt is there for a moment.
        lines = self.wait(lambda lines: ended(lines) and ended(self.screen()), seconds)
        return [line for line in output(lines)[:-1] if line]

    def scenes(self, command, labels):
        """Run a full-screen program and describe the 24 CP/M rows at each label, then press a key."""
        self.type(command + "\r")
        result = []
        for label in labels:
            self.wait(lambda lines: any(label in line for line in lines))
            cells = self.monitor.capture(time.monotonic() + 15)
            column, row, shape = self.monitor.cursor()
            # DOS keeps its own cursor shape, so only its visibility is compared.
            visible = "hidden" if shape & 0x2000 else "visible"
            result += [f"{label}: cursor {row},{column} {visible}", *describe(cells[:24 * 160])]
            self.type(" ")
        self.wait(lambda lines: lines and lines[-1] == self.prompt)
        return result


def describe(cells):
    """One line per row that is not blank: its text, then its attribute runs."""
    lines = []
    for row in range(len(cells) // 160):
        line = cells[row * 160:][:160]
        text = line[::2].decode("cp437").replace("\0", " ")
        text = "".join(chr(0x2400 + ord(c)) if c < " " else c for c in text)
        # The foreground of a blank cell is invisible.
        attributes = [a & 0x70 if c == " " else a for c, a in zip(text, line[1::2])]
        runs = [f"{attribute:02X}*{len(list(run))}" for attribute, run in itertools.groupby(attributes)]
        if text.strip() or runs != ["00*80"]:
            lines.append(f"{row:2} {text.rstrip()} | {' '.join(runs)}")
    return lines


@contextmanager
def boot(folder, prompt, rows=25):
    with (folder / "pce.log").open("wb") as log, subprocess.Popen(
            [os.environ.get("PCE_HEADLESS") or "pce-ibmpc", "-c", "pce.cfg", "-t", "null", "-g", "vga"],
            cwd=folder, stdin=subprocess.PIPE, stdout=log, stderr=log, text=True) as process:
        machine = Machine(Monitor(folder, process), prompt, rows)
        try:
            yield machine
        finally:
            if process.poll() is None:
                try:
                    machine.monitor.send("quit")
                    process.wait(timeout=5)
                except (BrokenPipeError, subprocess.TimeoutExpired):
                    process.kill()


def dos_image():
    image = Path(os.environ.get("IMG", ROOT / "media/msdos40-1440.img"))
    if not image.is_file():
        raise SystemExit(f"{image} not found. Set IMG to a 1.44 MB MS-DOS 4.01 boot floppy.")
    return image


@contextmanager
def dos(folder, files, config="", autoexec="", protected=False):
    """MS-DOS with the given files on drive B, which is current and may be write-protected."""
    shutil.copyfile(dos_image(), folder / "boot.img")
    (folder / "config.txt").write_bytes(("FILES=20\r\n" + config).encode())
    (folder / "autoexec.txt").write_bytes(("@ECHO OFF\r\n" + autoexec + "PROMPT $N$G\r\nB:\r\n").encode())
    for name in ("config", "autoexec"):
        suffix = "SYS" if name == "config" else "BAT"
        subprocess.run(["mcopy", "-o", "-i", folder / "boot.img", folder / f"{name}.txt",
                        f"::{name.upper()}.{suffix}"], check=True)
    subprocess.run(["mformat", "-C", "-f", "1440", "-i", folder / "b.img", "::"], check=True)
    with (folder / "b.img").open("r+b") as image:       # free sectors as FORMAT leaves them
        image.seek(DATA_SECTOR * 512)
        image.write(b"\xf6" * (2880 - DATA_SECTOR) * 512)
    subprocess.run(["mcopy", "-i", folder / "b.img", *files, "::"], check=True)
    write_config(folder, readonly_b=protected)
    with boot(folder, "B>") as machine:
        machine.wait(lambda lines: lines and lines[-1] == "B>", 60)
        yield machine


@contextmanager
def cpm86(folder, files, kernel):
    """The reference system from a cpm86-kernel tree, with the files on drive A."""
    media = Path(kernel) / "media"
    shutil.copyfile(media / "cpm86-1440-at.img", folder / "boot.img")
    shutil.copyfile(media / "diskdefs", folder / "diskdefs")
    for file in files:
        subprocess.run(["cpmcp", "-T", "raw", "-f", "cpm86-1440", "boot.img", file,
                        "0:" + Path(file).name.lower()], cwd=folder, check=True)
    config = (media / "cpm86-1440.cfg").read_text()
    config = re.sub(r"(?m)^path\s*=.*", f'path = "{media / "rom"}"', config)
    config = re.sub(r"(?ms)^disk\s*\{.*?^\}", "", config)
    config += '\ndisk { drive = 0 type = "auto" file = "boot.img" }\n'
    (folder / "pce.cfg").write_text(config)
    with boot(folder, "A>", 24) as machine:     # row 25 is a status line
        machine.wait(lambda lines: lines and lines[-1] == "A>", 60)
        yield machine
