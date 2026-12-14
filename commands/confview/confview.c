/* CONFVIEW - plain text configuration report for DOS PCs. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <dos.h>
#include <conio.h>

typedef unsigned char byte;
typedef byte far *Address;

extern unsigned cpuClass(void);
extern long xmsFree(void);

static Address address(unsigned segment, unsigned offset)
{
    Address p;
    FP_SEG(p) = segment;
    FP_OFF(p) = offset;
    return p;
}

static Address vector(unsigned number)
{
    union REGS r;
    struct SREGS s;
    segread(&s);
    r.x.ax = 0x3500 + number;
    int86x(0x21, &r, &r, &s);
    return address(s.es, r.x.bx);
}

static unsigned wordAt(unsigned segment, unsigned offset)
{
    return *(unsigned far *)address(segment, offset);
}

/* Leave unavailable cells empty, including the label. */
static void row(char *label, char *value, char *other, char *second)
{
    if (*value) {
        printf("%18s: %s", label, value);
        if (*second)
            printf("%*s", 24 - (int)strlen(value), "");
    } else if (*second)
        printf("%44s", "");
    if (*second)
        printf("%14s: %s", other, second);
    if (*value || *second)
        putchar('\n');
}

static int matches(Address p, char *s)
{
    while (*s) {
        byte c = *p++;
        if (c >= 'a' && c <= 'z')
            c -= 'a' - 'A';
        if (c != *s++)
            return 0;
    }
    return 1;
}

static char *biosName(void)
{
    static char *names[] = {"Phoenix", "American Megatrends", "Award",
                            "SeaBIOS", "Compaq", "IBM"};
    static char *signatures[] = {"PHOENIX", "AMERICAN MEGATRENDS", "AWARD",
                                 "SEABIOS", "COMPAQ", "IBM CORP"};
    unsigned i, offset, last;
    Address rom = address(0xf000, 0);
    for (i = 0; i < sizeof(names)/sizeof(names[0]); ++i) {
        last = 65535U - strlen(signatures[i]);
        for (offset = 0; offset <= last; ++offset)
            if ((rom[offset] & 0xdf) == signatures[i][0] &&
                matches(rom + offset, signatures[i]))
                return names[i];
    }
    return "";
}

static void machine(unsigned equipment)
{
    static char *processors[] = {"8086/8088", "80186/80188", "80286",
                                 "80386", "80486 or later"};
    unsigned cpu = cpuClass(), i;
    char date[9], model[32];
    byte type = *address(0xf000, 0xfffe);
    for (i = 0; i < 8; ++i) {
        char c = *address(0xf000, 0xfff5 + i);
        if ((i == 2 || i == 5) ? c != '/' : (c < '0' || c > '9'))
            break;
        date[i] = c;
    }
    date[i == 8 ? 8 : 0] = 0;
    row("ROM BIOS", biosName(), "BIOS Date", date);
    sprintf(model, "%s%s", processors[cpu], type == 0xfc ? " AT Machine" :
            type == 0xfe || type == 0xfb ? " XT Machine" :
            type == 0xff ? " PC" : "");
    row("Processor Type", model, "", "");
    row("Math Coprocessor", equipment & 2 ? "Present" : "None", "", "");
}

/* Count conventional memory recoverable on exit, including our PSP,
   environment and program blocks. Stop at the conventional memory limit. */
static char *baseFree(unsigned segment, unsigned kb, char *result)
{
    unsigned size, owner, freeParas = 0, limit = kb * 64;
    byte tag;
    while (segment < limit) {
        tag = *address(segment, 0);
        size = wordAt(segment, 3);
        if ((tag != 'M' && tag != 'Z') || size >= limit - segment)
            return "";
        owner = wordAt(segment, 1);
        if (!owner || owner == _psp)
            freeParas += size;
        segment += size + 1;
        if (tag == 'Z')
            break;
    }
    sprintf(result, "%uK", freeParas / 64);
    return result;
}

