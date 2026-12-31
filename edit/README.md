# EDIT for MS-DOS 4.01N

Run `EDIT` for an untitled buffer or `EDIT filename` to open or create a file.
Press **F1** for keyboard help while editing or searching. **F1** or **Esc**
returns to the same position and selection. For command-line help, use
`EDIT /?` or `HELP EDIT`.

EDIT derives from Salvatore Sanfilippo’s Kilo and uses the PC BIOS for keyboard
input and text display. It runs without ANSI.SYS. The base, distribution and
full images include EDIT.EXE and EDIT.LIC.

## Editing

| Action | EDIT | EDIX |
| --- | --- | --- |
| Move by character or wrapped row | Arrows | Arrows |
| Start / end of logical line | Home / End | Home / End |
| Page up / down | PgUp / PgDn | PgUp / PgDn or Ctrl-J for down |
| **Go to line** | Ctrl-G | Ctrl-G |
| **Previous / next word** | Ctrl-Left / Ctrl-Right | Alt-B / Alt-F on CP/M, Ctrl-Left / Ctrl-Right on BIOS consoles |
| **Toggle insert / overwrite** | Ins or Ctrl-K | Ins or Ctrl-K |
| Split line / type tab | Enter / Tab | Enter / Tab |
| Delete left / at cursor | Backspace / Del | Backspace / Del |
| Select | Hold Shift while moving | Ctrl-B, then move |
| Clear selection | Esc | Esc or Ctrl-B |
| Copy / cut / paste | Ctrl-C / Ctrl-X / Ctrl-V | Ctrl-C / Ctrl-X / Ctrl-V |
| Undo up to five edits | Ctrl-Z | Ctrl-Z |
| Find / find ignoring case | Ctrl-F / Ctrl-D | Ctrl-F / Ctrl-D |
| Next / previous match | Ctrl-N / Ctrl-P | Ctrl-N / Ctrl-P |
| Replace all / ignore case | Ctrl-R / Ctrl-T | Ctrl-R / Ctrl-T |
| **Review replacements** | Ctrl-W | Ctrl-W |
| Toggle case in a search pattern | Ctrl-S | Ctrl-S |
| Cancel Find, Replace or Go | Esc or Ctrl-Q | Esc or Ctrl-Q |
| Open / save / save as | Ctrl-O / Ctrl-S / Ctrl-A | Ctrl-O / Ctrl-S / Ctrl-A |
| Help | F1 | F1 or Ctrl-L |
| Quit, twice to discard unsaved changes | Ctrl-Q | Ctrl-Q |

**Navigation and typing.** Ctrl-G takes a line number starting at 1.
Screen wraps do not count as lines. Word movement treats letters, digits,
underscores and bytes above 127 as word characters. In OVR mode, typing
replaces one byte or appends at the end of a line. Enter still splits the
line. Typing, Enter or paste replaces selected text in either mode.
The clipboard and typing mode survive opening another file.

**Undo.** Uninterrupted typing is one edit. So is a run of Backspace or of
Del within a line. Moving the caret, changing the selection, saving or using
another command starts a new one.

**Search.** EDIT starts in exact mode and uses the DOS uppercase table for
case-insensitive matches. EDIX starts in ASCII ignore-case mode. Ctrl-S
while entering a pattern changes the case preference for subsequent searches
and replacements. Arrows or Ctrl-N / Ctrl-P visit hits in Find. Enter accepts
a hit. EDIT leaves the caret at its start and EDIX selects the text. After
accepting, Ctrl-N / Ctrl-P repeat the search with wraparound. Esc or Ctrl-Q
cancels the preview and restores the original position and selection.

**Replacement.** Enter the search text, then the replacement. Leave the
replacement empty to delete matches. Ctrl-R and Ctrl-T replace all at once.
Ctrl-W reviews changes from the start of the file. Press Y to replace,
N to skip or A to replace this and all remaining matches. Esc or Ctrl-Q
discards the entire review, including earlier Y answers. One undo reverses
the completed set. Search and replacement fields each hold 64 bytes.

**Changed shortcuts.** Ctrl-A, Ctrl-D and Ctrl-T replace Ctrl-Shift-S,
Ctrl-Shift-F and Ctrl-Shift-R. Ctrl-N / Ctrl-P replace F3 / Shift-F3.
Shift still extends selections, including Ctrl-Left and Ctrl-Right.

## Files and recovery

EDIT reads CRLF, LF and mixed line endings. Enter inserts a line break and
saving writes each break as CRLF, including on an unedited LF file. Screen
wraps add no breaks. EDIT preserves DOS code-page bytes, a missing final
newline and an optional final Ctrl-Z. An embedded NUL or Ctrl-Z rejects the load.

- **Open** needs room for both documents until the new one loads. Failure preserves the current buffer and undo history, and the message gives the reason.
- **Save** needs disk space for a second copy in the target directory. Ctrl-S skips an unchanged DOS-format file. If the directory is missing, enter another name or press Esc to keep the current name and edits.
- **Another existing file** is replaced only after confirmation. If the name given to Save As or to a new document exists, press Ctrl-S again. Any other key cancels. EDIT replaces the document's own file without asking, and does not check whether another program changed it.
- **Unsaved changes** are any edit or undo since the last open or save. Quit and Open ask before discarding them.
- **Disk errors** (no disk, write protection) appear in the message line. EDIT never shows the DOS Abort, Retry, Fail prompt while editing.
- **Ctrl-C** always means Copy, even during a save with `BREAK ON`. EDIT restores the BREAK setting on exit.
- **Write failures** preserve the original and the edited buffer. If the final rename fails, EDIT reports recovery filenames in the document directory.

