/* dsort: sorts, merges, copies, selects, sums, reshapes, splits and joins files, as control statements say it: a small DFSORT.
 *   dsort SORTIN=in [SORTIN=in2 ...] SORTOUT=out [SYSIN=deck] [NAME=file ...]        the statements are in deck, or on standard input
 *   dsort in out ["statement" ...]                                                  none: whole lines, ascending
 * README.md describes the statements. The records are sorted by ../../cobol/lib/sorter.c, as those of COBOL's SORT are.
 * Numbers have up to 32 decimal digits here, so nothing depends on the size of a long. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <ctype.h>
#include <errno.h>
#ifdef OS9
#include <os9.h>
void bigpieces(int path);
#endif
#include "cb.h"
#include "sort.h"

#define MAXREC 4096                     /* the longest record */
#define AUTO 1024                       /* and the longest line, if no LENGTH is given */
#define DECK 5000
#define FIELDS 64                       /* of all SORT, SUM, JOINKEYS together */
#define CONDS 60
#define ITEMS 100
#define OUTFILS 10
#define NAMES 20                        /* in all FNAMES */
#define DDS 32

enum { CH, ZD, PD, BI, FI, FS };
struct fld { word pos, len; uchar fmt, down; };         /* pos: from 0 on */
struct num { uchar neg; uchar d[32]; };
enum { FIELD, FILL, TEXT, WHICH };
struct piece1 { uchar kind, c; word pos, len, times; char *s; };        /* of a record that is made: a field (c: of F1 or F2), len times c, a text, ? */
struct cond { struct fld a, b; uchar op, other, or1; char *s; word len; struct num *n; };      /* other: b, not s or n. or1: OR follows */
struct outfil { uchar name, names, cond, conds, omit, save, item, items, next; word split, done; unsigned long from, to; };

static char deck[DECK], *cp = deck;
static struct fld fields[FIELDS];
static int nfields, keys, nkeys, sums, nsums;
static struct cond conds[CONDS];
static int nconds, mainconds, omit;
static struct piece1 items[ITEMS];
static int nitems, inrec, ninrec, outrec, noutrec, form, nform;
static struct outfil outfils[OUTFILS];
static int noutfils;
static char names[NAMES][9];
static struct file1 { FILE *f; char *b; word i, n; long at; } files[NAMES];        /* n characters in b; read: i of them are used, and b begins at at */
static int nnames;
static struct { char name[9]; char *path; } dds[DDS];
static int ndds;
static struct side { char dd[9]; int keys, nkeys; word length; uchar sorted, unchecked; struct file1 f; char *rec; word n; long at; } sides[2];
static uchar copying, merging, summing, joining, alone1, alone2, only, given, spool;
static char fillc = ' ', type = 0;
static word length, reach, bufsize;     /* RECORD LENGTH; how far the fields go; room for a record */
static unsigned long skip, stop = 0xffffffff, nin, nselected, nout, noutfil;

/* ---------------------------------------------------------------- the end */
static void fail(char *s, char *what)
{
    fprintf(stderr, "dsort: %s", s);
    if (what) fprintf(stderr, " %s", what);
    putc('\n', stderr);
    exit(16);
}

enum {
#define E(n, s, k) E_##n,
#include "errors.h"
#undef E
    ERRORS };
void initdisk(void);
void cb_disk(void) { initdisk(); }
void error(int e)                       /* xBase's files for sorting call this */
{
    static uchar again = 0;

    if (again++) exit(16);
    if (e == E_MEMORY) fail("there is no memory", 0);
    if (e == E_WRITE && (errno == ENOSPC || errno == 217)) fail("the disk is full", 0);
    fail(e == E_CREATE ? "a work file cannot be made" : "an error of the disk, in a work file", 0);
}

static char *room(word n)
{
    char *p = malloc(n ? n : 1);

    if (!p) fail("there is no memory", 0);
    return p;
}

/* ---------------------------------------------------------------- numbers */
static int zero(struct num *n)
{
    int k;

    for (k = 0; k < 32; k++) if (n->d[k]) return 0;
    return 1;
}

static void digit(struct num *n, int d) { memmove(n->d, n->d + 1, 31); n->d[31] = d; }

/* the characters at p as a number of this kind */
static void getnum(struct num *n, char *s, int len, int fmt)
{
    uchar *p = (uchar *)s, b[8];
    int k, c, r, i;

    memset((char *)n, 0, sizeof *n);
    switch (fmt) {
    case ZD:
        for (; len; len--) {
            c = *p++ & 255;
            if (c >= '0' && c <= '9') digit(n, c - '0');
            else if (c >= 'p' && c <= 'y') { digit(n, c - 'p'); n->neg = 1; }
            else if (c >= 0xd0 && c <= 0xd9) { digit(n, c - 0xd0); n->neg = 1; }
            else if (c >= 0xc0 && c <= 0xc9) digit(n, c - 0xc0);
            else if (c == '{') digit(n, 0);
            else if (c >= 'A' && c <= 'I') digit(n, c - 'A' + 1);
            else if (c == '}') { digit(n, 0); n->neg = 1; }
            else if (c >= 'J' && c <= 'R') { digit(n, c - 'J' + 1); n->neg = 1; }
            else if (c == '-') n->neg = 1;
        }
        break;
    case PD:
        for (k = 0; k < len; k++) { digit(n, p[k] >> 4 & 15); if (k + 1 < len) digit(n, p[k] & 15); }
        c = p[len - 1] & 15; n->neg = c == 13 || c == 11;
        break;
    case BI: case FI:
        memcpy((char *)b, (char *)p, len);
        if (fmt == FI && b[0] & 128) {
            n->neg = 1;
            for (k = len - 1, c = 1; k >= 0; k--) { c += ~b[k] & 255; b[k] = c; c >>= 8; }
        }
        for (i = 31; i > 11; i--) {             /* divided by 10 */
            for (r = k = 0; k < len; k++) { r = r << 8 | (b[k] & 255); b[k] = r / 10; r %= 10; }
            n->d[i] = r;
        }
        break;
    case FS:
        while (len && *p == ' ') { p++; len--; }
        if (len && (*p == '-' || *p == '+')) { n->neg = *p == '-'; p++; len--; }
        for (; len && isdigit(*p & 255); len--) digit(n, *p++ - '0');
    }
    if (n->neg && zero(n)) n->neg = 0;
}

