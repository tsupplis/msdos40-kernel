# CP/M-86 programs on MS-DOS

`CPM86` runs CP/M-86 1.1 `.CMD` programs on MS-DOS. Programs use ordinary DOS
files, so nothing needs converting.

```
B>CPM86 STAT *.CMD
B>CPM86 ASM86 HELLO
B>CPM86 TURBO
```

| Command | Purpose |
|---|---|
| `CPM86 [d:]program [arguments]` | Run a `.CMD` program from the current directory of a drive |
| `CPMBDOS` | Optional: keep the BDOS resident (6.0 KB). `LOADHIGH CPMBDOS` uses upper memory |
| `CPMBDOS /U` | Remove it |

`CPM86` needs no installation. If `CPMBDOS` is resident, `CPM86` uses it, which
leaves more memory to the program. Otherwise it provides the BDOS at INT E0h
only while the program runs. Both behave the same. `CPM86` ignores a `CPMBDOS` from
another build, so remove the old one before you load a new one.

Both programs are on the 1.44 MB system disk, the second 720 KB disk and the fourth
360 KB disk. For the tests and the source layout, see [BUILD.md](BUILD.md).

## What to expect

- **Screen.** Output goes to DOS unchanged until the program sends its first
  `ESC`. From then on the screen behaves as the IBM PC console of CP/M-86: 24
  rows and its VT52-style codes for cursor, erasing, colours and modes.
- **Keys.** Arrow and editing keys send the CP/M-86 default codes, for example
  `ESC A` for Up. Function keys and other extended keys are ignored.
- **^C** reaches the program as a key. In line input (function 10) it ends the
  program.
- **Redirection** works: `CPM86 STAT >LIST.TXT`. Screen codes go to the file.
- **Afterwards** DOS is as it was: memory, current drive, ^C checking and every
  interrupt vector. This also holds after a debugger such as `DDT86`.
- **Disk sectors** are out of reach. Programs that ask the CP/M BIOS for sectors,
  such as formatters, get an error and no disk is touched.

Tried by hand on MS-DOS 4.01: `STAT`, `PIP`, `ASM86`, `GENCMD`, `SUBMIT`, `DDT86`,
MBASIC, Zork I, and Turbo Pascal 3.01A up to its menu.

## SUBMIT

`SUBMIT.CMD` runs the commands in a `.SUB` file, as on CP/M:

```
B>CPM86 SUBMIT BUILD HELLO
```

A program can also chain to any of these commands with function 47.

| Command | Action |
|---|---|
| A program name | Runs the `.CMD` file |
| `DIR`, `TYPE`, `ERA` | `COMMAND.COM` runs `DIR`, `TYPE` or `DEL`, so the output and questions are those of DOS |
| `DIRS` | The same as `DIR`. It does not select system files |
| `REN new=old` | Renames a file |
| `USER n` | Sets the user number that the next programs start with |
| `B:` | Changes the drive until the run ends. The submit file is still found |
| `; text` | Comment |

As on CP/M-86, a failed command does not stop the run.
^C between two commands does, which CP/M-86 ignores. `CPM86` returns error level 1
if the last command was not found or could not start.

## Limits

- Function 10 accepts one character less than the buffer size, as on DOS.
- Function 0 always ends the program, even if it asks to stay resident.
- `.CMD` files with absolute groups are refused. Only system loaders use them.
- Screen codes for device redirection, palette, function key text and the status
  line (`ESC d`-`h`, `/`, `:`, `0`, `1`) are accepted without effect.
- Beyond 512 KB into a file, the position bytes in the FCB differ from CP/M-86:
  the extent byte goes on above 31 and S2 is not used. Function 36 is correct.
- Programs that write to the disk or keyboard hardware directly are not
  supervised.

### SHARE

With `SHARE` loaded, DOS allows only the number of open FCB files set by `FCBS`
in `CONFIG.SYS`, and closes the oldest one when it needs room. The default of 4
is too low for compilers. Use:

```
FCBS=16,16
```

Without `SHARE`, no setting is needed.

### emu2

`CPM86` runs under `emu2`, with these differences:

