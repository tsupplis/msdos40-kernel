/* DOS startup and built-in keyboard help.
 * Derived from Kilo. Copyright (c) 2016 Salvatore Sanfilippo.
 * Copyright (c) 2026 tsupplis. See LICENSE.md. */

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <errno.h>
#include <io.h>
#include <process.h>
#include "fsave.h"
#include "screen.h"

#include "editor.h"

/* The built-in F1 page must fit a 40-column, 25-row text mode. Keep the
 * footer on the last row. Closing Help returns to the calling prompt or
 * document. The separate /? path in main delegates to the DOS help viewer. */
void editorHelp(void)
{
    static const char *lines[] = {"EDIT Help",
                                  "Up / Down       Move one display row",
                                  "Home / End      Line start / end",
                                  "PgUp / PgDn     Move one screen",
                                  "Enter           Split line",
                                  "Backspace / Del Delete left / at cursor",
                                  "Shift+movement  Extend selection",
                                  "Esc             Clear selection",
                                  "Ctrl-C / Ctrl-X Copy / cut selection",
                                  "Ctrl-V          Paste at cursor or",
                                  "                over selection",
                                  "Ctrl-Z          Undo (five edits)",
                                  "Ctrl-F          Find exact text",
                                  "Ctrl-Shift-F    Find ignoring case",
                                  "  Arrows        Visit each match",
                                  "  Enter / Esc   Accept / go back",
                                  "F3 / Shift-F3   Next / previous match",
                                  "Ctrl-R          Replace all",
                                  "Ctrl-Shift-R    Replace ignoring case",
                                  "Ctrl-O          Open file",
                                  "Ctrl-S          Save",
                                  "Ctrl-Shift-S    Save as",
                                  "Ctrl-Q          Quit (twice if unsaved)",
                                  "Lines wrap on screen; saves use CRLF."};
    int row, key;
    const char *line;
    for (row = 0; row < E.height + 1; ++row) {
        line =
            (unsigned)row < sizeof(lines) / sizeof(lines[0]) ? lines[row] : (const char *)"";
        screenLine(row, line, strlen(line), row == 0 ? 0x70 : 7, 0, 0);
    }
    line = "Esc or F1 to return";
    screenLine(row, line, strlen(line), 0x70, 0, 0);
    screenCursor(row, 0);
    do {
        key = editorReadKey();
    } while (key != ESC_KEY && key != HELP_KEY);
}


/* Load before taking over the screen so startup errors go to the console.
 * Once the screen is open, main owns cleanup after the command loop exits. */
int main(int argc, char **argv)
{
    int status;
    if (argc == 2 && !strcmp(argv[1], "/?")) {
        status = spawnlp(P_WAIT, "HELP.COM", "HELP", "EDIT", NULL);
        if (status >= 0)
            return status;
        fputs("No help available\n", stderr);
        return 1;
    }
    if (argc > 2 || (argc == 2 && !validName(argv[1]))) {
        fputs("EDIT: Invalid parameter.\n", stderr);
        return 1;
    }
    if (!editorOpen(argc == 2 ? argv[1] : "", 1)) {
        fputs("EDIT: Cannot load complete text file.\n", stderr);
        return 1;
    }
    if (!isatty(0) || !isatty(1) || !screenOpen(&E.height, &E.width)) {
        fputs("EDIT: PC text console required.\n", stderr);
        return 1;
    }
    editorLoop();
    screenClose();
    return 0;
}
