/* Exercise replacement failures using the target runtime's rename. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <io.h>
#include "fsave.h"
static int calls, failure;
/* The first rename moves the original aside. The second installs the edit.
 * Mode 3 fails both installation and the attempt to restore the original. */
int faulty_rename(const char *from, const char *to)
{
    calls++;
    if (calls == failure || (failure == 3 && calls == 2))
        return -1;
    return rename(from, to);
}

static void need(int ok, char *message)
{
    if (!ok) {
        printf("FAIL: %s\n", message);
        exit(1);
    }
}

/* Use the caller's recovery path, even if another file has the right bytes.
 * Both fixtures are three bytes. Read one more to catch trailing data. */
static void check_copy(char *name, const char *expected)
{
    char buf[4];
    FILE *f = fopen(name, "rb");
    need(f != NULL, name);
    need(fread(buf, 1, sizeof(buf), f) == 3 && !ferror(f) &&
         !memcmp(buf, expected, 3), name);
    need(fclose(f) == 0, name);
}

int main(int argc, char **argv)
{
    FILE *f;
    char temp[FS_NAME];
    int result;
    file_stamp original;
    save_result recovery;

    need(argc == 2, "mode argument");
    /* Standard CRC-32 check vector, split as it can be across DOS reads. */
    fs_reset(&original);
    fs_count(&original, "1234", 4);
    fs_count(&original, "56789", 5);
    need(original.size == 9 && ~original.crc == 0xcbf43926UL, "CRC-32 check vector");
    failure = atoi(argv[1]);
    f = fs_create(temp, sizeof(temp), "B:BASE.DAT");
    need(f != NULL && !strncmp(temp, "B:", 2), "same drive temporary");
    need(strcmp(temp, "B:FS0000.TMP"), "existing temporary preserved");
    need(fputs("NEW", f) != EOF && fclose(f) == 0, "finish temporary");
    fs_reset(&original);
    fs_count(&original, "OLD", 3);
    result = fs_commit(temp, "B:BASE.DAT", &original, &recovery);
    need(result == (failure ? SAVE_ERROR : SAVE_OK), "commit result");
    need((recovery.backup[0] != 0) == (failure == 3), "original recovery name");
    if (failure)
        check_copy(temp, "NEW");
    if (failure == 3)
        check_copy(recovery.backup, "OLD");
    else
        check_copy("B:BASE.DAT", failure ? "OLD" : "NEW");
    puts("SAVE PASS");
    return 0;
}