/* n as such a field: 0 if it does not fit */
static int putnum(struct num *n, char *s, int len, int fmt)
{
    uchar *p = (uchar *)s, b[9];
    int k, c, i, first;

    for (first = 0; first < 32 && !n->d[first]; first++) ;
    switch (fmt) {
    case ZD:
        if (32 - first > len) return 0;
        for (k = 0; k < len; k++) p[k] = n->d[32 - len + k] + '0';
        if (n->neg) p[len - 1] += 'p' - '0';
        return 1;
    case PD:
        if (32 - first > 2 * len - 1) return 0;
        for (k = len - 1, i = 31, p[k] = n->d[i--] << 4 | (n->neg ? 13 : 12); k--; i -= 2) p[k] = (i > 0 ? n->d[i - 1] << 4 : 0) | n->d[i];
        return 1;
    case BI: case FI:
        if (n->neg && fmt == BI) return 0;
        memset((char *)b, 0, 9);
        for (; first < 32; first++) {
            c = n->d[first];
            for (k = 8; k >= 0; k--) { c += (b[k] & 255) * 10; b[k] = c; c >>= 8; }
            if (c || b[0]) return 0;
        }
        for (k = 1; k < 9 - len; k++) if (b[k]) return 0;
        if (fmt == FI && b[9 - len] & 128) {            /* only the least one has this */
            if (!n->neg || b[9 - len] & 127) return 0;
            for (k = 10 - len; k < 9; k++) if (b[k]) return 0;
        }
        if (n->neg) for (k = 8, c = 1; k; k--) { c += ~b[k] & 255; b[k] = c; c >>= 8; }
        memcpy(s, (char *)b + 9 - len, len);
        return 1;
    }
    if (32 - first + (n->neg != 0) > len) return 0;
    if (first == 32) first = 31;
    memset(s, ' ', len);
    s += len - (32 - first);
    if (n->neg) s[-1] = '-';
    for (; first < 32; first++) *s++ = n->d[first] + '0';
    return 1;
}

static int amount(struct num *a, struct num *b) { return memcmp((char *)a->d, (char *)b->d, 32); }
static int cmpnum(struct num *a, struct num *b)
{
    int c;

    if (a->neg != b->neg) return a->neg ? -1 : 1;
    c = amount(a, b);
    return a->neg ? -c : c;
}

static int addnum(struct num *a, struct num *b)         /* a += b: 0 if that has too many digits */
{
    struct num h;
    int k, c = 0;

    if (a->neg == b->neg) {
        for (k = 31; k >= 0; k--) { c += a->d[k] + b->d[k]; if (c > 9) { a->d[k] = c - 10; c = 1; } else { a->d[k] = c; c = 0; } }
        return !c;
    }
    if (amount(a, b) < 0) { h = *a; *a = *b; b = &h; }
    for (k = 31; k >= 0; k--) { c += a->d[k] - b->d[k]; if (c < 0) { a->d[k] = c + 10; c = -1; } else { a->d[k] = c; c = 0; } }
    if (zero(a)) a->neg = 0;
    return 1;
}

/* ---------------------------------------------------------------- the statements */
static void wrong(char *s)
{
    char near[42];
    int k;

    for (k = 0; k < 40 && cp[k] && cp[k] != '\n'; k++) near[k] = cp[k];
    near[k] = 0;
    fprintf(stderr, "dsort: %s", s);
    if (*near) fprintf(stderr, ", at \"%s\"", near);
    putc('\n', stderr);
    exit(16);
}

static void blanks(void) { while (*cp == ' ' || *cp == '\t' || *cp == '\n') cp++; }
static int accept(int c)                /* (if not, the end of this line is not skipped: another statement can begin there) */
{
    char *was = cp;

    blanks();
    if (*cp != c) { cp = was; return 0; }
    cp++;
    return 1;
}
static void expect(int c) { static char m[] = "a ? is missing"; if (!accept(c)) { m[2] = c; wrong(m); } }

static char w[12];
static int isname(int c) { return isalnum(c & 255) || c == '_' || c == '#' || c == '@' || c == '$' || c == '-'; }
static int aword(void)
{
    int n = 0;

    blanks();
    for (; isname(*cp); cp++) if (n < 11) w[n++] = toupper(*cp & 255);
    w[n] = 0;
    return n;
}
static int is(char *s) { return strcmp(w, s) == 0; }

static unsigned long big(void)
{
    unsigned long v = 0;

    blanks();
    if (!isdigit(*cp & 255)) wrong("a number is missing");
    while (isdigit(*cp & 255)) { if (v > 400000000) wrong("this number is too large"); v = v * 10 + (*cp++ - '0'); }
    return v;
}
static word number(void)
{
    unsigned long v = big();

    if (v > 32767) wrong("this number is too large");
    return (word)v;
}

static int format1(void)
{
    static char *f[] = { "CH", "ZD", "PD", "BI", "FI", "FS", "AC", "AQ", "CSF", 0 };
    static uchar what[] = { CH, ZD, PD, BI, FI, FS, CH, CH, FS };
    int k;

    for (k = 0; f[k]; k++) if (is(f[k])) return what[k];
    return -1;
}

static void place(struct fld *f)        /* p,l */
{
    f->pos = number();
    if (!f->pos) wrong("the first position is 1");
    f->pos--;
    expect(','); f->len = number();
    if (!f->len || f->len > MAXREC || f->pos + f->len > MAXREC) wrong("no record is so long");
    f->fmt = CH; f->down = 0;
}
static void formatted(struct fld *f, int k)
{
    static uchar most[] = { 0, 31, 16, 8, 8, 32 };

    if (k < 0) wrong("the format is missing");
    f->fmt = k;
    if (k != CH && f->len > most[k]) wrong("a field of this format is not so long");
}

/* what: 0 SUM, 1 SORT, 2 JOINKEYS. A format can also be said for all of them, by FORMAT= */
static uchar needformat;
static void fieldlist(int what)
{
    struct fld *f;
    int k;

    expect('(');
    do {
        if (nfields == FIELDS) wrong("there are too many fields");
        f = &fields[nfields++];
        place(f);
        if (what == 2) { expect(','); aword(); }
        else {
            k = -1;
            if (accept(',')) {
                char *was = cp - 1;

                blanks();
                if (isdigit(*cp & 255)) { cp = was; needformat = 1; f->fmt = 255; continue; }   /* SUM: the next one */
                aword(); k = format1();
            }
            if (k >= 0) { formatted(f, k); if (what) { expect(','); aword(); } }
            else { needformat = 1; f->fmt = 255; }
        }
        if (what) { if (is("D")) f->down = 1; else if (!is("A")) wrong("A or D is missing"); }
    } while (accept(','));
    expect(')');
}

