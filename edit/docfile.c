/* Document loading and transactional saving for EDIT. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <errno.h>
#include <io.h>
#include "fsave.h"
#include "editor.h"

/* Private disk state. Stage the input format and fingerprint alongside the
 * new row table so a failed load cannot change how the old file is saved. */
typedef struct {
    file_stamp saved; /* original bytes before LF conversion, or size -1 if absent */
    int eofmark;      /* preserve a final DOS Ctrl-Z */
    int needs_crlf;   /* even a clean buffer may need newline conversion */
} file_info;

static file_info current;
static char conflict[FS_NAME]; /* empty unless an overwrite awaits confirmation */

int overwritePending(void) { return conflict[0] != 0; }

void cancelOverwrite(void) { conflict[0] = 0; }

int validName(const char *name)
{
    return *name && !strpbrk(name, "/*?\"") && strlen(name) < FS_NAME;
}

static const char *ending(int eol) { return eol == 2 ? "\r\n" : "\n"; }

static void countRow(file_stamp *stamp, const char *chars, int size, int eol)
{
    fs_count(stamp, chars, size);
    fs_count(stamp, ending(eol), eol);
}

/* The diagnostic build substitutes a reader that injects a stream error. */
#ifndef READ_BYTE
#define READ_BYTE(stream) getc(stream)
#endif

/* Read bytes in binary mode. Only a final Ctrl-Z is a DOS EOF marker.
 * Refuse embedded NUL/Ctrl-Z instead of offering a truncated file to save. */
static int readDocument(row_table *doc, file_info *info, const char *filename, int allow_new)
{
    FILE *fp;
    char *line = NULL, *p;
    unsigned cap = 0;
    int len = 0, c, ok = 1, eol;
    info->saved.size = -1;
    if (!*filename)
        return editorInsertRow(doc, 0, "", 0, 0);
    fp = fopen(filename, "rb");
    if (!fp)
        return allow_new && errno == ENOENT && editorInsertRow(doc, 0, "", 0, 0);
    if (isatty(fileno(fp))) {
        fclose(fp);
        return 0;
    }
    while ((c = READ_BYTE(fp)) != EOF) {
        if (c == 26) {
            info->eofmark = 1;
            ok = READ_BYTE(fp) == EOF;
            break;
        }
        if (!c) {
            ok = 0;
            break;
        }
        if (c == '\n') {
            eol = len && line[len - 1] == '\r' ? 2 : 1;
            if (eol == 2)
                len--;
            if (len > MAX_LINE ||
                !editorInsertRow(doc, doc->numrows, line ? line : "", len, eol)) {
                ok = 0;
                break;
            }
            len = 0;
        } else {
            if (len == MAX_LINE + 1) {
                ok = 0;
                break;
            }
            if ((unsigned)len == cap) {
                /* Allow one extra byte for a possible CR before LF. Cap the
                 * allocation before doubling would overflow a 16-bit count. */
                if (!cap)
                    cap = 128;
                else if (cap <= (MAX_LINE + 1U) / 2)
                    cap *= 2;
                else
                    cap = MAX_LINE + 1U;
                p = realloc(line, cap);
                if (!p) {
                    ok = 0;
                    break;
                }
                line = p;
            }
            line[len++] = (char)c;
        }
    }
    if (ferror(fp))
        ok = 0;
    if (fclose(fp))
        ok = 0;
    /* Always materialize the EOF row. Its zero-length ending distinguishes
     * a final newline followed by an empty row from an unterminated line. */
    if (ok)
        ok = len <= MAX_LINE && editorInsertRow(doc, doc->numrows, line ? line : "", len, 0);
    if (ok) {
        int i;
        /* Fingerprint disk bytes before normalizing rows for editing and saving. */
        fs_reset(&info->saved);
        for (i = 0; i < doc->numrows; ++i) {
            erow *r = doc->row + i;
            countRow(&info->saved, r->chars, r->size, r->eol);
            if (r->eol == 1) {
                r->eol = 2;
                info->needs_crlf = 1;
            }
        }
        if (info->eofmark)
            fs_count(&info->saved, "\032", 1);
    }
    free(line);
    return ok;
}

/* Build a separate row table. Until installation even a partial read
 * leaves the active document, cursor, layout and undo history intact. */
