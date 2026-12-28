/* Memo fields: text of any length in a .dbt file, in blocks of 512 bytes, as dBASE III PLUS writes it. In a record is the number of the first
 * one; 0x1a 0x1a ends the text. In a value: type 'M', u.l that number, 0 for none, pad the area + 1 */
#include "xb.h"
#include "codes.h"
#include "table.h"
#include "screen.h"
#include "text.h"
#include "memo.h"
#include "scope.h"

#define SOFT 0x8d                       /* with a LF: dBASE's editor broke the line there */

/* ---------------------------------------------------------------- reading */
void opentext(struct text *t, struct value *v)
{
    struct area *a;

    t->at = t->from = 0; t->n = 0; t->s = 0; t->end = 0; t->f = -1; t->stop = 0;
    if (v->t == 'C') { t->s = v->u.s; t->end = v->len; return; }
    a = v->pad ? areas[v->pad - 1] : 0;
    if (!v->u.l || !a || !a->memo) return;
    t->f = a->memofile; t->at = v->u.l << 9; t->end = disksize(t->f);
}
static int charat(struct text *t)
{
    int k;

    if (t->at >= t->end) return -1;
    if (t->s) return t->s[(int)t->at] & 255;
    if (t->at < t->from || t->at >= t->from + t->n) {
        t->from = t->at;
        t->n = t->end - t->at < (i32)sizeof t->b ? (int)(t->end - t->at) : (int)sizeof t->b;
        diskread(t->f, t->at, t->b, t->n);
    }
    k = t->b[(int)(t->at - t->from)] & 255;
    if (k == 0x1a) { t->end = t->at; return -1; }
    return k;
}
int nextof(struct text *t)              /* the next character, -1 at the end */
{
    int k = charat(t);

    if (k < 0) return k;
    t->at++;
    if (k == SOFT && charat(t) == 10) { t->at++; return nextof(t); }
    return k;
}
/* a line of at most w characters, broken between words: how long, -1: there was none */
int lineof(struct text *t, int w, char *to)
{
    int c, n = 0, blank = 0;
    i32 behind = 0, was;

    for (;;) {
        was = t->at; c = nextof(t);
        if (c < 0) return n ? n : -1;
        if (c == 13) { if (charat(t) == 10) t->at++; return n; }
        if (c == 10 || (c == t->stop && c)) return n;
        if (c == 9) c = ' ';
        if (n == w) {
            if (c == ' ') return n;
            if (blank) { t->at = behind; return blank; }
            t->at = was;
            return n;
        }
        to[n++] = c;
        if (c == ' ') { blank = n; behind = t->at; }
    }
}
i32 sizeofmemo(struct value *v)
{
    struct text t;
    i32 n;

    opentext(&t, v);
    if (v->t == 'C') return v->len;
    for (n = 0; nextof(&t) >= 0; n++) ;
    return n;
}

/* a memo becomes characters, if it is not too long; from: without the first ones, n: at most so many, -1: all */
static void cut(struct value *v, i32 from, int n)
{
    struct text t;
    char *s = room(LONGEST);
    int k = 0, c = 0;

    opentext(&t, v);
    while (from > 0 && nextof(&t) >= 0) from--;
    while (k != n && (c = nextof(&t)) >= 0) { if (k == LONGEST) error(E_LONG); s[k++] = c; }
    top = s + k;
    v->t = 'C'; v->dec = v->pad = 0; v->len = k; v->u.s = s;
}
void aschars(struct value *v) { if (v->t == 'M') cut(v, 0L, -1); }

/* where what is in it, from 1 on, 0: it is not */
i32 inmemo(struct value *what, struct value *v)
{
    struct text t;
    i32 start, n;
    int k, c;

    if (!what->len) return 0;
    opentext(&t, v);
    for (n = 1; ; n++) {
        c = nextof(&t); start = t.at;
        if (c < 0) return 0;
        if (c != (*what->u.s & 255)) continue;
        for (k = 1; k < what->len && nextof(&t) == (what->u.s[k] & 255); k++) ;
        if (k == what->len) return n;
        t.at = start;
    }
}

/* the line that was asked for last: the next one is mostly wanted then */
static struct { struct value v; int w, line; i32 at; } known1;