static char *literal(word *n, int hex)  /* '...' */
{
    static char h[] = "0123456789ABCDEF";
    char *to = cp, *s = cp, *a, *b;

    if (*cp++ != '\'') wrong("a quote is missing");
    for (;;) {
        if (!*cp || *cp == '\n') wrong("a quote is missing at the end");
        if (*cp == '\'') { cp++; if (hex || *cp != '\'') break; }
        if (!hex) { *to++ = *cp++; continue; }
        a = strchr(h, toupper(*cp & 255)); b = cp[1] ? strchr(h, toupper(cp[1] & 255)) : 0;
        if (!a || !b) wrong("X needs pairs of hexadecimal digits");
        *to++ = a - h << 4 | b - h; cp += 2;
    }
    *n = to - s;
    return s;                           /* it stays in the deck: there it was longer */
}
static int quoted(int c) { return toupper(*cp & 255) == c && cp[1] == '\''; }

static struct piece1 *newitem(int kind)
{
    if (nitems == ITEMS) wrong("there are too many items");
    items[nitems].kind = kind; items[nitems].times = 1; items[nitems].c = ' ';
    return &items[nitems++];
}

/* INREC, OUTREC: p,l  C'..'  X'..'  nC'..'  nX  nZ  c: */
static word sizeof1(int from, int n)
{
    word s = 0;

    for (; n; n--, from++) s += items[from].len * items[from].times;
    return s;
}
static int itemlist(int *from)
{
    struct piece1 *i;
    word v;

    *from = nitems;
    expect('(');
    do {
        blanks();
        v = 1;
        if (isdigit(*cp & 255)) {
            v = number();
            if (*cp == ':') {           /* the next one begins in this column */
                word n = sizeof1(*from, nitems - *from);

                cp++;
                if (!v || n >= v) wrong("the record is already behind this column");
                i = newitem(FILL); i->len = v - 1 - n;
                blanks(); v = 1;
                if (isdigit(*cp & 255)) v = number();
                else if (!quoted('C') && !quoted('X')) wrong("an item is missing");
            }
        }
        if (quoted('C') || quoted('X')) { int hex = !quoted('C'); i = newitem(TEXT); i->times = v; cp++; i->s = literal(&i->len, hex); }
        else if (toupper(*cp & 255) == 'X' || toupper(*cp & 255) == 'Z') { i = newitem(FILL); i->len = v; if (toupper(*cp & 255) == 'Z') i->c = 0; cp++; }
        else { i = newitem(FIELD); if (!v) wrong("the first position is 1"); i->pos = v - 1; expect(','); i->len = number(); if (!i->len || i->pos + i->len > MAXREC) wrong("no record is so long"); }
        if (sizeof1(*from, nitems - *from) > MAXREC || i->times > MAXREC) wrong("the record would be too long");
    } while (accept(','));
    expect(')');
    return nitems - *from;
}

static int condlist(int from)
{
    static char *ops[] = { "EQ", "NE", "GT", "GE", "LT", "LE", 0 };
    struct cond *c;
    struct num *n;
    int k, neg;

    nconds = from;
    expect('(');
    for (;;) {
        if (nconds == CONDS) wrong("there are too many conditions");
        c = &conds[nconds++];
        place(&c->a); expect(','); aword(); formatted(&c->a, format1());
        expect(','); aword();
        for (k = 0; ops[k] && !is(ops[k]); k++) ;
        if (!ops[k]) wrong("EQ, NE, GT, GE, LT or LE is missing");
        c->op = k;
        expect(','); blanks();
        if (quoted('C') || quoted('X')) {
            int hex = !quoted('C');

            cp++; c->s = literal(&c->len, hex);
            if (c->a.fmt != CH) {
                if (hex && c->len > 8) wrong("this is no number");
                c->n = (struct num *)room(sizeof(struct num)); getnum(c->n, c->s, c->len, hex ? BI : FS);
            }
        } else {
            char *was = cp;

            neg = *cp == '-';
            if (neg || *cp == '+') cp++;
            if (!isdigit(*cp & 255)) wrong("a field, C'...', X'...' or a number is missing");
            n = (struct num *)room(sizeof *n);
            for (k = 0; isdigit(cp[k] & 255); k++) ;
            if (k > 31) wrong("this number is too long");
            getnum(n, cp, k, FS); cp += k;
            c->s = was; c->len = cp - was;
            if (neg && !zero(n)) n->neg = 1;
            c->n = n;
            blanks();
            if (*cp == ',' && was[0] != '+' && was[0] != '-') {         /* p,l,f; or it is a number, and AND or OR follows */
                char *q = cp + 1;

                while (*q == ' ' || *q == '\n') q++;
                if (isdigit(*q & 255)) {
                    cp = was; free(n); c->n = 0; c->other = 1;
                    place(&c->b); expect(','); aword(); formatted(&c->b, format1());
                    if ((c->a.fmt == CH) != (c->b.fmt == CH)) wrong("characters and a number cannot be compared");
                }
            }
        }
        if (accept(')')) break;
        expect(','); aword();
        if (is("OR")) c->or1 = 1; else if (!is("AND")) wrong("AND or OR is missing");
        expect(',');
    }
    return nconds - from;
}

static void ddname(char *to)
{
    char *s = cp;
    int n = 0;

    blanks(); s = cp;
    while (isname(*cp)) { if (n == 8) { cp = s; wrong("a name has 8 characters at most"); } to[n++] = toupper(*cp++ & 255); }
    to[n] = 0;
    if (!n) wrong("the name of a file is missing");
}

static void outfil(void)
{
    struct outfil *o;
    int k;

    if (noutfils == OUTFILS) wrong("there are too many OUTFIL statements");
    o = &outfils[noutfils++];
    o->from = 1; o->to = 0xffffffff;
    do {
        aword();
        if (is("SAVE")) { o->save = 1; continue; }
        if (is("SPLIT")) { o->split = 1; continue; }
        if (is("FNAMES") || is("FILES")) {
            expect('='); k = accept('('); o->name = nnames;
            do { if (nnames == NAMES) wrong("there are too many files"); ddname(names[nnames++]); } while (k && accept(','));
            if (k) expect(')');
            o->names = nnames - o->name;
        } else if (is("INCLUDE") || is("OMIT")) { o->omit = is("OMIT"); expect('='); o->cond = nconds; o->conds = condlist(nconds); }
        else if (is("OUTREC") || is("BUILD")) { int n; expect('='); o->items = itemlist(&n); o->item = n; }
        else if (is("STARTREC")) { expect('='); o->from = big(); }
        else if (is("ENDREC")) { expect('='); o->to = big(); }
        else if (is("SPLITBY")) { expect('='); if (!(o->split = number())) wrong("SPLITBY needs a number"); }
        else wrong("OUTFIL does not know this");
    } while (accept(','));
    if (!o->names) wrong("OUTFIL needs FNAMES");
    if (o->save && (o->conds || o->from != 1 || o->to != 0xffffffff)) wrong("SAVE takes what no other OUTFIL has: no INCLUDE, OMIT, STARTREC or ENDREC");
}

