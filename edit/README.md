# EDIT for MS-DOS 4.01N

`EDIT` starts an untitled buffer. `EDIT filename` opens or creates a named file. The port derives from
Salvatore Sanfilippo's Kilo. The text model, editing commands and viewport are
maintained in parallel with [EDIX for CP/M-86](https://github.com/tsupplis/cpm86-ports/tree/main/edix).
EDIT uses the PC BIOS
for keyboard input and the active text display. No ANSI.SYS is required.
Press F1 while editing or searching for keyboard help. Esc or F1 returns
to the same position and selection. Run `EDIT /?` or `HELP EDIT` for command-line usage.

Long lines wrap at the screen edge. Up and Down move by display row, and Home
and End go to the ends of the file line. Saving preserves the line breaks
you entered.

Hold Shift with arrows, Home, End, PgUp or PgDn to select text. Ctrl-C copies,
Ctrl-X cuts and Ctrl-V pastes. The clipboard lasts until EDIT exits.
Ctrl-Z undoes the last edit, up to five edits back. Each typed character,
line break, deletion, cut, paste or selection replacement counts as one edit.
Typing, Enter or paste replaces the selection. Esc clears it. Ctrl-F searches literally
and Ctrl-Shift-F folds case using the current DOS uppercase table.
The arrows in Find visit individual occurrences. After Enter, F3 repeats the
search forward and Shift-F3 repeats it backward, wrapping at the ends.
Ctrl-R replaces all literal matches throughout the file. Ctrl-Shift-R uses
the same DOS case folding. Enter the search text, then the replacement.
Find and both Replace fields accept up to 64 bytes. If you exceed the limit,
Enter or Esc dismisses the warning and cancels the operation. Accepting a
Find with no match restores the starting position. An empty replacement
deletes matches. Esc cancels either Replace prompt. One Ctrl-Z
undoes the entire operation. Ctrl-S saves. An untitled buffer prompts for a
filename. If the directory is missing, Ctrl-S prompts for another name.
Esc keeps the current name and edits. Ctrl-Shift-S saves under another name.
Ctrl-O opens an existing file and asks before discarding unsaved edits. If loading fails, the current
buffer and undo history remain available. Switching files needs enough memory
to hold both documents until the new one has loaded.

The editor reads DOS CRLF and Unix LF, including mixed files. Saving writes
CRLF for every line break, even without edits. A missing final newline, DOS
code-page bytes and an optional final Ctrl-Z are preserved. Enter inserts CRLF.
An embedded NUL or Ctrl-Z rejects the complete load. Saving needs enough
free disk space for a second copy in the target directory. A failed write
keeps the original and the edited buffer. If the final rename fails, EDIT
reports recovery filenames in the document directory. Ctrl-S leaves an
unchanged DOS-format document alone. If the destination appeared, disappeared,
or its contents changed since opening or saving, press Ctrl-S again to
confirm that version. Any other key cancels the confirmation.

## Build and capacity

Run `make -C edit` from the project root. Microsoft C 5.1 compact
model keeps code in one segment and allocates text on the far heap. Large
model would add far code calls without increasing the usable data space.
Each line stores its bytes once. Tabs expand for display only.

The limit is 32,766 text bytes per line. The contiguous row directory grows
in groups of 64 entries and must fit in one segment. Conventional memory,
line count, heap fragmentation and the space needed for an insertion
determine the usable document size.

| Measurement | Largest complete load | First refused |
|---|---:|---:|
| emu2, file-test build, 78 bytes plus CRLF per line | 450,480 bytes | 450,560 bytes |
| emu2, file-test build, 1,022 bytes plus CRLF per line | 575,488 bytes | 576,512 bytes |

The production executable also passed an interactive edit, find and save
of a 144,025-byte file under DOS 4.01N in a 640 KiB PCE machine.

## Verification

- `make -C edit test` exercises file loading, editing at allocation
  failure, streaming saves, replacement and rollback with the target runtime.
- `test/check_cmdhelp` compares the command's help with the shared viewer.
- `test/check_screenedit` boots the full floppy and checks BIOS keyboard
  input, screen output and the saved file on a scratch FAT floppy. Both this
  check and the command-line editing check (`test/check_edit`) use
  `pce-ibmpc` from PATH. Set `PCE_HEADLESS` to the headless executable if
  the default build needs a desktop session.
- The base, distribution and full images include EDIT.EXE and EDIT.LIC.

## Maintaining alignment with CP/M-86 EDIX

EDIT and EDIX keep independent copies of the same portable source. The four
mirrored files are `edcore.c` (rows, clipboard, undo, search, replacement and
viewport), `edcmd.c` (commands and prompts), `editor.h` (document state and
interfaces) and `screen.h` (console interface). Compare those files byte for
byte when porting a change and run each editor's own tests. The build uses
only its local copies. The BIOS console, DOS file semantics, startup, help
and platform settings remain in this directory's adapters.

## Following an edit through the source

Consider pressing Backspace at the start of the second line of a file.

1. `editorLoop` reads a logical key and asks `selected()` for the affected
   range. With no selection, both ends are at the caret. For Backspace,
   `applyEdit` extends the start to the end of the preceding line. This
   selects exactly the stored line break. See [edcmd.c](edcmd.c) and
   [edcore.c](edcore.c).
2. The undo entry captures that break, the caret, the selection and the
   previous dirty flag. `editorDelete` gets space for the joined text
   before removing the second row. If the allocation fails, both rows and
   the existing undo history survive. After a successful join, undo can
   reinsert the break at the join and restore the old caret.
3. On the next refresh, `editorRefreshScreen` converts file-byte offsets
   into display columns and wrapped rows. A tab occupies one stored byte
   but can cover up to eight cells. A visual wrap has no stored break to
   delete. The renderer passes complete display rows to `screenLine` and
   finishes the frame with `screenCursor`. See [editor.h](editor.h) and
   [screen.h](screen.h).

**Opening another file.** `openDocument` keeps the old row table alive
while `editorOpen` builds the new one. On failure it frees the partial load
and restores the old state. On success it frees the old rows and discards
their undo records. The clipboard owns its text separately and survives
the switch. See [edcmd.c](edcmd.c) and [docfile.c](docfile.c).

**Tracing a DOS save.** `editorOpen` fingerprints the bytes read from disk
before normalizing LF to CRLF. `editorSave` fingerprints the bytes it writes
to a temporary in the destination directory. During commit, the original
moves to a backup name so its actual contents can be checked before the
temporary takes its place. On a conflict, the old file is restored and the
command can ask for confirmation. A failed rollback reports the retained
backup and edited copy. The save tests inject failures into these renames
and inspect the files left on disk. See [docfile.c](docfile.c),
[fsave.c](fsave.c) and [test-save.py](test-save.py).

**Tracing a DOS key or redraw.** For selection on an XT keypad, start in
`editorReadKey`, where the BIOS scan code, ASCII byte and shift flags are
available together. For stale highlighting, follow the character *and*
attribute of the affected cell through `screenLine`. Its cached value
determines whether EDIT issues a BIOS write on the active page. F1 uses
the built-in screen and returns to the interrupted prompt or document.
Command-line `EDIT /?` launches the DOS help viewer. See
[screen.c](screen.c) and [edit.c](edit.c).
