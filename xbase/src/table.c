/* Tables: .dbf files as dBASE III writes them, in ten areas */
#include "xb.h"
#include "table.h"
#ifdef OS9
#include <far.h>
#endif

struct area *areas[AREAS + 1], *here = 0;
int current = 0;                        /* the area that is selected */
static byte stamps = 0;

static unsigned low(char *s) { return (s[0] & 255) | (s[1] & 255) << 8; }
static void setlow(char *s, unsigned v) { s[0] = v; s[1] = v >> 8; }

void select1(int k) { current = k; here = areas[k]; }
struct area *needed(void) { if (!here) error(E_NOTABLE); return here; }

/* ---------------------------------------------------------------- records */
/* what was changed in the record goes to the file (that is, to the cache) */
void keep(struct area *a)
{
    if (!a->dirty) return;
    a->dirty = 0;
    diskwrite(a->file, a->place, a->buf, a->length);
}

void load(struct area *a)
{
    if (a->loaded) return;
    if (a->eof) memset(a->buf, ' ', a->length);
    else if (a->moved == moved && a->block) farget(a->block, a->off, a->buf, a->length);
    else {
        a->block = 0;
        if (diskpeek(a->file, a->place, a->buf, a->length, &a->block, &a->off)) a->moved = moved;
        else diskread(a->file, a->place, a->buf, a->length);
    }
    a->loaded = 1;
}

static void at(struct area *a, i32 n)
{
    if (a->dirty) keep(a);
    a->loaded = 0; a->found = 0;
    if (n == a->rec + 1) a->place += a->length; else a->place = a->head + (n - 1) * a->length;
    a->block = 0;
    a->rec = n;
}

void go(struct area *a, i32 n)
{
    a->bof = 0; a->eof = n < 1 || n > a->count;
    at(a, a->eof ? a->count + 1 : n);
}

/* SET DELETED ON: those are left out */
static int hidden(struct area *a)
{
    if (!set.deleted) return 0;
    load(a);
    return *a->buf == '*';
}

/* one on */
void nextrecord(struct area *a)
{
    int k;

    a->bof = a->found = 0;
    if (a->eof) return;
    do {
        if (a->dirty) keep(a);
        a->loaded = 0;
        if (a->rec == a->count) a->eof = 1;
        a->rec++; a->place += a->length;
        a->off += a->length;
        k = a->off & 2047;
        if (k < a->length || k + a->length > 2048) a->block = 0;        /* not in the same piece any more */
    } while (!a->eof && set.deleted && hidden(a));
}

/* n on, or back if it is less than 0 */
void skiprecords(struct area *a, i32 n)
{
    a->found = 0;
    if (!n) return;
    a->bof = 0;
    for (; n > 0 && !a->eof; n--) nextrecord(a);
    for (; n < 0; n++) {
        do {
            if (a->rec <= 1) { gotop(a); a->bof = 1; return; }  /* there is none before it: it stays on the first */
            a->eof = 0; at(a, a->rec - 1);
        } while (hidden(a));
    }
}

void gotop(struct area *a)
{
    go(a, 1L);
    if (a->eof) a->bof = 1;
    else if (hidden(a)) { skiprecords(a, 1L); a->bof = a->eof; }
}

void gobottom(struct area *a)
{
    go(a, a->count);
    if (a->eof) a->bof = 1;
    else if (hidden(a)) { skiprecords(a, -1L); a->bof = a->eof; }
}

void appendblank(struct area *a)
{
    if (readonly(a->file)) error(E_READONLY);
    at(a, a->count + 1);
    memset(a->buf, ' ', a->length);
    a->count++; a->eof = a->bof = 0;
    a->loaded = a->dirty = a->changed = 1;
    keep(a);
}

/* ---------------------------------------------------------------- fields */
/* the field with that name, or -1. A symbol remembers it for the table that asked last */
int fieldno(struct area *a, struct sym *s)
{
    int k;

    if (s->stamp == a->stamp) return s->field == 255 ? -1 : s->field;
    for (k = 0; k < a->fields && a->f[k].name != s; k++) ;
    s->stamp = a->stamp;
    s->field = k < a->fields ? k : 255;
    return k < a->fields ? k : -1;
}