static void joinkeys(void)
{
    struct side *s = 0;

    joining = 1;
    do {
        aword();
        if (is("F1") || is("F2")) { s = &sides[w[1] - '1']; if (s->dd[0]) wrong("this file has its JOINKEYS already"); expect('='); ddname(s->dd); continue; }
        if (!s) wrong("JOINKEYS begins with F1= or F2=");
        if (is("FIELDS")) { expect('='); s->keys = nfields; fieldlist(2); s->nkeys = nfields - s->keys; }
        else if (is("SORTED")) s->sorted = 1;
        else if (is("NOSEQCK")) s->unchecked = 1;
        else if (is("LENGTH")) { expect('='); s->length = number(); }
        else wrong("JOINKEYS does not know this");
    } while (accept(','));
    if (!s || !s->nkeys) wrong("JOINKEYS needs FIELDS");
}

static void join(void)
{
    aword();
    if (!is("UNPAIRED")) wrong("UNPAIRED is missing");
    while (accept(',')) {
        aword();
        if (is("F1")) alone1 = 1; else if (is("F2")) alone2 = 1; else if (is("ONLY")) only = 1; else wrong("F1, F2 or ONLY is missing");
    }
    if (!alone1 && !alone2) alone1 = alone2 = 1;
}

static void reformat1(void)
{
    struct piece1 *i;
    word n;
    char *s;

    do {
        aword(); expect('=');
        if (is("FIELDS") || is("BUILD")) {
            expect('('); form = nitems;
            do {
                if (accept('?')) { i = newitem(WHICH); i->len = 1; continue; }
                aword();
                if (is("F1") || is("F2")) { given = w[1]; expect(':'); }
                else wrong("F1:, F2: or ? is missing");
                for (;;) {              /* F1:p,l,p,l,F2:p,l */
                    i = newitem(FIELD); i->c = given; i->pos = number();
                    if (!i->pos) wrong("the first position is 1");
                    i->pos--; expect(','); i->len = number();
                    if (!i->len || i->pos + i->len > MAXREC) wrong("no record is so long");
                    blanks();
                    { char *q = cp + 1; while (*q == ' ' || *q == '\n') q++; if (*cp != ',' || !isdigit(*q & 255)) break; }
                    cp++;
                }
            } while (accept(','));
            expect(')'); nform = nitems - form;
            if (sizeof1(form, nform) > MAXREC) wrong("the record would be too long");
        } else if (is("FILL")) {
            blanks();
            if (!quoted('C') && !quoted('X')) wrong("FILL needs C'.' or X'..'");
            n = !quoted('C'); cp++; s = literal(&n, n);
            if (n != 1) wrong("FILL needs one character");
            fillc = *s;
        } else wrong("REFORMAT does not know this");
    } while (accept(','));
}

/* what SORT and OPTION have in common: 1 if it was one of these */
static int option(void)
{
    if (is("EQUALS") || is("NOEQUALS")) return 1;       /* it is always so */
    if (is("COPY")) { copying = 1; return 1; }
    if (is("SKIPREC")) { expect('='); skip = big(); return 1; }
    if (is("STOPAFT")) { expect('='); stop = big(); return 1; }
    return 0;
}

static void allformats(int from, int n)
{
    int k = -1;

    if (accept(',') ) {
        aword();
        if (!is("FORMAT")) wrong("the format is missing");
        expect('='); aword(); k = format1();
    }
    for (; n; n--, from++) if (fields[from].fmt == 255) formatted(&fields[from], k);
    needformat = 0;
}

static void parse(void)
{
    uchar sorts = 0;

    for (;;) {
        blanks();
        if (!*cp) break;
        if (*cp == '*') { while (*cp && *cp != '\n') cp++; continue; }
        if (!aword()) wrong("a statement is missing");
        if (is("SORT") || is("MERGE")) {
            if (sorts++) wrong("there is a SORT or MERGE already");
            merging = is("MERGE");
            do {
                aword();
                if (is("FIELDS")) {
                    expect('='); blanks();
                    if (*cp == '(') { char *q = cp + 1; while (*q == ' ') q++; if (toupper(*q & 255) == 'C') { cp = q; aword(); if (!is("COPY")) wrong("a position is missing"); expect(')'); copying = 1; continue; } }
                    else { aword(); if (!is("COPY")) wrong("a ( or COPY is missing"); copying = 1; continue; }
                    keys = nfields; fieldlist(1); nkeys = nfields - keys;
                    if (needformat) allformats(keys, nkeys);
                } else if (is("FORMAT")) { expect('='); aword(); }      /* (each has its own) */
                else if (!option()) wrong("SORT does not know this");
            } while (accept(','));
        } else if (is("RECORD")) do {
            aword(); expect('=');
            if (is("TYPE")) { aword(); if (!is("F") && !is("L") && !is("V")) wrong("TYPE is F, L or V"); type = w[0]; }
            else if (is("LENGTH")) { int k = accept('('); length = number(); if (k) expect(')'); if (!length || length > MAXREC) wrong("a record has 1 to 4096 characters"); }
            else wrong("RECORD does not know this");
        } while (accept(','));
        else if (is("INCLUDE") || is("OMIT")) {
            if (nconds) wrong("INCLUDE and OMIT: only one of them, and before OUTFIL");
            omit = is("OMIT");
            aword(); if (!is("COND")) wrong("COND is missing");
            expect('='); blanks();
            if (*cp != '(') { aword(); if (is("NONE")) { if (!omit) stop = 0; } else if (is("ALL")) { if (omit) stop = 0; } else wrong("a ( is missing"); }
            else mainconds = condlist(0);
        } else if (is("SUM")) {
            aword(); if (!is("FIELDS")) wrong("FIELDS is missing");
            if (summing++) wrong("there is a SUM already");
            expect('='); blanks();
            if (*cp != '(') { aword(); if (!is("NONE")) wrong("a ( or NONE is missing"); }
            else {
                int k;

                sums = nfields; fieldlist(0); nsums = nfields - sums;
                if (needformat) allformats(sums, nsums);
                for (k = sums; k < nfields; k++) if (fields[k].fmt == CH) wrong("SUM needs numbers");
            }
        } else if (is("INREC") || is("OUTREC")) {
            int in = is("INREC");

            aword(); if (!is("FIELDS") && !is("BUILD")) wrong("FIELDS is missing");
            expect('=');
            if (in) ninrec = itemlist(&inrec); else noutrec = itemlist(&outrec);
        } else if (is("OPTION")) do {
            aword();
            if (!option()) {            /* another one: it says something about a mainframe */
                if (accept('=')) { if (accept('(')) { while (*cp && *cp != ')') cp++; expect(')'); } else aword(); }
            }
        } while (accept(','));
        else if (is("OUTFIL")) outfil();
        else if (is("JOINKEYS")) joinkeys();
        else if (is("JOIN")) join();
        else if (is("REFORMAT")) reformat1();
        else if (is("END")) break;
        else wrong("there is no such statement");
        while (*cp == ' ' || *cp == '\t') cp++;         /* a remark can follow */
        while (*cp && *cp != '\n') cp++;
    }
}

