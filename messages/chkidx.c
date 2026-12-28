/* Verify BUILDIDX's revision, ordered section headers and byte offsets.
 * Both inputs are binary. DOS text mode would discard CR and stop at ^Z. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define WIDTH 18  /* eight-byte name, space, four hex digits, space, count */

/* Consume the entire line but keep only enough bytes to distinguish a
 * header, an optional CR and an overlong line. Return -1 at end of file. */
static int read_line(FILE *file, char *line)
{
    int c, n = 0;
    while ((c = getc(file)) != EOF && c != '\n')
        if (n < WIDTH + 2)
            line[n++] = (char)c;
    if (c == EOF && n == 0)
        return -1;
    if (n && line[n - 1] == '\r')
        --n;
    line[n] = 0;
    return n;
}

static int is_header(const char *line)
{
    return line[0] >= 'A' && line[0] <= 'Z' && line[8] == ' ' &&
           strspn(line, "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 ") >= 8 &&
           strspn(line + 9, "0123456789abcdefABCDEF") == 4 && line[13] == ' ' &&
           strspn(line + 14, "0123456789") == 4;
}

static int verify(FILE *catalog, FILE *index, const char *name)
{
    char line[WIDTH + 3], entry[WIDTH + 3];
    int n, headers = 0;
    long offset;

    n = read_line(catalog, line);
    if (n != 4 || read_line(index, entry) != n || memcmp(line, entry, n))
        return 0;
    for (;;) {
        offset = ftell(catalog);
        n = read_line(catalog, line);
        if (n < 0)
            break;
        if (n != WIDTH || !is_header(line))
            continue;
        if (strtol(line + 9, NULL, 16) != offset) {
            fprintf(stderr, "%s has incorrect offset for %s at %lX\n",
                    name, line, offset);
            return 0;
        }
        if (read_line(index, entry) != WIDTH || memcmp(line, entry, WIDTH))
            return 0;
        ++headers;
    }
    return headers && getc(index) == EOF && !ferror(index) && !ferror(catalog);
}

int main(int argc, char **argv)
{
    FILE *catalog, *index;
    int ok;
    if (argc != 3) {
        fputs("Usage: CHKIDX catalog.msg catalog.idx\n", stderr);
        return 1;
    }
    catalog = fopen(argv[1], "rb");
    index = fopen(argv[2], "rb");
    ok = catalog && index && verify(catalog, index, argv[1]);
    if (catalog)
        fclose(catalog);
    if (index)
        fclose(index);
    if (!ok)
        fprintf(stderr, "Cannot verify message headers in %s and %s\n", argv[1], argv[2]);
    return !ok;
}
