# Extended GW-BASIC 4.01N

## Source credits

This port combines Microsoft's 1983 interpreter with the MASM compatibility changes and PC-specific routines from TK Chia's fork of Diomidis Spinellis's reconstruction. [Microsoft GW-BASIC](https://github.com/microsoft/GW-BASIC) · [Diomidis Spinellis's reconstruction](https://github.com/dspinellis/GW-BASIC) · [TK Chia's fork](https://codeberg.org/tkchia/GW-BASIC)

Stjepan Gros wrote `oem.asm`. TK Chia wrote or reconstructed additional routines in that module and supplied `oemcbk.asm` (Ctrl-Break and Pause), `oemev.asm` (peripheral events) and `oemsnd.asm` (sound). The source comments identify routines reconstructed from Microsoft's MS-DOS 1.25 `BASICA.COM`.

The OEM startup banner credits D. Spinellis, S. Gros and T.K. Chia, 2020–2022. Retain that credit, the source attribution comments and the MIT notice when modifying or redistributing this port. [MIT license](LICENSE.md)

## Build and run

The interpreter sources follow TK Chia's `tkchia/devel` at [1432e385](https://codeberg.org/tkchia/GW-BASIC/commit/1432e385776554e43784b411eda7b8b2a9709e73) (5 October 2026). This build targets `GWBASIC.EXE`. The internal label for `INSTR` avoids a reserved name in the SDK's MASM. The OEM keyboard, sound and joystick routines poll for progress because emu2 treats a guest HLT instruction as program termination.

When an assembler symbol conflicts with a MASM reserved word, prefix the symbol with `GW_`: `CALL GW_PUSHF` calls the BASIC routine, while `PUSHF` is still the processor instruction. Keep BASIC keywords unchanged; for example, `R2 NAME,GW_NAME` pairs the `NAME` token with its renamed handler.

Run `make gwbasic` at the repository root. On the full DOS floppy, type `GWBASIC` for the editor or `GWBASIC DEMO.BAS` to run a file. Type `SYSTEM` to return to DOS. On the host, run `emu2 gwbasic/gwbasic.exe`. Run `make -C gwbasic test` for the emu2 regressions.

The shared language regressions adapt cases from `cpm86-msbasic/tests`. They check arithmetic, strings, arrays, error recovery, DOS files and program editing. If `gwbasic/gwbasic.ref` is present, the emu2 check runs the same cases with the reference interpreter in a separate directory. The PCE suite runs them against the executable on the full DOS floppy.

With the 3.23 reference present, `make -C gwbasic test` also exchanges ASCII, tokenized and protected programs, sequential data, random records and BSAVE blocks in both directions. The check covers the shared language subset. The suite checks matching physical file lengths. The directory commands and `TIMER` keyword use the 3.23 token values. Their implementation draws on TK Chia's GWBASICA updates.

### GW-BASIC 3.23 compatibility work

The [numbered 3.23 equivalence inventory](EQUIVALENCE.md) records observed matches, known differences, untested behavior, and intentional startup changes.

## Language extensions

The extra keywords have their own tokens. Existing 3.23 token assignments stay unchanged. Use these keywords only in programs intended for Extended GW-BASIC. The [screen table](#screen-modes) covers the VGA extensions.

| Syntax | Behavior |
|---|---|
| `COMMAND$` | Returns the text after the program name and interpreter switches. The first ordinary argument starts the text. Case, spaces and subsequent slashes are preserved. DOS can leave trailing spaces when removing redirection. For exact comparisons place redirection before the program name, as in `GWBASIC >OUT.TXT HELLO.BAS Thierry`. With `GWBASIC HELLO.BAS Thierry`, `PRINT COMMAND$` prints `Thierry`. |
| `DIR$("*.BAS")` | Starts a DOS wildcard search and returns the first matching name, including matching subdirectories. `DIR$` or `DIR$()` returns the next name. An empty string ends the search. A new pattern replaces the previous search. |
| `LBOUND(A%[,dimension])`, `UBOUND(A%[,dimension])` | Return the first and last legal subscripts of an existing array. The dimension defaults to 1 and counts from the left. With `OPTION BASE 1` and `DIM A%(3,5)`, `LBOUND(A%)` is 1 and `UBOUND(A%,2)` is 5. An invalid dimension raises error 9. |
| `SLEEP [seconds]` | Waits for a key or the requested number of seconds (0–32767). Zero returns immediately. Omit the argument to wait indefinitely for a key. The key stays available to `INKEY$`. The wait yields to DOS and uses the BIOS wait service where available. |

```basic
10 F$=DIR$("*.BAS")
20 IF F$="" THEN END
30 PRINT F$:F$=DIR$:GOTO 20
```

### Binary files and SEEK

`OPEN "DATA.BIN" FOR BINARY AS #1` opens a disk file for reading and writing, creating it if missing and preserving existing bytes. Use `PUT #1,position,variable` and `GET #1,position,variable`. An omitted position uses the current cursor. Positions start at 1. `SEEK #1,n` sets the next position and `SEEK(1)` returns it. `LOC(1)` is the zero-based offset, `LOF(1)` is the byte length and `EOF(1)` tests whether the cursor has reached or passed the end.

```basic
10 OPEN "DATA.BIN" FOR BINARY AS #1
20 X%=&H1234:A$="A"+CHR$(0)+"B"
30 PUT #1,1,X%:PUT #1,,A$
40 SEEK #1,1:B$=SPACE$(3)
50 GET #1,,Y%:GET #1,,B$
60 PRINT HEX$(Y%);LEN(B$);SEEK(1)
70 CLOSE #1
```

Integers occupy two little-endian bytes. Single and double values use four and eight bytes in Microsoft Binary Format. Strings transfer exactly their current length without a prefix. Allocate the receiving string first. A short read raises error 62 and leaves the variable and logical cursor unchanged. Use `GET` for binary input, including NUL and Ctrl-Z.

### Calling 8086 assembler from BASIC

See [Writing native 8086 extensions](EXTASM.md) for a step-by-step tutorial, stack diagrams, a string example and troubleshooting.

Run `make -C gwbasic examples` at the repository root. Copy each matching `.BAS` and `.BIN` pair from `gwbasic/examples` into the same DOS directory. The SDK builds flat images with MASM, LINK and EXE2BIN. LINK's missing-stack warning is expected because these routines use BASIC's stack.

* [ADDONE.BAS](examples/addone.bas) calls [ADDONE.ASM](examples/addone.asm) with one integer by reference. Run `GWBASIC ADDONE.BAS` to change 41 to 42.
* [SUMARR.BAS](examples/sumarr.bas) passes the first element of an integer array, a count and a result variable to [SUMARR.ASM](examples/sumarr.asm). Run `GWBASIC SUMARR.BAS` to sum 10, 20, −3 and 15. BASIC prints 42.

```basic
10 DIM M%(15):X%=41
20 LOADASM "ADDONE.BIN",P%,M%
30 CALL P%(X%)
40 PRINT X%:SYSTEM
```

`LOADASM filename$,entry%,buffer%` reads a trusted, position-independent raw binary into an existing integer array. It sets `DEF SEG` to BASIC's data segment and writes the offset of the first byte to an integer scalar. Execution starts only on `CALL`. Empty or oversized images raise error 5. A buffer of 16 integers holds 32 bytes. DOS EXE headers and relocations are unsupported.

Create all variables before loading. Adding scalars or erasing arrays can move the buffer. Reload before calling again if it moves. Keep the buffer intact and use the default `DEF SEG`. Machine code runs with full access to BASIC's memory.

BASIC pushes argument offsets from left to right. After `PUSH BP` and `MOV BP,SP`, the last offset is at `[BP+6]`, the preceding offset at `[BP+8]`, and so on. Access the values through DS. Preserve registers and segment state, restore the stack and use `RETF 2` for one argument or `RETF 6` for three. The array example trusts the supplied element count and wraps its sum at 16 bits.

## Startup and display

`GWBASIC /NOB /NOR DEMO.BAS` loads the program and stops at the editor's `Ok` prompt. Type `LIST` to inspect it or `RUN` to execute it. The switches follow the CP/M-86 MBASIC 5.50 command-line extensions. They accept mixed case and may appear before or after the filename.

| Switch | Effect |
|---|---|
| `/NOB[ANNER]` | Suppresses the heading, free-memory count and function-key labels. |
| `/NOR[UN]` | Loads the named program and waits for an editor command. |
| `/M:[bytes][,paragraphs]` | Limits the BASIC workspace in bytes and optionally the DOS allocation above the BASIC code in 16-byte paragraphs. For example, `/M:&HC000,4096` gives BASIC 49152 bytes in a 64 KiB data area. |
| `/C:n` | Sets the receive buffer size per COM port (default 256 bytes). |
| `/D` | Uses double precision for double arguments to `SQR`, `SIN`, `COS`, `TAN`, `ATN`, `LOG` and `EXP`, and for `^` when either operand is double. |
| `/I` | Preallocates one fixed buffer per file number so FIELD variables retain their addresses across CLOSE and reopen. |
| `/F:n`, `/S:n` | With /I, sets the highest user file number (default 3) and maximum random record size (default 128). Ordinary startup allocates files and records dynamically. |

At ordinary startup, BASIC keeps up to 64 KiB from its final data segment and returns surplus memory to DOS for `SHELL`. The second operand of `/M` overrides this paragraph count. Both `SHELL "command"` and interactive `SHELL` run the command processor named by COMSPEC. Type `EXIT` to return from the interactive shell. `ENVIRON "name=value"` updates the process environment inherited by children. An empty value removes the variable.

With an 8087 installed, double-precision multiplication and division use it, including inside the `/D` functions. Results are identical with and without the coprocessor. Single precision and double addition stay in software. BASIC preserves the 8087 control word and needs two free 8087 stack registers, so machine-code routines must leave them free on return. The [PCE comparison](../tests/test_pce_gwnpx) measured these operations 1.4 to 1.9 times faster at 4.77 MHz. PCE times only the 8087 register operations, so the gain on hardware is lower.

Redirected startup preserves the existing display. For example, `GWBASIC DEMO.BAS >RESULT.TXT` sends ordinary `PRINT` output to the DOS handle. A short write raises BASIC error 61 (disk full), and other write failures raise error 57. Unhandled write errors go to standard error.

Use `GWBASIC /NOB <COMMANDS.TXT` to execute commands from a DOS text file. `INPUT`, `LINE INPUT` and `INPUT$` also read redirected stdin. End of file at the command prompt returns to DOS. A program that requests more input at EOF can trap BASIC error 62.

The IBM PC serial backend supports COM1 and COM2. It polls the UART during BASIC execution and serial reads. Long-running machine-code calls can therefore lose incoming bytes.

An explicit `SCREEN` or `CLS` in the program still operates on the display.

### Screen modes

| BASIC mode | Resolution | Colors or attributes | Adapter |
|---|---|---|---|
| `SCREEN 0` | 40 or 80 columns × 25 rows | Text attributes depend on the adapter | MDA (80 columns), CGA, EGA, VGA |
| `SCREEN 1` | 320 × 200 | 4 colors | CGA or compatible |
| `SCREEN 2` | 640 × 200 | 2 colors | CGA or compatible |
| `SCREEN 7` | 320 × 200 | 16 colors | Color EGA or VGA |
| `SCREEN 8` | 640 × 200 | 16 colors | Color EGA or VGA |
| `SCREEN 9` | 640 × 350 | 4 attributes on 64 KB EGA, otherwise 16 colors | Color EGA or VGA |
| `SCREEN 10` | 640 × 350 | 4 monochrome attributes | Monochrome EGA |
| `SCREEN 11` | 640 × 480 | 2 colors, square pixels | VGA (4.01N extension) |
| `SCREEN 12` | 640 × 480 | 16 colors, square pixels | VGA (4.01N extension) |
| `SCREEN 13` | 320 × 200 | 256 colors | VGA (4.01N extension) |

`SCREEN 13` selects BIOS mode 13h with one page and a 40 × 25 text grid. On EGA it raises error 5 and preserves the display. Use `COLOR 213` for the drawing color and `PALETTE 0,value` for the background. Graphics `GET` stores width and height as two words followed by one byte per pixel in row order.

`PALETTE index,r+256*g+65536!*b` sets an entry from 0 to 255. Each channel ranges from 0 to 63. For example, `PALETTE 255,63` makes color 255 red. A value of −1 leaves an entry alone. `PALETTE USING A%(0)` reads 256 integer entries with red and green components and zero blue. Bare `PALETTE` restores the initial colors saved at A000:FA00–FCFF.

`SCREEN 7` through `SCREEN 10` support independent active and visible pages within the adapter's memory. At 640 × 350, a 64 KB EGA has one page and a 256 KB EGA has two. Graphics array `GET` and `PUT` store byte-aligned rows for each bit plane.

`SCREEN 11` and `SCREEN 12` each have one page (page 0) and an 80 × 30 text grid. On EGA, requesting either mode raises error 5 and preserves the current screen.

In `SCREEN 11`, use drawing attributes 0 and 1. The `COLOR` statement raises error 5. In `SCREEN 12`, use attributes 0 through 15. To try it, copy [ROSE.BAS](rose.bas) to a DOS disk and run `GWBASIC ROSE.BAS` on VGA. Each petal shows the share of wind observations from that direction. Press any key to return to DOS.

![Eight-color wind rose in SCREEN 12. The northeast petal is longest at 24 percent.](../images/rose.png)

## Original Microsoft release notes

This repo contains the original source-code for Microsoft's GW-BASIC interpreter, as of 1983.

## Announcement blog
https://devblogs.microsoft.com/commandline/microsoft-open-sources-gw-basic/

## Information

This repo:

1. Is being released for historical reference/interest purposes, and reflects the state of the GW-BASIC interpreter source code as it was in 1983
1. Will not be modified - please do not submit PR's or request changes
1. Contains no build scripts, makefiles, or tools required to generate executable binaries, nor does it contain any pre-built binaries / executables

## License

All files within this repo are released under the [MIT (OSI) License]( https://en.wikipedia.org/wiki/MIT_License) as per the [LICENSE file](https://github.com/Microsoft/GW-BASIC/blob/master/LICENSE) stored in the root of this repo.

## Contributing

The source files in this repo are for historical reference and will remain read-only and unmodified in their original state. Please  **do not** send Pull Requests suggesting any modifications to the source files.  

Further contribution guidance can be found in the [Contributor's Guide](https://github.com/Microsoft/GW-BASIC/blob/master/CONTRIBUTING.md) stored in the root of this repo.

## Code of Conduct

This project has adopted the [Microsoft Open Source Code of Conduct](https://opensource.microsoft.com/codeofconduct/).  For more information see the [Code of Conduct FAQ](https://opensource.microsoft.com/codeofconduct/faq/) or contact [opencode@microsoft.com](mailto:opencode@microsoft.com) with any additional questions or comments.