/* ---------------------------------------------------------------- the records */
static char *path(char *name)
{
    int k;

    for (k = 0; k < ndds; k++) if (strcmp(dds[k].name, name) == 0) return dds[k].path;
    return 0;
}

static void full1(void)
{
    if (errno == ENOSPC || errno == 217) fail("the disk is full", 0);
    fail("a file cannot be written", 0);
}

/* Files are read and written in blocks: a call of getc or putc for each character would take most of the time */
static word block = 1024;
static void openit(struct file1 *f, char *name, char *mode)
{
    f->f = fopen(name, mode);
    if (!f->f) fail("cannot open", name);
    if (!f->b) f->b = room(block);
    f->i = f->n = 0; f->at = 0;
#ifdef OS9
    if (*mode == 'w') bigpieces(fileno(f->f));          /* two files that grow side by side would have 96K at most: see disk.c */
#endif
}

static int system1(struct file1 *f, char *b, word n, int write)
{
#ifdef OS9
    struct registers r;

    r.rg_a = fileno(f->f); r.rg_x = (unsigned)b; r.rg_y = n;
    if (_os9(write ? I_WRITE : I_READ, &r) < 0) { if (write) full1(); return 0; }
    return r.rg_y;
#else
    return write ? fwrite(b, 1, n, f->f) : fread(b, 1, n, f->f);
#endif
}

static int more(struct file1 *f)        /* 0: there is nothing more */
{
    f->at += f->n; f->i = 0;
    f->n = system1(f, f->b, block, 0);
    return f->n;
}

static word get(struct file1 *f, char *to, word n)
{
    word k = 0, m;

    while (k < n && (f->i < f->n || more(f))) {
        m = f->n - f->i; if (m > n - k) m = n - k;
        memcpy(to + k, f->b + f->i, m);
        k += m; f->i += m;
    }
    return k;
}

static long where(struct file1 *f) { return f->at + f->i; }
static void back(struct file1 *f, long at)
{
    if (at >= f->at && at <= f->at + f->n) { f->i = at - f->at; return; }
#ifdef OS9
    {
        struct registers r;

        r.rg_a = fileno(f->f); r.rg_x = (unsigned)(at >> 16); r.rg_u = (unsigned)at;
        _os9(I_SEEK, &r);
    }
#else
    fseek(f->f, at, SEEK_SET);
#endif
    f->at = at; f->i = f->n = 0;
}

static void flush1(struct file1 *f)
{
    if (f->n && system1(f, f->b, f->n, 1) != f->n) full1();
    f->n = 0;
}
static void put(struct file1 *f, char *s, word n)
{
    word m;

    while (n) {
        if (f->n == block) flush1(f);
        m = block - f->n; if (m > n) m = n;
        memcpy(f->b + f->n, s, m);
        f->n += m; s += m; n -= m;
    }
}
static void close1(struct file1 *f, int written)
{
    if (written) flush1(f);
    if (fclose(f->f) && written) full1();
    f->f = 0;
}

/* The next record of f, n: its length. most: LENGTH. As far as the fields go blanks follow (or zeros, TYPE=V) */
static int read1(struct file1 *f, char *rec, word most, word *n)
{
    int c;
    word k = 0, full, m;
    char *s, *e;

    if (type == 'L') {
        if (f->i == f->n && !more(f)) return 0;
        full = most ? most : AUTO;
        for (e = 0; !e && (f->i < f->n || more(f)); ) {
            s = f->b + f->i; m = f->n - f->i;
            e = memchr(s, '\n', m);
            if (e) m = e - s;
            f->i += m + (e != 0);
            if (m > full - k) { if (!most) fail("a line has more than 1024 characters: RECORD TYPE=L,LENGTH=n is needed", 0); m = full - k; }
            if (m) memcpy(rec + k, s, m);
            k += m;
        }
    } else if (type == 'F') {
        k = get(f, rec, most);
        if (!k) return 0;
        if (k < most) fail("the last record is not complete: is LENGTH right?", 0);
    } else {
        k = get(f, rec, 4);
        if (!k) return 0;
        c = (rec[0] & 255) << 8 | (rec[1] & 255);
        if (k < 4 || c < 4 || c > (most ? most : MAXREC) || rec[2] || rec[3]) fail("this is no file with records of TYPE=V, or one is longer than LENGTH", 0);
        if (c > 4 && get(f, rec + 4, c - 4) != c - 4) fail("the last record is not complete", 0);
        k = c;
    }
    *n = k;
    if (k < reach) memset(rec + k, type == 'V' ? 0 : ' ', reach - k);
    return 1;
}

static void write1(struct file1 *f, char *rec, word n, int made)        /* made: a line whose blanks at the end mean nothing */
{
    if (type == 'L') {
        if (made) while (n && rec[n - 1] == ' ') n--;
        put(f, rec, n); put(f, "\n", 1);
    } else {
        if (type == 'V') { rec[0] = n >> 8; rec[1] = n; rec[2] = rec[3] = 0; }
        put(f, rec, n);
    }
}

/* the record that the items say, from this one with n characters */
static word make(char *to, char *rec, word n, int from, int count)
{
    struct piece1 *i;
    char *s = to;
    word m, t;

    for (i = items + from; count; count--, i++) {
        if (i->kind == FIELD) {
            m = i->pos >= n ? 0 : n - i->pos; if (m > i->len) m = i->len;
            if (m) memcpy(s, rec + i->pos, m);
            if (m < i->len) memset(s + m, type == 'V' ? 0 : ' ', i->len - m);
            s += i->len;
        } else if (i->kind == FILL) { if (i->len) memset(s, i->c, i->len); s += i->len; }
        else for (t = i->times; t; t--) { if (i->len) memcpy(s, i->s, i->len); s += i->len; }
    }
    return s - to;
}