/* functions that take a memo as it is, or text: 0: it is none of them, or not a memo */
int memofunction(int f, struct value *a, int n)
{
    struct text t;
    char *s;
    int w, k, m;

    if (f == F_MLCOUNT || f == F_MEMOLINE) {
        if (a->t != 'C' && a->t != 'M') error(E_ARGUMENT);
        w = n > 1 ? integer(a + 1) : 79;
        if (w < 1 || w > LONGEST) error(E_ARGUMENT);
        m = f == F_MLCOUNT ? 32000 : n > 2 ? integer(a + 2) : 1;
        s = room(w);
        opentext(&t, a);
        k = 1;
        if (a->t == 'M' && known1.v.u.l == a->u.l && known1.v.pad == a->pad && known1.w == w && known1.line <= m && f == F_MEMOLINE) { k = known1.line; t.at = known1.at; }
        for (n = -1; k <= m && (n = lineof(&t, w, s)) >= 0; k++) ;
        if (f == F_MLCOUNT) { top = s; whole(a, (i32)k - 1); return 1; }
        if (n < 0 || m < 1) n = 0;
        else if (a->t == 'M') { known1.v = *a; known1.w = w; known1.line = k; known1.at = t.at; }
        memset(s + n, ' ', w - n);
        a->t = 'C'; a->dec = a->pad = 0; a->len = w; a->u.s = s;
        return 1;
    }
    if (f == F_AT && a[1].t == 'M' && a->t == 'C') { whole(a, inmemo(a, a + 1)); return 1; }
    if (a->t != 'M') return 0;
    switch (f) {
    case F_LEN: whole(a, sizeofmemo(a)); return 1;
    case F_EMPTY:
        opentext(&t, a);
        while ((k = nextof(&t)) == ' ' || (k >= 9 && k <= 13)) ;
        a->t = 'L'; a->len = a->dec = 0; a->u.l = k < 0;
        return 1;
    case F_LEFT: case F_SUBSTR:
        if (!NUMERIC(a + 1) || (f == F_SUBSTR && n > 2 && !NUMERIC(a + 2))) error(E_ARGUMENT);
        k = integer(a + 1);
        if (f == F_LEFT) cut(a, 0L, k < 0 ? 0 : k);
        else { m = n > 2 ? integer(a + 2) : -1; if (k < 1) error(E_ARGUMENT); cut(a, k - 1L, n > 2 && m < 0 ? 0 : m); }
        return 1;
    }
    return 0;
}

/* ---------------------------------------------------------------- showing: the first line, then, below, the others of all */
#define MANY 6
static struct { struct value v; i32 at; int column; } more[MANY];
static int nmore = 0;

static int part1(int k)
{
    struct text t;
    char s[LONGEST];
    int n;

    opentext(&t, &more[k].v);
    if (more[k].at >= 0) t.at = more[k].at;
    n = lineof(&t, set.memowidth, s);
    more[k].at = t.at;
    if (n < 0) return 0;
    out(s, n);
    return n;
}
static int ended2(int k) { struct text t; opentext(&t, &more[k].v); t.at = more[k].at; return charat(&t) < 0; }

void showmemo(struct value *v)
{
    int n;

    if (nmore == MANY) error(E_DEEP);
    more[nmore].v = *v; more[nmore].at = -1; more[nmore].column = column < 0 ? 0 : column;
    for (n = part1(nmore); n < set.memowidth; n++) out(" ", 1);
    if (!ended2(nmore)) nmore++;
}
void restmemo(void)
{
    int k, at, some = nmore;

    while (some) {
        newline(); checkbreak();
        for (k = some = at = 0; k < nmore; k++) if (!ended2(k)) {
            for (; at < more[k].column; at++) out(" ", 1);
            at += part1(k);
            if (!ended2(k)) some = 1;
        }
    }
    nmore = 0;
}
void memotidy(void) { nmore = 0; known1.v.u.l = 0; }

/* ---------------------------------------------------------------- the file */
static char *nameof(char *to, char *table)
{
    char *q;

    strcpy(to, table);
    q = strrchr(to, '/'); q = strrchr(q ? q : to, '.');
    strcpy(q ? q : to + strlen(to), ".dbt");
    return to;
}
void openmemo(struct area *a, int new1)         /* -1: others may change it, too */
{
    char n[84], h[4];
    i32 size;
    jmp_buf now, *old = home;

    nameof(n, a->name);
    home = &now;
    if (setjmp(now)) { home = old; error(failed == E_NOFILE ? E_DBT : failed); }
    a->memofile = diskopen(n, new1 < 0 ? 3 : new1 ? 2 : 1);
    home = old;
    a->memo = 2;
    if (new1 > 0) { zapmemo(a); return; }
    size = disksize(a->memofile);
    a->memonext = 1;
    if (size >= 4) {
        diskread(a->memofile, 0L, h, 4);
        a->memonext = (i32)(h[3] & 255) << 24 | (i32)(h[2] & 255) << 16 | (i32)(h[1] & 255) << 8 | (h[0] & 255);
    }
    size = (size + 511) >> 9;
    if (a->memonext < 1 || a->memonext < size) a->memonext = size > 0 ? size : 1;
}
void memoagain(struct area *a)          /* another process changed the file */
{
    char h[4];

    known1.v.u.l = 0;
    diskread(a->memofile, 0L, h, 4);
    a->memonext = (i32)(h[3] & 255) << 24 | (i32)(h[2] & 255) << 16 | (i32)(h[1] & 255) << 8 | (h[0] & 255);
}
static void memohead(struct area *a)
{
    char h[4];
    int k;

    for (k = 0; k < 4; k++) h[k] = (int)(a->memonext >> (8 * k)) & 255;
    diskwrite(a->memofile, 0L, h, 4);
}
void zapmemo(struct area *a)
{
    char h[64];
    int k;

    if (disksize(a->memofile) > 512) disktrim(a->memofile, 512L);
    memset(h, 0, 64);
    for (k = 0; k < 512; k += 64) diskwrite(a->memofile, (i32)k, h, 64);
    a->memonext = 1; memohead(a);
}