void getfield(struct area *a, int k, struct value *v)
{
    struct field *f = a->f + k;
    char *s;
    int n;

    if (!a->loaded) load(a);
    s = a->buf + f->at;
    v->dec = 0; v->len = f->len;
    switch (v->t = f->type) {
    case 'C': v->u.s = s; break;
    case 'N':
        readnumber(s, f->len, v);
        if (v->dec != f->dec) rescale(v, f->dec);
        v->len = f->len;
        break;
    case 'D':
        v->len = 0; v->u.l = 0;
        if (*s != ' ') {
            for (n = 0; n < 8; n++) if (s[n] < '0' || s[n] > '9') return;
#define TWO(k) ((s[k] - '0') * 10 + s[k + 1] - '0')
            v->u.l = daynumber(TWO(0) * 100 + TWO(2), TWO(4), TWO(6));
        }
        break;
    case 'L': v->len = 0; v->u.l = *s == 'T' || *s == 't' || *s == 'Y' || *s == 'y'; break;
    default: v->u.l = 0;                /* a memo */
    }
}

void putfield(struct area *a, int k, struct value *v)
{
    struct field *f = a->f + k;
    char *s, buf[132];
    int n;

    if (readonly(a->file)) error(E_READONLY);
    if (f->type == 'N' ? !NUMERIC(v) : v->t != f->type || f->type == 'M') error(E_TYPE);
    if (a->eof) return;
    load(a);
    s = a->buf + f->at; n = f->len;
    switch (f->type) {
    case 'C':
        if (v->len < n) { memmove(s, v->u.s, v->len); memset(s + v->len, ' ', n - v->len); }
        else memmove(s, v->u.s, n);
        break;
    case 'N':
        writenumber(v, n, f->dec, buf);
        if (*buf == '*') error(E_OVERFLOW);
        memcpy(s, buf, n);
        break;
    case 'D':
        if (v->u.l) { int d[3]; dayof(v->u.l, d); sprintf(buf, "%04d%02d%02d", d[0], d[1], d[2]); memcpy(s, buf, 8); }
        else memset(s, ' ', 8);
        break;
    case 'L': *s = v->u.l ? 'T' : 'F'; break;
    }
    a->dirty = a->changed = 1;
}

/* ---------------------------------------------------------------- opening, closing, making */
static void header(struct area *a)
{
    char h[8], end = 0x1a;
    int d[3];

    dayof(today(), d);
    h[0] = a->memo ? 0x83 : 3; h[1] = d[0] - 1900; h[2] = d[1]; h[3] = d[2];
    setlow(h + 4, (unsigned)(a->count & 0xffff)); setlow(h + 6, (unsigned)(a->count >> 16));
    diskwrite(a->file, 0L, h, 8);
    diskwrite(a->file, a->head + a->count * a->length, &end, 1);
    a->updated = today();
    a->changed = 0;
}

/* everything that is open is as it should be on the disk */
void settle(void)
{
    int k;
    struct area *a;

    for (k = 0; k <= AREAS; k++) if ((a = areas[k]) != 0) {
        keep(a);
        if (a->changed) { header(a); disksettle(a->file); }
    }
}

static void freearea(struct area *a)
{
    if (a->f) free(a->f);
    if (a->buf) free(a->buf);
    if (a->name) free(a->name);
    if (a->sought) free(a->sought);
    free(a);
}

void closearea(int k)
{
    struct area *a = areas[k];
    jmp_buf now, *old = home;
    int bad = 0;

    if (!a) return;
    if (a->held) error(E_BUSY);
    home = &now;
    if (!setjmp(now)) { keep(a); if (a->changed) header(a); disksettle(a->file); } else bad = failed;
    home = old;
    diskclose(a->file);
    areas[k] = 0;
    if (k == current) here = 0;
    freearea(a);
    if (bad) error(bad);
}
void closeall(void) { int k; for (k = 0; k <= AREAS; k++) closearea(k); select1(0); }

static struct area *newarea(char *name, int fields)
{
    struct area *a = calloc(1, sizeof *a);

    if (!a) error(E_MEMORY);
    a->name = malloc(strlen(name) + 1);
    a->f = malloc(fields * sizeof *a->f + 1);
    if (!a->name || !a->f) { freearea(a); error(E_MEMORY); }
    strcpy(a->name, name);
    a->fields = fields;
    if (++stamps == 0) { forgetfields(); stamps = 1; }
    a->stamp = stamps;
    return a;
}

/* the fields' places and the room for a record. 0: no room */
static int layout(struct area *a)
{
    int k;

    a->length = 1;
    for (k = 0; k < a->fields; k++) { a->f[k].at = a->length; a->length += a->f[k].len; if (a->f[k].type == 'M') a->memo = 1; }
    return a->length <= LARGEST && (a->buf = malloc(a->length)) != 0;
}

/* an error if it is, but for area k */
void theopen(char *name, int k)
{
    int j;

    for (j = 0; j <= AREAS; j++) if (j != k && areas[j] && !strcmp(areas[j]->name, name)) error(E_OPEN);
}