## Build, limits and tests

Run `make -C edit` from the repository root. Microsoft C 5.1 compact model
keeps code in one segment and text on the far heap. Each line holds up to
32,766 text bytes and a file up to 8,189 lines. The row directory grows in blocks of 256 entries within one
segment. Capacity depends on line count, available conventional memory, heap
fragmentation and space needed for the next edit.

| emu2 file-test input | Largest complete load | First refused |
| --- | ---: | ---: |
| 78 bytes + CRLF per line | 470,960 bytes | 471,040 bytes |
| 1,022 bytes + CRLF per line | 562,176 bytes | 563,200 bytes |

These measurements apply to the diagnostic executable. It links the command
loop without DOS startup to catch dependencies on startup code. It calls the
editor directly and injects allocation and stream failures.

The production executable passed an interactive edit, find and save on a
144,025-byte file under DOS 4.01N in PCE with 640 KiB.

| Check (from repository root) | Coverage |
| --- | --- |
| `make -C edit test` | Open, Save As, undo, word movement, overwrite, review, allocation failures and recovery files |
| `make -C edit bench` | Measure typing, undo and reverse search with production objects under emu2 |
| `tests/test_emu2_cmdhelp` | Command help against the shared viewer |
| `tests/test_pce_edit` | Command-line editing in PCE |
| `tests/test_pce_editsafe` | Ctrl-C throughout a save with `BREAK ON`, then a save to a write-protected disk |
| `tests/test_pce_screenedit` | Full-floppy boot, BIOS keyboard and display, saved bytes on a scratch FAT floppy |

The PCE checks use `pce-ibmpc` from PATH. Set `PCE_HEADLESS` to a headless
executable if the default build requires a desktop session.

`make -C edit test-build` builds the diagnostics in `tests/work/`. The
benchmark links the editing engine and file adapter without startup, commands
or display. Only `bench` runs the timings. Each workload opens a 1 KiB line,
then appends 6,000 bytes, runs 6,000 insert/undo pairs in the middle or runs
30 pairs of reverse searches (hit and miss). The median of five runs after
one warm-up includes emu2 startup and file loading.

## Maintaining the port

EDIT and [CP/M-86 EDIX](https://github.com/tsupplis/cpm86-ports/tree/main/prod/edix)
build from independent local copies. When porting changes, compare `edcore.c`,
`edcore.h`, `edview.c`, `edview.h`, `edcmd.c`, `edcmd.h`, `docfile.c`, `docfile.h`, `fsave.h`, `screen.h`,
`tests/bench.c`, `tests/bench.py`, `tests/testfile.c` and `tests/testplat.h` byte for byte and run each editor’s tests.
[testplat.c](tests/testplat.c) adapts the shared file tests to each compiler.
Keep DOS startup, help, [fsave.c](fsave.c), BIOS console and [profile.h](profile.h) local.
`fsave.h` is the contract between the shared `docfile.c` and each platform’s storage.

- **Editing and undo.** [edcore.c](edcore.c) owns the writable rows, caret,
  selection, undo history and clipboard. Other modules borrow read-only data.
  Repeated typing grows one line in 16-byte steps and retries with the exact
  size if memory is tight. Splitting a line copies the shorter half.
  A run of Backspace or Delete keeps its removed bytes in one undo entry.
  Immediate undo reuses that row's storage. A later edit can replace the
  row, so restoring the bytes may then need memory. Failed undo is retryable.
  Typing and erasing extend the newest undo entry until `editRun` is cleared.
- **File transactions.** [docfile.c](docfile.c) stages the rows before
  `installDocument` replaces the buffer. A save completes the temporary first, so the
  destination loses its name only for the final two renames. Save As adopts the new
  name and clears the dirty flag only after [fsave.c](fsave.c) installs the file. [testsave.c](tests/testsave.c) reopens the reported
  recovery paths after injected rename failures.
- **Commands.** [edit.c](edit.c) supplies the F1 page to [edcmd.c](edcmd.c).
  Its `applyEdit` maps keys to `editText` operations. The core has no
  keyboard dependency. The file layer verifies the
  name, destination and disk version on every attempt. During the command loop
  [edit.c](edit.c) ignores INT 23h and answers Fail to INT 24h.
- **Keyboard and display.** For XT selection bugs, inspect the scan code, ASCII
  byte and shift flags in `editorReadKey`. For wrap bugs, trace byte offsets
  through [edview.c](edview.c) in `editorRefreshScreen` (one tab spans up to eight cells). For stale
  text or highlighting, check the row that `screenLine` remembers and how
  `screenScroll` shifts it. The cursor stays hidden until `screenCursor` ends
  the frame. `editorLoop` skips frames while keys are ready, and `view.moved`
  limits a frame to the rows that scrolled in or the one line that changed ([screen.c](screen.c)).
