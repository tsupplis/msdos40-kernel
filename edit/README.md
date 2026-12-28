# EDIT for MS-DOS 4.01N

Run `EDIT` for an untitled buffer or `EDIT filename` to open or create a file.
Press **F1** for keyboard help while editing or searching. **F1** or **Esc**
returns to the same position and selection. For command-line help, use
`EDIT /?` or `HELP EDIT`.

EDIT derives from Salvatore Sanfilippo’s Kilo and uses the PC BIOS for keyboard
input and text display. It runs without ANSI.SYS. The base, distribution and
full images include EDIT.EXE and EDIT.LIC.

## Editing

| Keys | Action |
| --- | --- |
| Up / Down | Move one display row. Long lines wrap at the screen edge. |
| Home / End | Move to the start or end of the file line. |
| Shift + arrows, Home, End, PgUp or PgDn | Select text. Esc clears the selection. |
| Ctrl-C / Ctrl-X / Ctrl-V | Copy, cut or paste. The clipboard survives file switches until EDIT exits. |
| Ctrl-Z | Undo up to five edits. Each character, line break, deletion, cut, paste or selection replacement counts once. |
| Ctrl-F / Ctrl-Shift-F | Find literal text. The shifted form ignores case using the DOS uppercase table. |
| F3 / Shift-F3 | Repeat the accepted search forward or backward, wrapping at either end. |
| Ctrl-R / Ctrl-Shift-R | Replace all literal matches throughout the file, with the same case rules as Find. |
| Ctrl-S / Ctrl-Shift-S | Save / Save As. An untitled buffer prompts for a name. |
| Ctrl-O | Open an existing file. EDIT asks before discarding unsaved edits. |

Typing, Enter or paste replaces the selection. In Find, arrows visit matches.
Enter accepts the search and restores the starting position if nothing matched.
In Replace, enter the search text, then the replacement. An empty replacement
deletes matches. Esc cancels either prompt. One undo reverses Replace All.
All three fields accept 64 bytes. On overflow, Enter or Esc cancels.

## Files and recovery

EDIT reads CRLF, LF and mixed line endings. Enter inserts a line break and
saving writes each break as CRLF, including on an unedited LF file. Screen
wraps add no breaks. EDIT preserves DOS code-page bytes, a missing final
newline and an optional final Ctrl-Z. An embedded NUL or Ctrl-Z rejects the load.

- **Open** needs room for both documents until the new one loads. Failure preserves the current buffer and undo history.
- **Save** needs disk space for a second copy in the target directory. Ctrl-S skips an unchanged DOS-format file. If the directory is missing, enter another name or press Esc to keep the current name and edits.
- **External changes** need confirmation. If the destination appeared, disappeared or changed since the last open or save, press Ctrl-S again to accept that version. Any other key cancels.
- **Write failures** preserve the original and the edited buffer. If the final rename fails, EDIT reports recovery filenames in the document directory.

## Build, limits and tests

Run `make -C edit` from the repository root. Microsoft C 5.1 compact model
keeps code in one segment and text on the far heap. Each line holds up to
32,766 text bytes. The row directory grows in blocks of 64 entries within one
segment. Capacity depends on line count, available conventional memory, heap
fragmentation and space needed for the next edit.

| emu2 file-test input | Largest complete load | First refused |
| --- | ---: | ---: |
| 78 bytes + CRLF per line | 450,480 bytes | 450,560 bytes |
| 1,022 bytes + CRLF per line | 581,632 bytes | 582,656 bytes |

These are measurements of the file-test executable, which omits the keyboard
loop and links separate diagnostic objects for allocation and file failures.
The tests exercise wrapping through cursor movement and verify undo history
by undoing edits through the same interface as the keyboard loop.

The production executable passed an interactive edit, find and save on a
144,025-byte file under DOS 4.01N in PCE with 640 KiB.

| Check (from repository root) | Coverage |
| --- | --- |
| `make -C edit test` | File loading, allocation failures, streaming saves, replacement and rollback |
| `tests/test_emu2_cmdhelp` | Command help against the shared viewer |
| `tests/test_pce_edit` | Command-line editing in PCE |
| `tests/test_pce_screenedit` | Full-floppy boot, BIOS keyboard and display, saved bytes on a scratch FAT floppy |

The PCE checks use `pce-ibmpc` from PATH. Set `PCE_HEADLESS` to a headless
executable if the default build requires a desktop session.

## Maintaining the port

EDIT and [CP/M-86 EDIX](https://github.com/tsupplis/cpm86-ports/tree/main/edix)
build from independent local copies. When porting changes, compare `edcore.c`,
`edcmd.c`, `editor.h` and `screen.h` byte for byte and run each editor’s tests.
Keep DOS startup, help, file handling, BIOS console and platform settings local.

- **Editing and undo.** Backspace at a line start selects the preceding break.
  Undo records it with the caret, selection and dirty flag. `editorDelete`
  allocates the joined row before removing the old rows. [edcmd.c](edcmd.c), [edcore.c](edcore.c)
- **File transactions.** `openDocument` switches row tables after a complete load.
  Open fingerprints bytes before newline conversion. Save fingerprints the
  temporary copy and checks the renamed original before commit. Tests inject
  rename failures and inspect recovery files. [docfile.c](docfile.c), [fsave.c](fsave.c), [test_emu2_save.py](tests/test_emu2_save.py)
- **Keyboard and display.** For XT selection bugs, inspect the scan code, ASCII
  byte and shift flags in `editorReadKey`. For wrap bugs, trace byte offsets
  through `editorRefreshScreen` (one tab spans up to eight cells). For stale
  highlighting, check the cached character and attribute in `screenLine`.
  [screen.c](screen.c), [screen.h](screen.h)