/* the table's name, from that of the file if there is none */
static void setalias(struct area *a, struct sym *alias, int k)
{
    char n[NAME + 1], *q, *s;
    int i;

    if (!alias) {
        for (s = q = a->name; *q; q++) if (*q == '/') s = q + 1;
        for (i = 0; i < NAME && (isalnum(s[i] & 255) || s[i] == '_'); i++) n[i] = toupper(s[i] & 255);
        n[i] = 0;
        alias = symbol(n);
    }
    if (k < AREAS) for (i = 0; i < AREAS; i++) if (areas[i] && areas[i]->alias == alias) error(E_ALIASUSED);
    a->alias = alias;
}

/* a table from a file, in area k. alias: 0, or its name */
void opentable(char *name, int k, struct sym *alias)
{
    static struct area *a;              /* (static: an error must not lose it) */
    char h[32], *q;
    int f, i, fields, bad = 0;
    jmp_buf now, *old = home;
    i32 size;

    closearea(k);
    theopen(name, k);
    f = diskopen(name, 1);
    a = 0;
    home = &now;
    if (setjmp(now)) bad = failed;
    else {
        size = disksize(f);
        if (size < 33) error(E_NOTDBF);
        diskread(f, 0L, h, 32);
        i = low(h + 8);
        fields = (i - 33) / 32;
        if (((*h & 0x7f) != 3 && (*h & 0x7f) != 0x43) || fields < 1 || fields > FIELDS || i > size) error(E_NOTDBF);
        a = newarea(name, fields);
        a->file = f; a->head = i;
        a->count = low(h + 4) | (i32)low(h + 6) << 16;
        i = low(h + 10);
        a->updated = daynumber(1900 + (h[1] & 255), h[2], h[3]);
        for (; a->got < fields; a->got++) {
            struct field *x = a->f + a->got;
            diskread(f, 32L + 32 * a->got, h, 32);
            if (*h == 0x0d) break;
            h[NAME] = 0; for (q = h; *q; q++) *q = toupper(*q & 255);
            x->name = symbol(h); x->type = h[11] == 'F' ? 'N' : h[11]; x->len = h[16]; x->dec = x->type == 'N' ? h[17] : 0;
            if (!strchr("CNDLM", x->type) || !x->len || (x->type == 'C' && h[17]) || (x->type == 'D' && x->len != 8)) error(E_NOTDBF);
        }
        a->fields = a->got;
        if (!layout(a)) error(a->length > LARGEST ? E_NOTDBF : E_MEMORY);
        if (a->length != i) error(E_NOTDBF);
        if (a->count < 0 || a->head + a->count * a->length > size) a->count = (size - a->head) / a->length;     /* what is there */
        setalias(a, alias, k);
    }
    home = old;
    if (a) a->place = a->head - a->length;      /* of record 0 */
    if (bad) { diskclose(f); if (a) freearea(a); error(bad); }
    areas[k] = a;
    if (k == current) here = a;
    gotop(a);
}

/* a new one with n fields, which are copied, in area k */
void maketable(char *name, struct field *x, int n, int k)
{
    char h[32];
    int i;
    static struct area *a;
    jmp_buf now, *old = home;

    closearea(k);
    theopen(name, -1);
    a = newarea(name, n);
    memcpy(a->f, x, n * sizeof *x);
    home = &now;
    if (setjmp(now)) { home = old; freearea(a); error(failed); }
    setalias(a, (struct sym *)0, k);
    home = old;
    if (!layout(a)) { i = a->length > LARGEST; freearea(a); error(i ? E_RECORD : E_MEMORY); }
    home = &now;
    if (setjmp(now)) { home = old; freearea(a); error(failed); }
    a->file = diskopen(name, 2);
    home = old;
    a->head = 32 * n + 34; a->place = a->head - a->length;
    areas[k] = a;
    if (k == current) here = a;
    memset(h, 0, 32);
    setlow(h + 8, a->head); setlow(h + 10, a->length);
    diskwrite(a->file, 0L, h, 32);
    for (i = 0; i < n; i++) {
        memset(h, 0, 32);
        strcpy(h, x[i].name->name);
        h[11] = x[i].type; h[16] = x[i].len; h[17] = x[i].dec;
        diskwrite(a->file, 32L * (i + 1), h, 32);
    }
    h[0] = 0x0d; h[1] = 0;
    diskwrite(a->file, 32L * n + 32, h, 2);
    header(a);
    go(a, 0L); a->bof = 1;
}

/* the records from n + 1 on go away */
void shorten(struct area *a, i32 n)
{
    a->dirty = 0; a->loaded = 0;
    a->count = n;
    disktrim(a->file, a->head + n * a->length);
    header(a);
    gotop(a);
}