int editorOpen(const char *filename, int allow_new)
{
    row_table doc;
    file_info info;
    cancelOverwrite();
    if (*filename && !validName(filename))
        return 0;
    memset(&doc, 0, sizeof(doc));
    memset(&info, 0, sizeof(info));
    if (!readDocument(&doc, &info, filename, allow_new)) {
        freeRows(&doc);
        return 0;
    }
    installDocument(&doc, filename);
    current = info;
    return 1;
}

/* Recovery files are siblings of the document. Show their short names so
 * both remain visible even on a 40-column display. */
static const char *leaf(const char *path)
{
    const char *name = path;
    while (*path) {
        if (*path == ':' || *path == '\\' || *path == '/')
            name = path + 1;
        ++path;
    }
    return name;
}

/* Consume the open temporary stream. Count precisely the bytes sent to it,
 * including the optional DOS EOF marker. A delayed close error is a failed
 * write, so the caller may publish the temporary only on success. */
static int writeDocument(FILE *fp, file_stamp *written)
{
    int i, ok = 1;
    line_view row;
    fs_reset(written);
    for (i = 0; i < editorRows() && ok; ++i) {
        row = editorLine(i);
        ok = fwrite(row.chars, 1, row.size, fp) == (unsigned)row.size;
        if (ok && row.eol)
            ok = fwrite(ending(row.eol), 1, row.eol, fp) == row.eol;
        if (ok)
            countRow(written, row.chars, row.size, row.eol);
    }
    if (ok && current.eofmark) {
        ok = putc(26, fp) != EOF;
        fs_count(written, "\032", 1);
    }
    if (ferror(fp))
        ok = 0;
    if (fclose(fp))
        ok = 0;
    return ok;
}

/* Save As expects an absent file on the first attempt. Only an immediate
 * retry for the same name can authorize replacing the observed version. */
static int saveFile(char *name, int save_as)
{
    static const file_stamp absent = {-1L, 0UL};
    static file_stamp observed;
    char temporary[FS_NAME], notice[80];
    file_stamp written;
    const file_stamp *expected = &current.saved;
    save_result result;
    FILE *fp;
    int status;
    if (save_as)
        expected = &absent;
    if (overwritePending() && !strcmp(name, conflict))
        expected = &observed;
    cancelOverwrite();
    if (!validName(name))
        return SAVE_OTHER_NAME;
    if (!save_as && !editorState()->dirty && !current.needs_crlf && current.saved.size >= 0) {
        editorMessage("No changes.");
        return 1;
    }
    status = fs_writable(name);
    if (status == SAVE_OK) {
        fp = fs_create(temporary, sizeof(temporary), name);
        if (!fp)
            goto write_error;
        if (!writeDocument(fp, &written)) {
            unlink(temporary);
            goto write_error;
        }
        status = fs_commit(temporary, name, expected, &result);
        if (status == SAVE_OK) {
            /* The new name, disk stamp and undo baseline become current
             * together, only after the replacement has been installed. */
            current.saved = written;
            current.needs_crlf = 0;
            markSaved(name);
            if (result.backup[0])
                sprintf(notice, "Saved. Previous: %s", leaf(result.backup));
            else
                strcpy(notice, "Saved.");
            editorMessage(notice);
            return 1;
        }
        if (status == SAVE_ERROR || unlink(temporary)) {
            if (result.backup[0])
                sprintf(notice, "Old:%s Edited:%s", leaf(result.backup), leaf(temporary));
            else
                sprintf(notice, "Save failed. Edited copy: %s", leaf(temporary));
            editorMessage(notice);
            return 0;
        }
        if (status == SAVE_CHANGED) {
            strcpy(conflict, name);
            observed = result.observed;
            editorMessage("File exists or changed.");
            return 0;
        }
    }
    if (status == SAVE_NO_PATH)
        return SAVE_OTHER_NAME;
    if (status == SAVE_PROTECTED) {
        editorMessage("Save failed. Destination is protected.");
        return 0;
    }
write_error:
    editorMessage("Save failed. Check space and directory permissions.");
    return 0;
}

int editorSave(void)
{
    /* MSC's attribute query takes a writable pathname. */
    char name[FS_NAME];
    strcpy(name, editorState()->filename);
    return saveFile(name, 0);
}

int editorSaveAs(char *name) { return saveFile(name, 1); }