static void memory(void)
{
    union REGS r;
    struct SREGS s;
    char total[32], avail[16];
    unsigned base = wordAt(0x40, 0x13);
    unsigned first, extended = 0;
    long freeKB = xmsFree();
    segread(&s);
    r.h.ah = 0x52;
    int86x(0x21, &r, &r, &s);
    first = wordAt(s.es, r.x.bx - 2);
    /* SYSI_EXT_MEM in DOS 4's SysInitVars, before managers claim RAM. */
    if (_osmajor == 4)
        extended = wordAt(s.es, r.x.bx + 0x45);
    sprintf(total, "%uK", base);
    row("Base Memory", total, "Available", baseFree(first, base, avail));
    total[0] = avail[0] = 0;
    if (freeKB < 0) {
        r.x.ax = 0x8800;
        int86(0x15, &r, &r);
        if (!r.x.cflag && r.x.ax && r.x.ax != 0x8800)
            freeKB = r.x.ax;
    }
    if (extended && (long)extended >= freeKB)
        sprintf(total, "%uK", extended);
    if (freeKB >= 0)
        sprintf(avail, "%ldK", freeKB);
    if (*avail && !*total) {
        sprintf(total, "%s available", avail);
        row("Extended Memory", total, "", "");
    } else
        row("Extended Memory", total, "Available", avail);
}

/* INT 67h is only an EMS interface when its device header identifies it. */
static void expanded(char *version, char *total, char *avail)
{
    Address handler = vector(0x67);
    union REGS r;
    unsigned pages, frame;
    if (!handler || !matches(address(FP_SEG(handler), 10), "EMMXXXX0"))
        return;
    r.h.ah = 0x46;
    int86(0x67, &r, &r);
    if (!r.h.ah)
        sprintf(version, "%u.%u", r.h.al >> 4, r.h.al & 15);
    r.h.ah = 0x42;
    int86(0x67, &r, &r);
    if (r.h.ah)
        return;
    pages = r.x.dx;
    sprintf(avail, "%luK", 16UL * r.x.bx);
    r.h.ah = 0x41;
    int86(0x67, &r, &r);
    frame = r.x.bx;
    sprintf(total, "%luK", 16UL * pages);
    if (!r.h.ah && frame)
        sprintf(total + strlen(total), " at segment %04Xh", frame);
}

/* The EGA compatibility call saturates at 256K on VGA. VBE reports
   installed memory in 64K blocks at offset 12h of its information block. */
static void vgaMemory(char *ram)
{
    static byte info[512];
    struct SREGS s;
    union REGS r;
    unsigned blocks;
    segread(&s);
    s.es = s.ds;
    r.x.di = (unsigned)info;
    r.x.ax = 0x4f00;
    int86x(0x10, &r, &r, &s);
    if (r.x.ax != 0x004f || memcmp(info, "VESA", 4))
        return;
    blocks = info[0x12] + ((unsigned)info[0x13] << 8);
    if (blocks)
        sprintf(ram, "%luK", 64UL * blocks);
}

static void video(void)
{
    union REGS r;
    char switches[5], ram[12], *adapter, *segment;
    unsigned i, mode;
    int vga;
    r.h.ah = 0x0f;
    int86(0x10, &r, &r);
    mode = r.h.al & 0x7f;
    r.x.ax = 0x1a00;
    int86(0x10, &r, &r);
    vga = r.h.al == 0x1a && (r.h.bl == 7 || r.h.bl == 8);
    adapter = vga ? "VGA" : "";
    r.x.ax = 0x1200;
    r.x.bx = 0xff10;
    r.x.cx = 0xffff;
    int86(0x10, &r, &r);
    switches[0] = ram[0] = 0;
    if (r.h.bl <= 3) {
        if (!vga) {
            adapter = "EGA";
            sprintf(ram, "%uK", (r.h.bl + 1) * 64);
        }
        if (r.h.cl < 16) {
            for (i = 0; i < 4; ++i)
                switches[i] = (char)((r.h.cl & (8 >> i)) ? '1' : '0');
            switches[4] = 0;
        }
    }
    if (vga)
        vgaMemory(ram);
    if (!*adapter)
        adapter = mode == 7 ? "MDA compatible" : mode <= 6 ? "CGA compatible" : "";
    segment = *ram || vga ? "A000h" :
              mode == 7 ? "B000h" : mode <= 6 ? "B800h" : "";
    row("Video Adapter", adapter, "EGA Switches", switches);
    row("Video Address", segment, "Video RAM Size", ram);
}

/* MS-DOS 4 disk driver BDS prefix (asminc/msbds.inc). A BIOS disk
   may have several letters or none, even when other disks are mounted. */
struct bds {
    struct bds far *next;
    byte drive, letter;
};

static void letters(int drive)
{
    struct bds far *p;
    struct SREGS s;
    union REGS r;
    int remaining = 26, found = 0;
    if (_osmajor != 4)
        return;
    segread(&s);
    r.x.ax = 0x0803;
    r.x.di = 0xffff;
    int86x(0x2f, &r, &r, &s);
    p = (struct bds far *)address(s.ds, r.x.di);
    while (p && FP_OFF(p) != 0xffff && remaining--) {
        if ((int)p->drive == drive && (int)p->letter < 26) {
            printf("%s%c:", found ? "," : " (", 'A' + p->letter);
            found = 1;
        }
        p = p->next;
    }
    if (found)
        putchar(')');
}