static int cmptext(char *a, word n, char *b, word m)
{
    word k = n < m ? n : m;
    int c = k ? memcmp(a, b, k) : 0;

    if (c) return c;
    for (; k < n; k++) if (a[k] != ' ') return (a[k] & 255) < ' ' ? -1 : 1;
    for (; k < m; k++) if (b[k] != ' ') return (b[k] & 255) < ' ' ? 1 : -1;
    return 0;
}

/* AND before OR */
static int selected(char *rec, int from, int n, int not)
{
    struct cond *c = conds + from;
    struct num a, b;
    int r, all = 1;

    if (!n) return 1;
    for (; n; n--, c++) {
        if (all) {
            if (c->a.fmt == CH) r = c->other ? cmptext(rec + c->a.pos, c->a.len, rec + c->b.pos, c->b.len) : cmptext(rec + c->a.pos, c->a.len, c->s, c->len);
            else {
                getnum(&a, rec + c->a.pos, c->a.len, c->a.fmt);
                if (c->other) getnum(&b, rec + c->b.pos, c->b.len, c->b.fmt);
                r = cmpnum(&a, c->other ? &b : c->n);
            }
            switch (c->op) { case 0: all = r == 0; break; case 1: all = r != 0; break; case 2: all = r > 0; break; case 3: all = r >= 0; break; case 4: all = r < 0; break; default: all = r <= 0; }
        }
        if (n == 1 || c->or1) { if (all) return !not; all = 1; }
    }
    return not;
}

/* what is compared for a record: characters whose order is that of the fields */
static int keylength(int from, int n)
{
    struct fld *f = fields + from;
    int s = 0;

    for (; n; n--, f++) s += f->fmt == ZD || f->fmt == FS ? 1 + (f->len + 1) / 2 : f->fmt == PD ? 1 + f->len : f->len;
    return s;
}
static void makekey(char *to, char *rec, int from, int n)
{
    struct fld *f = fields + from;
    struct num a;
    char *s, *q;
    int k;

    for (; n; n--, f++) {
        s = to;
        if (f->fmt == CH || f->fmt == BI || f->fmt == FI) {
            memcpy(to, rec + f->pos, f->len); to += f->len;
            if (f->fmt == FI) *s ^= 128;
        } else {
            getnum(&a, rec + f->pos, f->len, f->fmt);
            *to++ = !a.neg;
            for (k = 32 - (f->fmt == PD ? 2 * f->len : f->len + 1 & ~1); k < 32; k += 2) *to++ = a.d[k] << 4 | a.d[k + 1];
            if (a.neg) for (q = s + 1; q < to; q++) *q = ~*q;
        }
        if (f->down) for (q = s; q < to; q++) *q = ~*q;
    }
}

/* ---------------------------------------------------------------- the way of a record */
static char *inbuf, *madebuf, *outbuf, *filbuf, *key, *lastkey;
static int klen;
static struct file1 sortout;
static uchar made;                      /* the records are not as they were read */

static void emit(char *rec, word n)
{
    struct outfil *o;
    uchar m = made, taken = 0, pass;
    int k;

    nout++;
    if (noutrec) { n = make(outbuf, rec, n, outrec, noutrec); rec = outbuf; m = 1; }
    if (n < reach) memset(rec + n, type == 'V' ? 0 : ' ', reach - n);
    if (sortout.f) write1(&sortout, rec, n, m);
    for (pass = 0; pass < 2; pass++) for (o = outfils, k = noutfils; k; k--, o++) {
        char *s = rec;
        word len = n;
        uchar mm = m;
        int j;

        if (o->save != pass || (pass ? taken : nout < o->from || nout > o->to || !selected(rec, o->cond, o->conds, o->omit))) continue;
        if (!pass) taken = 1;
        noutfil++;
        if (o->items) { len = make(filbuf, rec, n, o->item, o->items); s = filbuf; mm = 1; }
        if (o->split) {
            write1(&files[o->name + o->next], s, len, mm);
            if (++o->done == o->split) { o->done = 0; if (++o->next == o->names) o->next = 0; }
        } else for (j = 0; j < o->names; j++) write1(&files[o->name + j], s, len, mm);
    }
}

static void take(char *rec, word n)
{
    nin++;
    if (nin <= skip || nselected >= stop || !selected(rec, 0, mainconds, omit)) return;
    nselected++;
    if (ninrec) {
        n = make(madebuf, rec, n, inrec, ninrec); rec = madebuf;
        if (n < reach) memset(rec + n, type == 'V' ? 0 : ' ', reach - n);
    }
    if (copying) { emit(rec, n); return; }
    makekey(key, rec, keys, nkeys);
    if (merging) {
        if (nselected > 1 && spool && memcmp(lastkey, key, klen) > 0) fail("MERGE: a file is not in order", 0);
        memcpy(lastkey, key, klen); spool = 1;
    }
    sr_put(key, rec, n);
}

/* ---------------------------------------------------------------- JOINKEYS */
static char work[2][16];
static void rmwork(void) { int k; for (k = 0; k < 2; k++) if (work[k][0]) { if (sides[k].f.f) close1(&sides[k].f, 0); remove(work[k]); } }

static char *jkey[2];
static int next(int k)                  /* the next record of this side, and its key */
{
    struct side *s = &sides[k];

    s->at = where(&s->f);
    if (work[k][0]) {
        if (get(&s->f, (char *)&s->n, sizeof s->n) != sizeof s->n) { s->rec[0] = 0; return 0; }
        get(&s->f, s->rec, s->n);
        if (s->n < reach) memset(s->rec + s->n, type == 'V' ? 0 : ' ', reach - s->n);
    } else if (!read1(&s->f, s->rec, s->length, &s->n)) return 0;
    makekey(jkey[k], s->rec, s->keys, s->nkeys);
    return 1;
}

static void joined(int a, int b)        /* a record of one side or both */
{
    struct piece1 *i = items + form;
    char *to = inbuf;
    int k;
    word m;

    for (k = nform; k; k--, i++) {
        if (i->kind == WHICH) { *to++ = a && b ? 'B' : a ? '1' : '2'; continue; }
        memset(to, fillc, i->len);
        if (i->c == '1' ? a : b) {
            struct side *s = &sides[i->c - '1'];

            m = i->pos >= s->n ? 0 : s->n - i->pos; if (m > i->len) m = i->len;
            if (m) memcpy(to, s->rec + i->pos, m);
            if (type == 'L') memset(to + m, ' ', i->len - m);           /* (a line is as if blanks followed) */
        }
        to += i->len;
    }
    m = to - inbuf;
    if (m < reach) memset(to, ' ', reach - m);
    take(inbuf, m);
}

