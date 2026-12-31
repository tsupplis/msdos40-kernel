/* DOS startup and built-in keyboard help.
 * Derived from Kilo. Copyright (c) 2016 Salvatore Sanfilippo.
 * Copyright (c) 2026 tsupplis. See LICENSE.md. */

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <io.h>
#include <process.h>
#include <dos.h>
#include <signal.h>
#include "screen.h"
#include "docfile.h"
#include "edcmd.h"

static const char helpTitle[] = "EDIT Help";

/* The DOS console also supports 40 columns. Keep one copy of each
 * shared binding so the compact list and the grouped page agree. */
static const char homeEnd[] = "Home / End      Line start / end";
static const char goLine[] = "Ctrl-G          Go to line";
static const char wordKeys[] = "Ctrl-Left/Right Previous / next word";
static const char insertMode[] = "Ins / Ctrl-K    Insert / overwrite";
static const char splitLine[] = "Enter           Split line";
static const char deleteKeys[] = "Backspace / Del Delete left / at cursor";
static const char clipboard[] = "Ctrl-C / X / V  Copy / cut / paste";
static const char undoKey[] = "Ctrl-Z          Undo (five edits)";
static const char findText[] = "Ctrl-F          Find";
static const char browseHits[] = "  Arrows        Visit each match";
static const char nextHit[] = "Ctrl-N / Ctrl-P Next / previous match";
static const char replaceText[] = "Ctrl-R          Replace all";
static const char reviewChanges[] = "Ctrl-W          Review each replacement";
static const char toggleCase[] = "  Ctrl-S        Toggle case in pattern";
static const char cancelSearch[] = "  Esc / Ctrl-Q  Cancel search or review";
static const char openFile[] = "Ctrl-O          Open file";
static const char saveFile[] = "Ctrl-S          Save";
static const char saveAs[] = "Ctrl-A          Save as";
static const char lineBreaks[] = "Lines wrap on screen; saves use CRLF.";
static const char quitEditor[] = "Ctrl-Q          Quit (twice if unsaved)";

/* Height counts document rows. Clear any unused rows and the status
 * line, leaving the last application row for the return hint. */
static void finishHelp(int row, int height)
{
    const char *hint = "Esc or F1 to return";
    int key;

    while (row <= height)
        screenLine(row++, "", 0, 7, 0, 0);
    screenLine(row, hint, strlen(hint), 0x70, 0, 0);
    screenCursor(row, 0);
    do {
        key = editorReadKey();
    } while (key != ESC_KEY && key != HELP_KEY);
}

static void compactHelp(int height)
{
    static const char *lines[] = {
        "Up/Down  Wrapped row   PgUp/PgDn  Page",
        homeEnd,
        goLine,
        wordKeys,
        insertMode,
        splitLine,
        deleteKeys,
        "Shift+move      Select, Esc clears",
        clipboard,
        undoKey,
        findText,
        browseHits,
        nextHit,
        replaceText,
        reviewChanges,
        "Ctrl-D / Ctrl-T Find/replace, any case",
        toggleCase,
        cancelSearch,
        openFile,
        saveFile,
        saveAs,
        quitEditor,
        lineBreaks
    };
    unsigned i;

    screenLine(0, helpTitle, strlen(helpTitle), 0x70, 0, 0);
    for (i = 0; i < sizeof(lines) / sizeof(lines[0]); ++i)
        screenLine(i + 1, lines[i], strlen(lines[i]), 7, 0, 0);
    finishHelp(i + 1, height);
}

static void wideHelp(int height)
{
    static const char *lines[][2] = {
        {"MOVEMENT",                                  "FIND"},
        {"Up / Down       Move by wrapped row",       findText},
        {"Left / Right    Move by character",         "Ctrl-D          Find ignoring case"},
        {"PgUp / PgDn     Page up / down",            nextHit},
        {homeEnd,                                     browseHits},
        {goLine,                                      "  Enter         Accept current match"},
        {wordKeys,                                    toggleCase},
        {"",                                          cancelSearch},
        {"",                                          ""},
        {"EDITING",                                   "REPLACE"},
        {insertMode,                                  replaceText},
        {splitLine,                                   "Ctrl-T          Replace all, any case"},
        {deleteKeys,                                  reviewChanges},
        {undoKey,                                     "  Y / N / A     Replace / skip / all"},
        {"Tab             Insert a tab",              "  Esc / Ctrl-Q  Discard entire review"},
        {"",                                          ""},
        {"SELECTION",                                 "FILES AND HELP"},
        {"Shift+move      Select text",               openFile},
        {clipboard,                                   saveFile},
        {"Esc             Clear selection",           saveAs},
        {"",                                          quitEditor},
        {lineBreaks,                                  "F1              Help"}
    };
    char line[81];
    unsigned i;

    /* Reserve one space before each column. Precision limits each cell
     * to 39 bytes and screenLine clears the rest of the row. */
    screenLine(0, helpTitle, strlen(helpTitle), 0x70, 0, 0);
    for (i = 0; i < sizeof(lines) / sizeof(lines[0]); ++i) {
        sprintf(line, " %-39.39s %.39s", lines[i][0], lines[i][1]);
        screenLine(i + 1, line, strlen(line), 7, 0, 0);
    }
    finishHelp(i + 1, height);
}

/* DOS calls this for a disk that is absent, protected or unreadable. Fail the
 * call so Open or Save reports the error. The default prompt would write
 * over the document and its Abort answer would discard unsaved edits. */
#pragma check_stack(off)
static void far failDisk(void)
{
    _hardresume(_HARDERR_FAIL);
}
#pragma check_stack(on)

/* INT 21h/33h reads (AL=0) or sets (AL=1) the system-wide BREAK flag. */
static int breakFlag(int set, int value)
{
    union REGS r;
    r.x.ax = 0x3300 | set;
    r.x.dx = value;
    intdos(&r, &r);
    return r.h.dl;
}

/* Load before taking over the screen so startup errors go to the console.
 * Once the screen is open, main owns cleanup after the command loop exits. */
int main(int argc, char **argv)
{
    int height, width;
    int status, breaks;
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
        fprintf(stderr, "EDIT: %s\n", editorOpenError());
        return 1;
    }
    if (!isatty(0) || !isatty(1) || !screenOpen(&height, &width)) {
        fputs("EDIT: PC text console required.\n", stderr);
        return 1;
    }
    /* Ctrl-C is Copy. With BREAK ON, DOS would act on it during file calls
     * and could end EDIT halfway through a save. DOS restores the interrupt
     * vectors on exit, but the BREAK flag belongs to the user. */
    breaks = breakFlag(0, 0);
    breakFlag(1, 0);
    signal(SIGINT, SIG_IGN);
    _harderr(failDisk);
    editorLoop(width == 40 ? compactHelp : wideHelp, height, width);
    screenClose();
    breakFlag(1, breaks);
    return 0;
}