static void disks(unsigned equipment)
{
    static char *types[] = {"", "360K(5.25\")", "1.2M(5.25\")",
                            "720K(3.5\")", "1.44M(3.5\")", "2.88M(3.5\")"};
    union REGS r;
    unsigned i, count, cylinders;
    unsigned long sectors;
    /* XT option ROMs may serve disks without updating 0040:0075. */
    count = 1;
    for (i = 0; i < count && i < 128; i++) {
        r.x.ax = 0x0800;
        r.x.dx = 0x80 + i;
        r.x.cx = 0;
        int86(0x13, &r, &r);
        if (r.x.cflag || !(r.h.cl & 63))
            continue;
        if (!i)
            count = r.h.dl;
        cylinders = 1 + r.h.ch + ((r.h.cl & 0xc0) << 2);
        sectors = (long)cylinders * (r.h.dh + 1) * (r.h.cl & 63);
        printf("%18s: Drive %u", "Hard Drive(s)", i);
        letters(0x80 + i);
        printf(" = %luM\n", (sectors + 1024) / 2048);
    }
    count = equipment & 1 ? 1 + ((equipment >> 6) & 3) : 0;
    printf("%18s: %s", "Floppy Drive(s)", count ? "" : "None");
    for (i = 0; i < count; ++i) {
        printf("%s%c:", i ? ", " : "", 'A' + i);
        r.x.ax = 0x0800;
        r.x.dx = i;
        r.x.bx = 0;
        int86(0x13, &r, &r);
        if (!r.x.cflag && r.h.bl <= 5)
            printf("%s", types[r.h.bl]);
    }
    putchar('\n');
}

static void ports(char *label, char *name, unsigned offset, unsigned count)
{
    unsigned i, port;
    int found = 0;
    printf("%18s: ", label);
    for (i = 0; i < count; ++i) {
        port = wordAt(0x40, offset + 2*i);
        if (port) {
            printf("%s%s%u=%Xh", found ? ", " : "", name, i+1, port);
            found = 1;
        }
    }
    puts(found ? "" : "None");
}

/* INT 33h/24h identifies an installed mouse driver without resetting
   its state. Button counts returned by reset calls are unavailable here. */
static char *mouseDriver(void)
{
    union REGS r;
    Address mouse = vector(0x33);
    if (!mouse || *mouse == 0xcf)
        return "";
    r.x.ax = 0x24;
    r.x.bx = r.x.cx = 0;
    int86(0x33, &r, &r);
    return r.h.bh && r.h.ch >= 1 && r.h.ch <= 5 ? "Driver installed" : "";
}

/* Wait for two BIOS tick changes so at least one full tick elapses.
   A game port exposes axes, not a count of physical controllers. */
static char *joysticks(unsigned equipment)
{
    volatile unsigned far *ticks = (volatile unsigned far *)address(0x40, 0x6c);
    unsigned start, axes;
    unsigned long guard = 1000000UL;
    if (!(equipment & 0x1000))
        return "";
    outp(0x201, 0);
    axes = inp(0x201) & 15;
    start = *ticks;
    while ((unsigned)(*ticks - start) < 2) {
        if (!--guard)           /* stalled clock: no measurement */
            return "";
    }
    axes &= ~inp(0x201);
    return (axes & 3) == 3 || (axes & 12) == 12 ? "Present" : "";
}

static void devices(unsigned equipment)
{
    union REGS r;
    r.x.ax = 0x0200;
    r.x.cx = 0xffff;
    int86(0x1a, &r, &r);
    if (!r.x.cflag && r.h.ch <= 0x23 && r.h.cl <= 0x59)
        row("Clock/Calendar", "CMOS Clock", "", "");
    ports("Parallel Port(s)", "LPT", 8, 3);
    ports("Serial Port(s)", "COM", 0, 4);
    row("Mouse", mouseDriver(), "Joystick(s)", joysticks(equipment));
}

int main(void)
{
    unsigned equipment = wordAt(0x40, 0x10);
    char dos[12], version[12], total[40], avail[16];
    version[0] = total[0] = avail[0] = 0;
    sprintf(dos, "%u.%02u", _osmajor, _osminor);
    expanded(version, total, avail);
    row("DOS Version", dos, "EMS Version", version);
    machine(equipment);
    memory();
    row("Expanded Memory", total, "Available", avail);
    video();
    disks(equipment);
    devices(equipment);
    return 0;
}