static void joinfiles(void)
{
    int k, len;
    char *p, *same;

    len = keylength(sides[0].keys, sides[0].nkeys);
    if (len != keylength(sides[1].keys, sides[1].nkeys)) fail("JOINKEYS: the keys of F1 and F2 have not the same length", 0);
    if (len > MOSTKEY) fail("the keys are longer than 500 characters", 0);
    same = room(len); jkey[0] = room(len); jkey[1] = room(len);
    atexit(rmwork);
    for (k = 0; k < 2; k++) {
        struct side *s = &sides[k];
        struct file1 *f = &s->f, g;
        long last;

        if (!(p = path(s->dd))) fail("JOINKEYS: which file is it? Say NAME=file for", s->dd);
        openit(f, p, "rb");
        s->rec = inbuf;
        if (s->sorted) {
            for (last = 0; !s->unchecked && read1(f, inbuf, s->length, &s->n); last = 1) {
                makekey(jkey[k], inbuf, s->keys, s->nkeys);
                if (last && memcmp(same, jkey[k], len) > 0) fail("JOINKEYS: this file is not SORTED:", s->dd);
                memcpy(same, jkey[k], len);
            }
            back(f, 0L);
            continue;
        }
        sr_begin(len, path("SORTWK"));
        while (read1(f, inbuf, s->length, &s->n)) { makekey(jkey[k], inbuf, s->keys, s->nkeys); sr_put(jkey[k], inbuf, s->n); }
        close1(f, 0);
        sr_end();
        sprintf(work[k], "srt%03u.f%d", sr_id(), k + 1);
        g.b = f->b; openit(&g, work[k], "wb");
        while (sr_next((char *)0, inbuf, &s->n)) { put(&g, (char *)&s->n, sizeof s->n); put(&g, inbuf, s->n); }
        sr_done();
        close1(&g, 1);
        openit(f, work[k], "rb");
    }
    for (k = 0; k < 2; k++) sides[k].rec = room(bufsize);
}

static void pairs(void)
{
    int len = keylength(sides[0].keys, sides[0].nkeys), more1, more2, c;
    char *same = room(len);
    long group;

    more1 = next(0); more2 = next(1);
    while (more1 || more2) {
        c = !more1 ? 1 : !more2 ? -1 : memcmp(jkey[0], jkey[1], len);
        if (c < 0) { if (alone1) joined(1, 0); more1 = next(0); continue; }
        if (c > 0) { if (alone2) joined(0, 1); more2 = next(1); continue; }
        memcpy(same, jkey[0], len); group = sides[1].at;
        do {                            /* each of these with each of the other ones */
            back(&sides[1].f, group);
            while ((more2 = next(1)) && memcmp(same, jkey[1], len) == 0) if (!only) joined(1, 1);
        } while ((more1 = next(0)) && memcmp(same, jkey[0], len) == 0);
    }
    rmwork();
}

/* ---------------------------------------------------------------- SUM */
static unsigned apart = 0;
/* the sums of both records into the first: 0 if one of them does not fit, and nothing is changed */
static int addsums(char *to, char *rec, word *n)
{
    static char *sum = 0;
    char *s;
    struct fld *f = fields + sums;
    struct num a, b;
    int k;

    if (!sum) { word m = 0; for (k = 0; k < nsums; k++) m += f[k].len; sum = room(m); }
    for (s = sum, k = nsums; k; k--, f++) {
        getnum(&a, to + f->pos, f->len, f->fmt); getnum(&b, rec + f->pos, f->len, f->fmt);
        if (!addnum(&a, &b) || !putnum(&a, s, f->len, f->fmt)) { apart++; return 0; }
        s += f->len;
    }
    for (s = sum, f = fields + sums, k = nsums; k; k--, f++) {
        memcpy(to + f->pos, s, f->len); s += f->len;
        if (f->pos + f->len > *n) *n = f->pos + f->len;
    }
    return 1;
}

static void sorted(void)
{
    char *rec = inbuf, *held = 0, *t;
    word n, m = 0;

    if (!summing) { while (sr_next((char *)0, rec, &n)) { if (n < reach) memset(rec + n, type == 'V' ? 0 : ' ', reach - n); emit(rec, n); } return; }
    while (sr_next(key, rec, &n)) {
        if (n < reach) memset(rec + n, type == 'V' ? 0 : ' ', reach - n);
        if (held) {
            if (memcmp(key, lastkey, klen) == 0 && addsums(held, rec, &m)) continue;
            emit(held, m);
            t = held; held = rec; rec = t;
        } else { held = rec; rec = room(bufsize); }
        m = n; memcpy(lastkey, key, klen);
    }
    if (held) emit(held, m);
}

/* ---------------------------------------------------------------- all of it */
/* do these fields lie in records of so many characters? What goes on behind its end is cut off. 0: nobody knows */
static void check(struct fld *f, word most, char *what)
{
    if (most && f->pos + f->len > most) {
        if (f->fmt != CH || f->pos >= most) fail("a field lies behind the end of the record:", what);
        f->len = most - f->pos;
    }
    if (f->pos + f->len > reach) reach = f->pos + f->len;
}
static void checkconds(int from, int n, word most, char *what)
{
    for (; n; n--, from++) { check(&conds[from].a, most, what); if (conds[from].other) check(&conds[from].b, most, what); }
}
static void rdw(int from, char *what)   /* a record of TYPE=V begins with its length */
{
    if (items[from].kind != FIELD || items[from].pos || items[from].len < 4) fail("with TYPE=V this must begin with 1,4:", what);
}

static void usage(void)
{
    fputs("Usage: dsort SORTIN=file [SORTIN=file ...] SORTOUT=file [SYSIN=statements] [NAME=file ...]\n       dsort in out [\"statement\" ...]\n", stderr);
    exit(16);
}

static void outputs(void)
{
    char *p;
    int k;

    if ((p = path("SORTOUT")) != 0) openit(&sortout, p, "wb");
    for (k = 0; k < nnames; k++) openit(&files[k], path(names[k]), "wb");
}

