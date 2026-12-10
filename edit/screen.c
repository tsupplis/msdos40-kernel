/* IBM PC text modes. BIOS writes honour the active display page and avoid
 * CGA snow. Cache displayed cells to skip unchanged text and attributes. */
#include <bios.h>
#include <dos.h>
#include <string.h>
#include "screen.h"

static int page, rows, cols;
/* Low byte is the character, high byte its video attribute. Both normal
 * and reverse video have nonzero attributes, so zero means "needs paint". */
static unsigned short painted[50][80];

/* INT 10h/02h positions the hardware cursor on the page selected at Open.
 * The renderer also uses this to set the starting cell of each BIOS write. */
void screenCursor(int row, int col)
{
    union REGS r;
    r.h.ah = 2;
    r.h.bh = (unsigned char)page;
    r.h.dh = (unsigned char)row;
    r.h.dl = (unsigned char)col;
    int86(0x10, &r, &r);
}

/* Discard our record of what is visible. The next frame repaints every cell. */
void screenInvalidate(void)
{
    memset(painted, 0, sizeof(painted));
}

/* Adopt the current text page. Keep the final two rows for status and prompts. */
int screenOpen(int *height, int *width)
{
    union REGS r;
    /* INT 10h/0Fh returns mode in AL, columns in AH and page in BH.
     * Mask the preserve-screen bit. Modes 0..3 and 7 are text modes. */
    r.h.ah = 0x0f;
    int86(0x10, &r, &r);
    if ((r.h.al & 127) > 3 && (r.h.al & 127) != 7)
        return 0;
    page = r.h.bh;
    cols = r.h.ah;
    /* The BIOS data area at 0040:0084 holds the last row index on enhanced adapters.
     * Older BIOSes may leave it unset. Use the standard 25-row geometry
     * if the value is outside the modes our cell cache supports. */
    rows = 1 + *(unsigned char far *)0x00400084L;
    if (rows < 25 || rows > 50)
        rows = 25;
    if (cols != 40 && cols != 80)
        return 0;
    *height = rows - 2;
    *width = cols;
    screenInvalidate();
    return 1;
}

/* Paint a full-width row. Include trailing blanks in the comparison so
 * shorter text erases old characters and a selected newline stays visible. */
void screenLine(int row, const char *text, int length, int attr, int first, int last)
{
    int x = 0, n;
    unsigned short cell;
    unsigned char ch;
    union REGS r;
    while (x < cols) {
        ch = x < length ? (unsigned char)text[x] : ' ';
        cell = ((unsigned)(x >= first && x < last ? 0x70 : attr) << 8) | ch;
        if (painted[row][x] == cell) {
            x++;
            continue;
        }
        /* INT 10h/09h repeats one character and attribute at the cursor.
         * Stop a run at either highlight edge, even across identical blanks. */
        n = 0;
        do {
            painted[row][x + n++] = cell;
        } while (x + n < cols && x + n != first && x + n != last &&
                 (x + n < length ? (unsigned char)text[x + n] : ' ') == ch);
        /* Function 09h leaves the hardware cursor at the start of the run. */
        screenCursor(row, x);
        r.h.ah = 9;
        r.h.al = ch;
        r.h.bh = (unsigned char)page;
        r.h.bl = (unsigned char)(cell >> 8);
        r.x.cx = n;
        int86(0x10, &r, &r);
        x += n;
    }
}

/* Leave the shell a blank active page with the cursor at the top left. */
void screenClose(void)
{
    int y;
    for (y = 0; y < rows; ++y)
        screenLine(y, "", 0, 7, 0, 0);
    screenCursor(0, 0);
}

/* BIOS returns ASCII in the low byte and the scan code in the high byte.
 * Shift state is read separately because Ctrl-F and Ctrl-Shift-F, for
 * example, produce the same ASCII byte. Either Shift key counts. */
int editorReadKey(void)
{
    unsigned key = _bios_keybrd(_KEYBRD_READ);
    unsigned flags = _bios_keybrd(_KEYBRD_SHIFTSTATUS);
    int shifted = flags & 3;
    int ascii = key & 255, navigation;

    if (ascii == CTRL_KEY('Z'))
        return UNDO_KEY;
    if (shifted && ascii == CTRL_KEY('S'))
        return SAVE_AS;
    if (shifted && ascii == CTRL_KEY('R'))
        return REPLACE_FOLDED;
    if (shifted && ascii == CTRL_KEY('F'))
        return FIND_FOLDED;
    /* An XT can return a digit for Shift + keypad movement. With Num Lock
     * off, use its scan code to extend the selection. With Num Lock on,
     * a keypad digit is text. Scan codes 47h..51h locate the keypad. */
    if (ascii >= '0' && ascii <= '9' && (key >> 8) >= 0x47 && (key >> 8) <= 0x51)
        shifted = !(flags & 0x20);
    if (ascii && !(shifted && ascii >= '0' && ascii <= '9'))
        return ascii;
    switch (key >> 8) {
    case 61:
        return FIND_NEXT; /* F3 */
    case 86:
        return FIND_PREV; /* Shift-F3 */
    case 59:
        return HELP_KEY; /* F1 */
    case 75:
        navigation = ARROW_LEFT;
        break;
    case 77:
        navigation = ARROW_RIGHT;
        break;
    case 72:
        navigation = ARROW_UP;
        break;
    case 80:
        navigation = ARROW_DOWN;
        break;
    case 83:
        return DEL_KEY;
    case 71:
        navigation = HOME_KEY;
        break;
    case 79:
        navigation = END_KEY;
        break;
    case 73:
        navigation = PAGE_UP;
        break;
    case 81:
        navigation = PAGE_DOWN;
        break;
    default:
        return ascii;
    }
    return shifted ? navigation | SELECT_KEY : navigation;
}

/* Build the byte map for case-insensitive search. The ASCII mapping also
 * serves as the fallback when DOS supplies no usable code-page table. */
void caseTable(unsigned char *table)
{
    union REGS r;
    struct SREGS segments;
    unsigned char info[5], *buffer = info;
    unsigned char far *mapping;
    unsigned i, count;
    for (i = 0; i < 256; ++i)
        table[i] = (unsigned char)(i >= 'a' && i <= 'z' ? i - 'a' + 'A' : i);
    /* INT 21h/6502h takes the current code page and country (both FFFFh).
     * ES:DI points to a five-byte reply: table ID followed by a far pointer. */
    segread(&segments);
    segments.es = FP_SEG(buffer);
    r.x.di = FP_OFF(buffer);
    r.x.ax = 0x6502;
    r.x.bx = r.x.dx = 0xffff;
    r.x.cx = sizeof(info);
    intdosx(&r, &r, &segments);
    if (r.x.cflag || r.x.cx < 5 || info[0] != 2)
        return;
    /* DOS owns the pointed-to data. Its first word counts mapping bytes.
     * A 128-byte table supplies uppercase equivalents for 80h through FFh. */
    memcpy(&mapping, info + 1, sizeof(mapping));
    memcpy(&count, mapping, sizeof(count));
    if (count == 128)
        memcpy(table + 128, mapping + 2, count);
}
