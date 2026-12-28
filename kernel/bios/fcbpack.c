/* Build SYSINIT's relocation tables from the linked MSDOS.SYS and LINK map.
 * The map may exceed a DOS segment. Stream it and read the module lists and
 * their target stubs from the image using absolute byte offsets. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static long code_start = -1, code_length, code_end = -1;
enum symbol_id { MODULES, GATE, FAR_RETURN, CALLBACK, NATIVE, LOW_RETURN, SYMBOLS };
static const char *names[SYMBOLS] = {
    "DosCodeModules", "FCB_GATE", "DosCodeFarReturn",
    "DosCallbackPtr", "DosCallbackLow", "FcbReturn"
};
static long address[SYMBOLS];

/* Each stub has a unique one-byte selector, hence at most 256 pairs. */
static unsigned vectors[256 * 2 + 1], table[256];
static int nwords, nslots;

static void fail(const char *file, const char *message)
{
    fprintf(stderr, "fcbpack: %s: %s\n", file, message);
    exit(1);
}

static FILE *open_file(const char *name, const char *mode)
{
    FILE *f = fopen(name, mode);
    if (!f)
        fail(name, "cannot open file");
    return f;
}

static void close_file(FILE *f, const char *name)
{
    if (ferror(f) || fclose(f))
        fail(name, "I/O error");
}

static void read_map(const char *name)
{
    FILE *f = open_file(name, "r");
    char line[256], symbol[64], group[64];
    long value, stop, length;
    int i;

    for (i = 0; i < SYMBOLS; ++i)
        address[i] = -1;
    while (fgets(line, sizeof line, f)) {
        if (sscanf(line, " 0000:%lx %63s", &value, symbol) == 2) {
            for (i = 0; i < SYMBOLS; ++i)
                if (!stricmp(symbol, names[i]))
                    address[i] = value;
        } else if (sscanf(line, " %lxH %lxH %lxH %63s %63s",
                          &value, &stop, &length, symbol, group) == 5 &&
                   !strcmp(symbol, group)) {
            if (!strcmp(symbol, "DOSCODE")) {
                code_start = value;
                code_length = length;
            } else if (!strcmp(symbol, "DOSEND"))
                code_end = value;
        }
    }
    close_file(f, name);
    if (code_start < 0 || code_end < 0)
        fail(name, "missing DOSCODE or DOSEND segment");
    if (code_start + code_length != code_end)
        fail(name, "DOSEND must immediately follow DOSCODE");
    for (i = 0; i < SYMBOLS; ++i)
        if (address[i] < 0 || address[i] > 0xffffL) {
            fprintf(stderr, "fcbpack: %s: missing or invalid %s\n", name, names[i]);
            exit(1);
        }
    if (address[FAR_RETURN] < code_start || address[FAR_RETURN] >= code_end)
        fail(name, "DosCodeFarReturn outside DOSCODE");
}

static unsigned word(FILE *f, long offset)
{
    int lo, hi;
    if (fseek(f, offset, SEEK_SET) || (lo = getc(f)) == EOF ||
        (hi = getc(f)) == EOF) {
        fprintf(stderr, "fcbpack: cannot read MSDOS.SYS at %lXh\n", offset);
        exit(1);
    }
    return lo | ((unsigned)hi << 8);
}

static void read_image(const char *name)
{
    FILE *f = open_file(name, "rb");
    long module, pos;
    unsigned vector, body, stub, offset;
    int selector;

    if (fseek(f, 0L, SEEK_END) || ftell(f) <= code_end)
        fail(name, "missing DOSEND data");
    /* A zero pointer terminates both the module list and each module's
     * sequence of (near vector, linked DOSCODE body) word pairs. */
    for (module = address[MODULES]; (pos = word(f, module)) != 0; module += 2) {
        for (; (vector = word(f, pos)) != 0; pos += 4) {
            body = word(f, pos + 2);
            stub = word(f, (long)vector);
            if (word(f, (long)stub) != 0xb450 ||
                (long)body < code_start || (long)body >= code_end)
                fail(name, "invalid linked DOSCODE entry");
            selector = getc(f);  /* PUSH AX, MOV AH, selector */
            if (selector == EOF)
                fail(name, "truncated gateway stub");
            if (table[selector])
                fail(name, "duplicate gateway selector");
            offset = (unsigned)(body - code_start);
            if (offset > 0xfeff)
                fail(name, "far gateway offset overflow");
            table[selector] = 0x100 + offset;
            if (nslots <= selector)
                nslots = selector + 1;
            vectors[nwords++] = vector;
            vectors[nwords++] = offset;
        }
    }
    close_file(f, name);
    if (!nslots)
        fail(name, "no gateway selectors");
    vectors[nwords++] = 0xffff;
}

static void words(FILE *f, const unsigned *data, int count)
{
    int i;
    for (i = 0; i < count; ++i) {
        if (i % 12 == 0)
            fputs("        DW ", f);
        fprintf(f, "%u%c", data[i], i % 12 == 11 || i + 1 == count ? '\n' : ',');
    }
}

int main(int argc, char **argv)
{
    FILE *f;
    if (argc != 3)
        fail("usage", "fcbpack msdos.sys msdos.map");
    read_map(argv[2]);
    read_image(argv[1]);

    /* Binary mode preserves the source files' LF line endings. */
    f = open_file("fcbpack.asm", "wb");
    fputs("SYSINITSEG SEGMENT PUBLIC 'SYSTEM_INIT'\n"
          "        PUBLIC FcbVectors\nFcbVectors LABEL WORD\n", f);
    words(f, vectors, nwords);
    fputs("SYSINITSEG ENDS\nEND\n", f);
    close_file(f, "fcbpack.asm");

    f = open_file("fcbsizes.inc", "wb");
    fprintf(f, "FcbLength EQU %ld\nFcbLinked EQU %ld\n", code_length, code_start);
    fprintf(f, "FcbGatePtr EQU %ld\n", address[GATE]);
    fprintf(f, "FarReturnIP EQU %ld\n", 0x100 + address[FAR_RETURN] - code_start);
    fprintf(f, "CallbackPtr EQU %ld\n", address[CALLBACK]);
    fprintf(f, "NativeCallback EQU %ld\n", address[NATIVE]);
    fprintf(f, "LowReturn EQU %ld\n", address[LOW_RETURN]);
    close_file(f, "fcbsizes.inc");

    f = open_file("fcbtable.inc", "wb");
    words(f, table, nslots);
    close_file(f, "fcbtable.inc");
    return 0;
}
