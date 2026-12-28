"""Run one DOS program against scratch files with bounded, redirected I/O."""
import os
import subprocess

from .work import scratch


def run(program, folder, *args, stdin=b""):
    env = dict(os.environ, EMU2_DRIVE_C=str(folder), EMU2_DRIVE_B=str(folder),
               EMU2_CWD="C:\\", EMU2_DOSVER="4.00")
    return subprocess.run([os.environ.get("EMU2", "emu2"), program, *args],
                          cwd=folder, env=env, input=stdin, capture_output=True, timeout=10)
