# SETVER

`SETVER 3.3` makes DOS report **3.30** immediately to every program. The
setting lives in RAM until another SETVER command changes it or DOS reboots.
Use `SETVER /DEF` before running tools such as FIND that require DOS 4.00.
DOS 5.x/6.x stores per-program rules on disk and loads them at startup.
[Microsoft KB 96767](https://jeffpar.github.io/kbarchive/kb/096/Q96767/)

| Command | Effect |
| --- | --- |
| `SETVER` | Show the current setting. |
| `SETVER major.minor` | Override the reported version, from 2.00 through 4.00 inclusive. Invalid input returns errorlevel 1 and preserves the setting. |
| `SETVER /DEF` | Restore native 4.00 reporting and DOS's filename rules. |
| `SETVER /?` | Show help. |

`SETVER 4.00` forces 4.00 even for programs with a filename rule.
`SETVER /DEF` restores the [filename rules](dos/msinit.asm#L608-L624).

DOS matches the filename and extension case-sensitively for these rules.
`COMMAND.COM` passes uppercase names to EXEC, so typing `ibmcache.com`
or `IBMCACHE.COM` at the prompt gives the program version 3.40. When a
program calls EXEC directly (INT 21h, AX=4B00h), `IBMCACHE.COM` selects
3.40 while `ibmcache.com` and `IbmCache.Com` leave the version at 4.00.

Launching `WIN200.BIN` makes DOS report 3.40 for the next four version
queries, regardless of which program asks. The countdown survives exit.
If `WIN200.BIN` queries once and exits, its parent gets 3.40 on its next
three queries and 4.00 on the fourth.

The other eight names, including `IBMCACHE.COM`, select 3.40 until the
program exits or another EXEC occurs. The shell's `VER` command displays
the active override or the native build banner, 4.01N.

SETVER.COM uses a private INT 2Fh service to update the resident kernel word
`SessionVersion`. INT 21h/AH=30h returns an active override before consulting
the filename rule. Zero selects native reporting.
[Service interface](../asminc/setver.inc) · [Version query](dos/getset.asm) · [Regression test](../tests/test_pce_setver)