- `CPMBDOS` does not: `emu2` has no resident programs.
- Set `EMU2_FULLSCREEN=1` for full-screen programs.
- `DIR`, `TYPE` and `ERA` need a `COMMAND.COM` and its DOS version:
  `EMU2_DOSVER=4 emu2 cpm86.exe SUBMIT BUILD -- COMSPEC=COMMAND.COM`.
  `TYPE` fails with the one from MS-DOS 4.
- A read-only attribute is accepted but not stored, and `ESC y` does not select
  the monochrome mode.

## BDOS functions

*Full*: behaves as CP/M-86 1.1 for programs. *Partial*: see the remark.
*No effect*: accepted, returns 0.

| No. | Function | Support | Remark |
|---|---|---|---|
| 0 | System reset | Partial | Always releases the program |
| 1 | Console input | Full | |
| 2 | Console output | Full | |
| 3 | Reader input | Full | DOS `AUX` |
| 4 | Punch output | Full | DOS `AUX` |
| 5 | List output | Full | DOS `PRN` |
| 6 | Direct console I/O | Full | |
| 7, 8 | Get, set I/O byte | No effect | |
| 9 | Print string | Full | |
| 10 | Read console buffer | Partial | DOS line editing, one character less |
| 11 | Console status | Full | |
| 12 | Version number | Full | 2.2 |
| 13 | Reset disk system | Full | |
| 14 | Select disk | Full | |
| 15 | Open file | Full | |
| 16 | Close file | Full | The file can still be used, as on CP/M |
| 17, 18 | Search for first, next | Partial | One entry per 16 KiB, with invented block numbers |
| 19 | Delete file | Full | A wildcard that matches a read-only file deletes nothing |
| 20 | Read sequential | Full | A short last record is filled with `1Ah` |
| 21 | Write sequential | Full | |
| 22 | Make file | Full | |
| 23 | Rename file | Full | |
| 24 | Login vector | Partial | The current drive only |
| 25 | Current disk | Full | |
| 26 | Set DMA offset | Full | |
| 27 | Allocation map | Partial | Invented. Its free space is the drive's, up to 8 MiB |
| 28 | Write protect disk | Full | |
| 29 | Read-only vector | Full | |
| 30 | Set file attributes | Partial | Read-only only |
| 31 | Disk parameters | Partial | An invented 8 MiB disk |
| 32 | User number | Partial | Stored and returned. All users see the same files |
| 33 | Read random | Full | Error 1, not 4, for an extent that was never written |
| 34 | Write random | Full | |
| 35 | File size | Full | |
| 36 | Set random record | Full | |
| 37 | Reset drives | Full | |
| 38, 39 | Access, free drive | No effect | As on CP/M-86 1.1 |
| 40 | Write random, zero fill | Full | Zeroes everything from the end of the file |
| 41-46 | Undefined | | Return `FFFFh` |
| 47 | Chain to program | Full | Also the commands listed under [SUBMIT](#submit) |
| 48 | Flush buffers | No effect | As on CP/M-86 1.1 |
| 49 | System data address | Partial | DMA address, drives, user number, clock, console width |
| 50 | Direct BIOS call | Partial | Console, list, punch and reader. Sector functions fail |
| 51 | Set DMA segment | Full | |
| 52 | Get DMA address | Full | |
| 53 | Largest memory region | Full | |
| 54 | Largest region at an address | Full | |
| 55 | Allocate memory | Full | |
| 56 | Allocate at an address | Full | |
| 57 | Free memory | Full | DOS keeps one paragraph when the start of a block is freed |
| 58 | Free all memory | Full | |
| 59 | Load program | Partial | No absolute groups |

Numbers above 59 return `FFFFh`.

## Performance

Seconds on an emulated 4.77 MHz PC (8088, PCE, no disk delays). The DOS column is
a DOS program making the same calls.

| Work | CP/M-86 1.1 | DOS program | `CPM86` |
|---|---|---|---|
| 2000 characters, plain | 2.5 | 2.3 | 2.6 |
| 2000 characters, after a screen code | 2.5 | | 1.7 |
| Write 200 KB | 7.0 | 9.9 | 10.8 |
| Read 200 KB | 4.0 | 7.1 | 7.8 |
| 400 random reads | 23.4 | 18.4 | 18.6 |

File access costs 1-10% more than in a DOS program.