/* ---------------------------------------------------------------- writing */
static i32 at1;                         /* where the next character goes */
static struct area *into;
static char pend[64];
static int npend;
static void flush1(void) { if (npend) diskwrite(into->memofile, at1, pend, npend); at1 += npend; npend = 0; }
static void put2(int c) { if (npend == 64) flush1(); pend[npend++] = c; }

/* size: at most. keep: what was there stays, as ESC may want it back */
static void start2(struct area *a, int k, i32 size, int keep1)
{
    struct field *f = a->f + k;
    struct value v;
    i32 block;
    char buf[16];

    if (readonly(a->file) || readonly(a->memofile)) error(E_READONLY);
    known1.v.u.l = 0;
    load(a); mustown(a); getfield(a, k, &v); block = v.u.l;
    if (!size) { touch(a); memset(a->buf + f->at, ' ', f->len); a->dirty = a->changed = 1; return; }
    size = (size + 2 + 511) >> 9;
    if (!block || keep1 || block >= a->memonext || (v.u.l = sizeofmemo(&v) + 2, (v.u.l + 511) >> 9) < size) { block = a->memonext; a->memonext += size; }
    memohead(a);
    sprintf(buf, "%*ld", f->len, (long)block);
    if ((int)strlen(buf) > f->len) error(E_OVERFLOW);
    touch(a); memcpy(a->buf + f->at, buf, f->len); a->dirty = a->changed = 1;
    into = a; at1 = block << 9; npend = 0;
}
static void end2(void) { put2(0x1a); put2(0x1a); while (((int)at1 + npend) & 511) put2(0); flush1(); }

void memofrom(struct area *a, int k, struct value *v)
{
    struct text t;
    struct value old;
    i32 size;
    int c;

    getfield(a, k, &old);
    if (v->t == 'M' && v->pad == old.pad && v->u.l == old.u.l) return;
    size = sizeofmemo(v);
    start2(a, k, size, 0);
    if (!size) return;
    opentext(&t, v);
    while ((c = nextof(&t)) >= 0) put2(c);
    end2();
}
/* from the editor: '\n' ends a line */
void memostore(struct area *a, int k, char *s, int n)
{
    int i;
    i32 size = n;

    for (i = 0; i < n; i++) if (s[i] == '\n') size++;
    start2(a, k, size, 1);
    if (!n) return;
    for (; n; n--, s++) if (*s == '\n') { put2(13); put2(10); } else put2(*s);
    end2();
}
/* to the editor. -1: too long */
int memoload(struct area *a, int k, char *s, int max)
{
    struct text t;
    struct value v;
    int c, n = 0;

    getfield(a, k, &v); opentext(&t, &v);
    while ((c = nextof(&t)) >= 0) {
        if (n == max) return -1;
        if (c == 13) { if (charat(&t) == 10) t.at++; c = '\n'; }
        else if (c == 10) c = '\n';
        s[n++] = c;
    }
    return n;
}

/* APPEND MEMO field FROM file [OVERWRITE], COPY MEMO field TO file [ADDITIVE] */
static int thememo(void)
{
    char n[NAME + 1];
    int k;

    needed();
    if (!name(n)) wrong(E_SYNTAX, p);
    k = fieldno(here, symbol(n));
    if (k < 0 || here->f[k].type != 'M') wrong(E_FIELD, p);
    return k;
}
void appendmemo(void)
{
    int k = thememo(), c, over;
    char f[80];
    FILE *i;
    struct text t;
    struct value v;
    i32 size;

    if (!word("FROM")) wrong(E_SYNTAX, p);
    filename(f, ".txt"); over = word("OVERWRITE"); lineend();
    if (here->stale) resolve(here);
    if (here->eof) return;
    i = readtext(f);
    for (size = 0; (c = nextchar(i)) != EOF; ) size += c == '\n' ? 2 : 1;
    fclose(i);
    getfield(here, k, &v);
    if (!over) size += sizeofmemo(&v);
    if (over || !v.u.l) opentext(&t, &v), t.end = t.at; else opentext(&t, &v);
    start2(here, k, size, 1);
    if (!size) return;
    while ((c = nextof(&t)) >= 0) put2(c);
    i = readtext(f);
    while ((c = nextchar(i)) != EOF) if (c == '\n') { put2(13); put2(10); } else put2(c);
    fclose(i);
    end2();
}
void copymemo(void)
{
    int k = thememo(), c, add1;
    char f[80];
    FILE *o;
    struct text t;
    struct value v;

    if (!word("TO")) wrong(E_SYNTAX, p);
    filename(f, ".txt"); add1 = word("ADDITIVE"); lineend();
    if (!add1 && !mayreplace(f)) return;
    getfield(here, k, &v); opentext(&t, &v);
    if (!(o = fopen(f, add1 ? "a" : "w"))) error(E_CREATE);
    while ((c = nextof(&t)) >= 0) {
        if (c == 13) { if (charat(&t) == 10) t.at++; c = '\n'; }
        putc(c, o);
    }
    c = ferror(o); if (fclose(o) || c) error(E_WRITE);
}
