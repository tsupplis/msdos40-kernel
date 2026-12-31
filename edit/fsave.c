/* DOS sibling-file creation and recoverable replacement.
 * The document layer owns the edited temporary until fs_commit installs it. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <fcntl.h>
#include <errno.h>
#include <io.h>
#include <sys/types.h>
#include <sys/stat.h>
#include <dos.h>

#include "fsave.h"

/* DOS canonicalizes the leaf to 8.3 even when it does not yet exist.
 * Compare that spelling before exclusively creating a sibling scratch file. */
static int canonicalName(const char *input, char *output)
{
    union REGS r;
    struct SREGS seg;
    segread(&seg);
    seg.ds = FP_SEG(input);
    seg.es = FP_SEG(output);
    r.x.si = FP_OFF(input);
    r.x.di = FP_OFF(output);
    r.x.ax = 0x6000;
    intdosx(&r, &r, &seg);
    return !r.x.cflag;
}

int fs_valid(const char *name)
{
    return *name && !strpbrk(name, "/*?\"") && strlen(name) < FS_NAME;
}

/* Read to end of file. A device name opens but is not a document. */
FILE *fs_open(const char *name, long *length)
{
    FILE *fp = fopen(name, "rb");
    *length = -1;
    if (fp && isatty(fileno(fp))) {
        fclose(fp);
        errno = EACCES;
        fp = NULL;
    }
    return fp;
}

int fs_exact(void) { return 1; }

/* DOS records the exact length on close. Check it before publication. */
int fs_finish(const char *temporary, long size)
{
    long stored;
    int fd = open((char *)temporary, O_RDONLY | O_BINARY);
    if (fd < 0)
        return 0;
    stored = filelength(fd);
    return close(fd) == 0 && stored == size;
}

int fs_discard(const char *temporary) { return unlink(temporary); }

/* Distinguish a missing leaf from an invalid drive, path or access error. */
static int inspect(const char *name, int *exists)
{
    /* MSC declares the pathname writable, but DOS only reads it. */
    unsigned attr, error = _dos_getfileattr((char *)name, &attr);
    *exists = error == 0;
    if (error == 3)  /* Path not found; the user can choose another directory. */
        return SAVE_NO_PATH;
    if (error)
        return error == 2 ? SAVE_OK : SAVE_ERROR;
    return attr & (_A_RDONLY | _A_HIDDEN | _A_SYSTEM | _A_SUBDIR) ? SAVE_PROTECTED
                                                                  : SAVE_OK;
}

int fs_create(FILE **file, char *name, size_t namesize, const char *destination, int replace)
{
    const char *p;
    char *leaf;
    char canonical[FS_NAME];
    size_t prefix;
    unsigned i;
    int fd, exists, status;

    status = inspect(destination, &exists);
    if (status != SAVE_OK)
        return status;
    if (exists && !replace)
        return SAVE_EXISTS;
    prefix = 0;
    for (p = destination; *p; ++p)
        if (*p == ':' || *p == '/' || *p == '\\')
            prefix = (size_t)(p - destination) + 1;
    name[0] = 0;
    if (prefix + 13 > namesize || !canonicalName(destination, canonical))
        return SAVE_ERROR;
    leaf = strrchr(canonical, '\\');
    leaf = leaf ? leaf + 1 : canonical;
    for (i = 0; i < 4096; ++i) {
        memcpy(name, destination, prefix);
        sprintf(name + prefix, "FS%04X.TMP", i);
        if (!stricmp(name + prefix, leaf))
            continue;
        fd = open(name, O_WRONLY | O_CREAT | O_EXCL | O_BINARY, S_IREAD | S_IWRITE);
        if (fd < 0) {
            if (errno == EEXIST)
                continue;
            name[0] = 0;
            return SAVE_ERROR;
        }
        *file = fdopen(fd, "wb");
        if (*file)
            return SAVE_OK;
        close(fd);
        unlink(name);
        name[0] = 0;
        return SAVE_ERROR;
    }
    name[0] = 0;
    return SAVE_ERROR;
}

/* The original is moved aside only for the two renames. DOS rename refuses an
 * occupied destination. A failed rollback leaves both recovery files in the
 * original directory. */
int fs_commit(const char *temporary, const char *destination, char *backup)
{
    char aside[FS_NAME];
    FILE *reserved;
    int exists, status = inspect(destination, &exists);
    *backup = 0;
    if (status != SAVE_OK)
        return status;
    if (!exists)
        return rename(temporary, destination) ? SAVE_ERROR : SAVE_OK;

    status = fs_create(&reserved, aside, sizeof(aside), destination, 1);
    if (status != SAVE_OK)
        return status;
    status = fclose(reserved);
    if (unlink(aside) || status || rename(destination, aside))
        return SAVE_ERROR;
    if (rename(temporary, destination)) {
        if (rename(aside, destination))
            strcpy(backup, aside);
        return SAVE_ERROR;
    }
    if (unlink(aside))
        strcpy(backup, aside);
    return SAVE_OK;
}