int main(int argc, char **argv)
{
    char *p, *q, *in[16];
    int k, j, n, nins = 0, words = 0, statements = 0;
    word len, made1;
    struct file1 f;

    for (k = 1; k < argc; k++) {
        p = argv[k];
        for (q = p; isname(*q); q++) ;
        if (*q == '=' && q > p) {
            if (q - p > 8 || ndds == DDS) usage();
            for (n = 0; p < q; p++) dds[ndds].name[n++] = toupper(*p & 255);
            dds[ndds].name[n] = 0; dds[ndds].path = q + 1;
            if (strcmp(dds[ndds].name, "SORTIN") == 0) { if (nins == 16) usage(); in[nins++] = q + 1; }
            ndds++;
        } else if (*q == ' ') {         /* a statement */
            if (statements + strlen(p) > DECK - 3) fail("there are too many statements", 0);
            strcpy(deck + statements, p); strcat(deck, "\n"); statements = strlen(deck);
        } else {
            if (words == 2 || ndds == DDS) usage();
            strcpy(dds[ndds].name, words ? "SORTOUT" : "SORTIN"); dds[ndds++].path = p;
            if (!words++) { if (nins == 16) usage(); in[nins++] = p; }
        }
    }
    if (argc < 2) usage();
    if ((p = path("SYSIN")) != 0 || (!statements && !words)) {
        FILE *d = p ? fopen(p, "r") : stdin;

        if (!d) fail("cannot open", p);
        n = fread(deck + statements, 1, DECK - 1 - statements, d);
        if (statements + n == DECK - 1) fail("there are too many statements", 0);
        deck[statements + n] = 0;
        if (p) fclose(d);
        statements = 1;
    }
    if (statements) parse();
    if (!statements || (words && !nkeys && !copying && !merging)) {     /* whole lines */
        keys = nfields; fields[nfields].len = 255; fields[nfields++].fmt = CH; nkeys = 1;
    }
    if (!type) type = length ? 'F' : 'L';
    if (!nkeys && !copying) fail("there is no SORT or MERGE", 0);
    if (nkeys && copying) copying = 0;
    if (copying && summing) fail("SUM needs a SORT", 0);
    if (joining) {
        if (!sides[0].nkeys || !sides[1].nkeys) fail("JOINKEYS: both F1 and F2 are needed", 0);
        if (!nform) fail("JOINKEYS needs REFORMAT", 0);
        if (merging) fail("JOINKEYS and MERGE do not go together", 0);
        if (type == 'V') fail("JOINKEYS does not know TYPE=V", 0);
    } else if (!nins) fail("there is no SORTIN", 0);
    if (!path("SORTOUT") && !noutfils) fail("there is no SORTOUT and no OUTFIL", 0);
    for (k = 0; k < nnames; k++) if (!path(names[k])) fail("OUTFIL: which file is it? Say NAME=file for", names[k]);

    /* how long a record is: LENGTH, or that of a record that is made. 0: nobody knows */
    len = length;
    if (joining) {
        for (k = 0; k < 2; k++) {
            if (!sides[k].length) sides[k].length = length;
            if (type == 'F' && !sides[k].length) fail("LENGTH is missing", 0);
            for (j = 0; j < sides[k].nkeys; j++) check(&fields[sides[k].keys + j], sides[k].length, "JOINKEYS");
            if (sides[k].length > bufsize) bufsize = sides[k].length;
        }
        len = sizeof1(form, nform); made = 1;
    } else if (type == 'F' && !length) fail("RECORD TYPE=F needs LENGTH", 0);
    if (len > bufsize) bufsize = len;
    if (!length) { n = type == 'V' ? MAXREC : AUTO; if (n > bufsize) bufsize = n; }
    checkconds(0, mainconds, len, "INCLUDE or OMIT");
    if (ninrec) { if (type == 'V') rdw(inrec, "INREC"); len = made1 = sizeof1(inrec, ninrec); made = 1; if (len > bufsize) bufsize = len; }
    for (k = 0; k < nkeys; k++) check(&fields[keys + k], len, "SORT");
    for (k = 0; k < nsums; k++) check(&fields[sums + k], len, "SUM");
    if (noutrec) { if (type == 'V') rdw(outrec, "OUTREC"); len = sizeof1(outrec, noutrec); if (len > bufsize) bufsize = len; }
    for (k = 0; k < noutfils; k++) {
        checkconds(outfils[k].cond, outfils[k].conds, len, "OUTFIL");
        if (outfils[k].items) { word m = sizeof1(outfils[k].item, outfils[k].items); if (type == 'V') rdw(outfils[k].item, "OUTFIL"); if (m > bufsize) bufsize = m; }
    }
    if (reach > bufsize) bufsize = reach;
    klen = keylength(keys, nkeys);
    if (klen > MOSTKEY) fail("the keys are longer than 500 characters", 0);
    inbuf = room(bufsize);
    if (ninrec) madebuf = room(bufsize);
    if (noutrec) outbuf = room(bufsize);
    for (k = 0; k < noutfils; k++) if (outfils[k].items && !filbuf) filbuf = room(bufsize);
    key = room(klen); lastkey = room(klen);

    if (nnames > 3) block = 256;
    f.b = 0;
    if (joining) joinfiles();
    if (copying) {
        for (k = 0; k < ndds; k++) for (j = 0; j < ndds; j++) if ((strcmp(dds[k].name, "SORTIN") == 0 || (joining && (strcmp(dds[k].name, sides[0].dd) == 0 || strcmp(dds[k].name, sides[1].dd) == 0))) && strcmp(dds[k].path, dds[j].path) == 0) {
            if (strcmp(dds[j].name, "SORTOUT") == 0) fail("COPY: this file is read and written:", dds[j].path);
            for (n = 0; n < nnames; n++) if (strcmp(dds[j].name, names[n]) == 0) fail("COPY: this file is read and written:", dds[j].path);
        }
        outputs();
    } else sr_begin(klen, path("SORTWK"));
    if (joining) pairs();
    else for (k = 0; k < nins; k++) {
        openit(&f, in[k], "rb"); spool = 0;
        while (nselected < stop && read1(&f, inbuf, length, &made1)) take(inbuf, made1);
        close1(&f, 0);
    }
    if (!copying) { sr_end(); outputs(); sorted(); sr_done(); }
    if (sortout.f) close1(&sortout, 1);
    for (k = 0; k < nnames; k++) close1(&files[k], 1);
    fprintf(stderr, "dsort: %lu records in, %lu selected, %lu out", nin, nselected, nout);
    if (noutfils) fprintf(stderr, ", %lu to OUTFIL", noutfil);
    putc('\n', stderr);
    if (apart) fprintf(stderr, "dsort: SUM: %u sums do not fit in their fields: these records are not added\n", apart);
    return 0;
}
