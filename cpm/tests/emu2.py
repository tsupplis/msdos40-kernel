"""Run CPM86.EXE under emu2, the DOS emulator that also runs the build tools."""
import os
import pty
import select
import termios
import time

# What a terminal sends for the keys that differ from their DOS codes.
KEYS = {"\b": "\x7f", "⇱": "\x1b[H", "↑": "\x1b[A", "⇞": "\x1b[5~", "←": "\x1b[D", "→": "\x1b[C", "⇲": "\x1b[F",
        "↓": "\x1b[B", "⇟": "\x1b[6~", "⎀": "\x1b[2~", "⌦": "\x1b[3~", "①": "\x1bOP"}

LINE_PROMPTS = "line:", "end:"          # of the test programs, for function 10


def run(folder, command, answers=(), seconds=12):
    """Run a command, typing each (text to wait for, keys). Return its output lines."""
    process, terminal = pty.fork()          # emu2 reads keys from the controlling terminal
    if process == 0:
        os.chdir(folder)
        os.environ["EMU2_DOSVER"] = "4"     # for COMMAND.COM
        os.execvp("emu2", ["emu2", "cpm86.exe", *command.split(), "--", "COMSPEC=COMMAND.COM"])
    output, answers = b"", list(answers)
    deadline = time.monotonic() + seconds
    try:
        while time.monotonic() < deadline:
            if select.select([terminal], [], [], .05)[0]:
                try:
                    data = os.read(terminal, 4096)
                except OSError:             # Linux reports the end this way
                    data = b""
                if not data:
                    return lines(output.decode("cp437"))
                output += data
            if answers and output.decode("cp437").endswith(answers[0][0]) and \
                    line_mode(terminal) == (answers[0][0] in LINE_PROMPTS):
                os.write(terminal, "".join(KEYS.get(c, c) for c in answers.pop(0)[1]).encode())
        os.kill(process, 9)
        raise AssertionError(f"Timeout in {command}. Output:\n{output.decode('cp437')}")
    finally:
        os.close(terminal)
        os.waitpid(process, 0)


def line_mode(terminal):
    """True if the terminal edits and echoes lines. emu2 uses this for function 10 and raw mode for keys."""
    return bool(termios.tcgetattr(terminal)[3] & termios.ICANON)


def lines(text):
    """The text as an 80-column screen shows it, without blank lines."""
    rows, column = [[]], 0
    for c in text:
        if c == "\r":
            column = 0
        elif c == "\n":
            rows.append([])
        elif c == "\b":
            column -= 1
        elif c == "\t":
            column += 8 - column % 8
        else:
            if column == 80:
                rows.append([])
                column = 0
            rows[-1] += [" "] * (column - len(rows[-1]))
            rows[-1][column:column + 1] = c
            column += 1
    return [line for line in ("".join(row).rstrip() for row in rows) if line]
