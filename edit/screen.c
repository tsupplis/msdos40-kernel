/* IBM PC text modes. BIOS writes honour the active display page and avoid
 * CGA snow. Remember each row to skip unchanged text and attributes. */
#include <bios.h>
#include <dos.h>
#include <string.h>
#include "screen.h"

static int page, rows, cols;
static unsigned cursor_shape; /* scan lines at Open: start in the high byte */
static int cursor_hidden;
#define NO_CURSOR 0x2000
/* Both normal and reverse video have nonzero attributes, so a cleared row
 * matches nothing and needs paint. */
typedef struct {
    char text[80];
    int length, attr, first, last;
} painted_row;
static painted_row painted[50];
static union REGS r;

static void video(void)
{
    int86(0x10, &r, &r);
}

/* INT 10h/02h positions the hardware cursor on the page selected at Open. */
static void moveCursor(int row, int col)
{
    r.h.ah = 2;
    r.h.bh = (unsigned char)page;
    r.h.dh = (unsigned char)row;
    r.h.dl = (unsigned char)col;
    video();
}

/* INT 10h/01h takes the start and end scan lines in CH and CL. */
static void setShape(unsigned shape)
{
    r.h.ah = 1;
    r.x.cx = shape;
    video();
    cursor_hidden = shape == NO_CURSOR;
}

/* BIOS text output needs the hardware cursor at every cell it writes. Hide
 * the cursor while a frame is painted, or it visibly runs across the screen.
 * Only screenCursor, which ends the frame, shows it again. */
void screenCursor(int row, int col)
{
    moveCursor(row, col);
    if (cursor_hidden)
        setShape(cursor_shape);
}

/* Discard our record of what is visible. The next frame repaints every cell. */
void screenInvalidate(void)
{
    memset(painted, 0, sizeof(painted));
}

/* Adopt the current text page. Keep the final two rows for status and prompts. */
int screenOpen(int *height, int *width)
{
    int mode;
    /* INT 10h/0Fh returns mode in AL, columns in AH and page in BH.
     * Mask the preserve-screen bit. Modes 0..3 and 7 are text modes. */
    r.h.ah = 0x0f;
    video();
    mode = r.h.al & 127;
    if (mode > 3 && mode != 7)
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
    /* INT 10h/03h returns the cursor shape in CX. The monochrome adapter's
     * BIOS reports the colour shape 0607h, which would sit mid-character. */
    r.h.ah = 3;
    r.h.bh = (unsigned char)page;
    video();
    cursor_shape = r.x.cx;
    if (mode == 7 && cursor_shape == 0x0607)
        cursor_shape = 0x0b0c;
    *height = rows - 2;
    *width = cols;
    screenInvalidate();
    return 1;
}

/* Low byte is the character, high byte its video attribute. */
static unsigned cell(const painted_row *line, int x)
{
    unsigned char ch = x < line->length ? line->text[x] : ' ';
    return ((unsigned)(x >= line->first && x < line->last ? 0x70 : line->attr) << 8) | ch;
}

/* Paint a full-width row. Most rows are unchanged after a keystroke, so
 * reject them with one comparison. Then compare cells, including trailing
 * blanks, so shorter text erases old characters. */
void screenLine(int row, const char *text, int length, int attr, int first, int last)
{
    painted_row *old = &painted[row], line;
    int x = 0, start;
    unsigned value;
    if (length > cols)
        length = cols;
    if (old->length == length && old->attr == attr && old->first == first &&
        old->last == last && !memcmp(old->text, text, length))
        return;
    memcpy(line.text, text, length);
    line.length = length;
    line.attr = attr;
    line.first = first;
    line.last = last;
    while (x < cols) {
        value = cell(&line, x);
        if (value == cell(old, x)) {
            ++x;
            continue;
        }
        start = x++;
        while (x < cols && cell(&line, x) == value)
            ++x;
        /* INT 10h/09h repeats one character and attribute at the cursor,
         * which stays at the start of the run. */
        if (!cursor_hidden)
            setShape(NO_CURSOR);
        moveCursor(row, start);
        r.h.ah = 9;
        r.h.al = (unsigned char)value;
        r.h.bh = (unsigned char)page;
        r.h.bl = (unsigned char)(value >> 8);
        r.x.cx = x - start;
        video();
    }
    *old = line;
}

/* INT 10h/06h scrolls a window up and 07h down. One call moves the text far
 * faster than writing every cell. Keep the record of painted rows in step. */
void screenScroll(int first, int last, int count)
{
    painted_row *from = &painted[first];
    int size = count < 0 ? -count : count, kept = last - first + 1 - size;
    r.x.ax = (count < 0 ? 0x0700 : 0x0600) + size;
    r.h.bh = 7;
    r.x.cx = first << 8;
    r.x.dx = (last << 8) + cols - 1;
    video();
    if (count > 0) {
        memmove(from, from + size, kept * sizeof(*from));
        from += kept;
    } else
        memmove(from + size, from, kept * sizeof(*from));
    memset(from, 0, size * sizeof(*from));
    while (size--)
        from++->attr = 7;
}

/* Leave the shell a blank active page with the cursor at the top left. */
void screenClose(void)
{
    int y;
    for (y = 0; y < rows; ++y)
        screenLine(y, "", 0, 7, 0, 0);
    screenCursor(0, 0);
}

int screenKeyWaiting(void) { return _bios_keybrd(_KEYBRD_READY) != 0; }

/* BIOS returns ASCII in the low byte and the scan code in the high byte.
 * Either Shift key extends movement into a selection. */
int editorReadKey(void)
{
    unsigned key = _bios_keybrd(_KEYBRD_READ);
    unsigned flags = _bios_keybrd(_KEYBRD_SHIFTSTATUS);
    int shifted = flags & 3;
    int ascii = key & 255, navigation;

    /* Ctrl-Backspace has a character byte of 7Fh. Ignore that keystroke
     * before it becomes document text. Keypad Delete uses scan 53h. */
    if (key == 0x0e7f)
        return 0;
    if (ascii == CTRL_KEY('Z'))
        return UNDO_KEY;
    /* An XT can return a digit for Shift + keypad movement. With Num Lock
     * off, use its scan code to extend the selection. With Num Lock on,
     * a keypad digit is text. Scan codes 47h..51h locate the keypad. */
    if (ascii >= '0' && ascii <= '9' && (key >> 8) >= 0x47 && (key >> 8) <= 0x51)
        shifted = !(flags & 0x20);
    if (ascii && !(shifted && ascii >= '0' && ascii <= '9'))
        return ascii;
    switch (key >> 8) {
    case 59:
        return HELP_KEY; /* F1 */
    case 82:
        return INSERT_KEY;
    case 115: /* Ctrl-Left */
        navigation = WORD_LEFT;
        break;
    case 116: /* Ctrl-Right */
        navigation = WORD_RIGHT;
        break;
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
