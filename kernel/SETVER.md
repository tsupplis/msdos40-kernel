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

`SETVER 4.00` forces 4.00 even for programs with a filename rule. After
`/DEF`, DOS reports 3.40 for the first four queries from `WIN200.BIN` and
for every query from eight other names, including `IBMCACHE.COM`. The shell's
`VER` command displays the active override or the native build banner, 4.01N.
[Filename table](dos/msinit.asm#L608-L624)

SETVER.COM uses a private INT 2Fh service to update the resident kernel word
`SessionVersion`. INT 21h/AH=30h returns an active override before consulting
the filename rule. Zero selects native reporting.
[Service interface](../asminc/setver.inc) · [Version query](dos/getset.asm) · [Regression test](../test/check_setver)
