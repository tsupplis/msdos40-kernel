"""PCE monitor sessions for BIOS keyboard and VGA text-mode tests."""
from contextlib import contextmanager
import os
import re
import subprocess
import time

from .pcecfg import write_config


@contextmanager
def console(folder, *disks, **config):
    write_config(folder, *disks, **config)
    binary = os.environ.get("PCE_HEADLESS") or "pce-ibmpc"
    with (folder / "pce.log").open("wb") as log, subprocess.Popen(
        [binary, "-c", "pce.cfg", "-t", "null", "-g", "vga"],
        cwd=folder, stdin=subprocess.PIPE, stdout=log, stderr=log, text=True
    ) as proc:
        monitor = Monitor(folder, proc)
        try:
            yield monitor
        finally:
            if proc.poll() is None:
                try:
                    monitor.send("quit")
                    proc.wait(timeout=5)
                except (BrokenPipeError, subprocess.TimeoutExpired):
                    proc.kill()
                    proc.wait(timeout=5)
    # PCE ignores a key name it does not know, so the case would not run.
    rejected = set(re.findall(r"unknown key: (\S+)", (folder / "pce.log").read_text(errors="replace")))
    if rejected:
        raise AssertionError(f"PCE does not know the key names {sorted(rejected)}")


class Monitor:
    def __init__(self, folder, proc):
        self.folder = folder
        self.proc = proc

    def send(self, command):
        self.proc.stdin.write(command + "\n")
        self.proc.stdin.flush()

    def key(self, name):
        self.send(f"key {name}\nc 20000")

    def type_text(self, value):
        for ch in value:
            self.key("Space" if ch == " " else ch)

    def capture(self, deadline, cycles=200000, *, cursor=False):
        """Read 80x25 character and attribute cells. The final save signals completion."""
        screen = self.folder / "screen.bin"
        marker, size = screen, 4000
        request = f'c {cycles}\nsave "screen.bin" bin b800:0 fa0'
        if cursor:
            marker, size = self.folder / "cursor.bin", 2
            request += '\nsave "cursor.bin" bin 40:50 2'
        marker.unlink(missing_ok=True)
        self.send(request)
        while not marker.exists() or marker.stat().st_size != size:
            if self.proc.poll() is not None or time.monotonic() >= deadline:
                raise RuntimeError(f"No complete screen capture from {self.proc.args[0]}. "
                                   "Set PCE_HEADLESS to a monitor-capable headless build.")
            time.sleep(.005)
        cells = screen.read_bytes()
        if len(cells) != 4000:
            raise RuntimeError(f"Incomplete PCE screen ({len(cells)} bytes)")
        return cells

    def cursor(self, cycles=2000):
        """Run briefly, then return the BIOS cursor column, row and shape of page 0."""
        marker = self.folder / "shape.bin"
        marker.unlink(missing_ok=True)
        self.send(f'c {cycles}\nsave "shape.bin" bin 40:50 12')
        deadline = time.monotonic() + 10
        while not marker.exists() or marker.stat().st_size != 18:
            if self.proc.poll() is not None or time.monotonic() >= deadline:
                raise RuntimeError("No cursor state from the monitor")
            time.sleep(.001)
        data = marker.read_bytes()
        return data[0], data[1], int.from_bytes(data[16:18], "little")

    def video_calls(self, *keys, cycles=400000):
        """Press keys; return the (AH, CX) of each BIOS video call they caused."""
        log = self.folder / "pce.log"
        self.send("log int 10 ax")
        self.capture(time.monotonic() + 10, 2000)
        start = log.stat().st_size
        for name in keys:
            self.send(f"key {name}")
        self.capture(time.monotonic() + 30, cycles)
        with log.open("rb") as stream:
            stream.seek(start)
            text = stream.read().decode("latin1")
        return [(int(ax[:2], 16), int(cx, 16)) for ax, cx in
                re.findall(r"int 10 \[AX=([0-9A-F]{4}) BX=[0-9A-F]{4} CX=([0-9A-F]{4})", text)]

    def expect(self, suffix, anywhere=False):
        deadline = time.monotonic() + 30
        screen = ""
        while time.monotonic() < deadline:
            cells = self.capture(deadline)
            data = cells[::2].decode("cp437")
            screen = "\n".join(data[i:i+80].rstrip() for i in range(0, 2000, 80)).rstrip()
            if screen.endswith(suffix) or (anywhere and suffix in screen):
                return cells[1::2]
            if "EDIT FAIL" in screen:
                break
        raise AssertionError(f"Expected {suffix!r}, screen was\n{screen}")
