/* Microsoft C and DOS side of testfile.c. */
#include <stdio.h>
#include <string.h>
#include "testplat.h"

void setReadError(FILE *file) { file->_flag |= _IOERR; }

int writeText(const char *name, const char *text)
{
    FILE *fp = fopen(name, "wb");
    int ok;
    if (!fp)
        return 0;
    ok = fputs(text, fp) != EOF;
    return fclose(fp) == 0 && ok;
}

int holdsText(const char *name, const char *text)
{
    char buffer[65];
    unsigned length = strlen(text);
    int ok;
    FILE *fp = fopen(name, "rb");
    if (!fp)
        return 0;
    ok = fread(buffer, 1, sizeof(buffer), fp) == length && !memcmp(buffer, text, length) &&
         !ferror(fp);
    return fclose(fp) == 0 && ok;
}
