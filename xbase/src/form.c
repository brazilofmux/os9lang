/* The files of REPORT FORM and LABEL FORM, as dBASE III PLUS has them */
#include "xb.h"
#include "table.h"
#include "form.h"

static int low2(char *s) { return (s[0] & 255) | (s[1] & 255) << 8; }

/* a file of n bytes, into memory that goes away with the command */
static char *whole1(char *file, int n)
{
    char *b;
    FILE *f = fopen(file, "r");
    int k;

    if (!f) error(E_NOFILE);
    if (!(b = malloc(n))) { fclose(f); error(E_MEMORY); }
    k = fread(b, 1, n, f);
    fclose(f);
    if (k < n || low2(b) % 256 != 2) { free(b); error(E_FORM); }
    return b;
}

void readfrm(char *file, struct frm *f)
{
    char *b = whole1(file, 1990), *q;
    static char none[] = "";
    int k, at;

#define TEXT(k) ((at = (k)) >= 0 && at < 55 ? f->text + (low2(b + 114 + 2 * at) & 2047) % 1440 : none)
    memcpy(f->text, b + 224, 1440); f->text[1439] = 0;
    q = b + 1964;
    f->title = TEXT(low2(q)); f->group = TEXT(low2(q + 2)); f->sub = TEXT(low2(q + 4)); f->ghead = TEXT(low2(q + 6)); f->shead = TEXT(low2(q + 8));
    f->width = low2(q + 10); f->lines = low2(q + 12); f->left = low2(q + 14); f->right = low2(q + 16); f->n = low2(q + 18);
    f->spaced = q[20] == 'Y'; f->summary = q[21] == 'Y'; f->eject = q[22] == 'Y';
    f->noeject = q[23] & 1; f->after = q[23] >> 1 & 1; f->plain = q[23] >> 2 & 1;
    for (k = 0; k < f->n && k < COLUMNS; k++) {
        q = b + 1664 + 12 * (k + 1);
        f->c[k].width = low2(q); f->c[k].total = q[5] == 'Y'; f->c[k].dec = low2(q + 6);
        f->c[k].expr = TEXT(low2(q + 8)); f->c[k].header = TEXT(low2(q + 10)); f->c[k].number = 0;
        if (f->c[k].width < 1 || f->c[k].width > 254 || f->c[k].dec > 15) f->n = 0;
    }
    free(b);
    if (f->n < 1 || f->n > COLUMNS || f->left < 0 || f->left > 200 || f->lines < 1) error(E_FORM);
}

void readlbl(char *file, struct lbl *l)
{
    char *b = whole1(file, 1034), *q;
    int k, n;

    q = b + 61;
    l->height = low2(q); l->width = low2(q + 2); l->left = low2(q + 4); l->between = low2(q + 6); l->spaces = low2(q + 8); l->across = low2(q + 10);
    for (k = 0; k < LABELLINES; k++) {
        memcpy(l->line[k], b + 73 + 60 * k, 60);
        for (n = 60; n && (l->line[k][n - 1] == ' ' || !l->line[k][n - 1]); n--) ;
        l->line[k][n] = 0;
    }
    free(b);
    if (l->height < 1 || l->height > LABELLINES || l->width < 1 || l->width > 120 || l->across < 1 || l->across > 15 || l->left < 0 || l->left > 250
        || l->between < 0 || l->between > 16 || l->spaces < 0 || l->spaces > 120) error(E_FORM);
}
