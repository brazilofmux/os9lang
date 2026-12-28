/* c3: makes a program for crun from what c2 wrote.   c3 prog.o ... library prog
 *                                                    c3 -l library file.o ...   makes a library
 * c3 -p list prog.o ...: the list says which functions share a page of code. Each of its lines is "page"
 * and names; what it does not name goes where there is room. Names before the first "page" are of small native functions
 * that go into every page, so that native code reaches them by the short call.
 *
 * A library is ccL2 (ccM2: for a 6809), how many files are in it, how long its directory is, the length of each file (4 bytes), the directory,
 * the files. The directory has for each file which files it needs, itself included (a bit each), its names, and the names that
 * these files want from elsewhere; after both comes an empty one. So a file that is not needed is not looked at. Of the
 * others only what is used goes into the program, and only that is read, but for the indexes. c2.c says what is in such a file,
 * ../../pascal/tools/pasm.py what a program looks like; its link and main do the same, and
 * the result must be the same, byte for byte.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#ifdef OS9
#include <os9.h>
#ifndef NOFAR                   /* (pasm.py has none of its functions: tools/test.sh) */
#include <far.h>
#endif
#else
#define NOFAR
#endif

typedef unsigned char uchar;

#define E(name, what)
#define L(name)
#define X(n, message)
#define R(name, size) { name, size },
static struct { char *name; int size; } natives[] = {
#include "codes.h"
    { 0, 0 } };
#undef R
#undef X
#define R(name, size)
#define X(n, message) message "\n"
static char messages[] =
#include "codes.h"
    ;
#undef X
#undef E
#define X(n, message)
#define E(name, what) E_##name,
enum {
#include "codes.h"
    E_count };

#define DATA0 0x500             /* where the data is, in memory */
#define PAGE 7680
#define HEADER 22
#define PAGES 64
#define FILES 60
#define HASH 64

/* FAR: another number is meant; NATIVE: the engine's function, by a pointer to it; LOST: not found */
enum { NONE, FUNC, DATA, ROOM, FAR, NATIVE, LOST };

struct thing {
    uchar kind;
    uchar flag;                 /* 1: used, 2: there is a pointer to it, 8: in every page, 16: it uses floats, 32: native code */
    uchar page;
    uchar file;
    unsigned size;
    int nref, nlin;
    long where;                 /* in the file */
    int refs;                   /* what it needs: where in needs */
    unsigned addr;              /* in memory, or in the page. As long as that is not known: how many things it needs */
    unsigned pointer;           /* where its page and place are */
};

struct name {
    struct name *next;
    int number;                 /* of the thing with this name. 0: somebody asked for it, but nobody has it yet */
    unsigned hash;
    unsigned s;                 /* the name itself: in texts */
};

static struct file {
    FILE *f;
    char *name;
    long at, index;             /* where it is in f, and its index */
    int base;                   /* its numbers begin after this one */
    uchar islib;
    int src;                    /* its first source's place in srcs */
} files[FILES];
static int nfiles = 0;
#define SRCS 100                /* (their numbers and the messages' must fit in a byte) */
static char *srcs[SRCS];        /* the names of the program's source files, from 1 */
static int nsrc = 1;

static struct thing *things;
static int nthings = 0;
static int nneeds = 0;
/* outside of the 64K, in blocks of 8K: all names, those that are here and those that are asked for, and what each thing needs */
static struct space { int blocks[8]; unsigned used; } texts, needs;
static struct name *names[HASH];
static int *reloff, *relto;
static FILE *in, *out;
static struct want { char *s; int page, first; } *wants;   /* the list: the functions by pointer */
static int nwants = 0;
static int *order, norder = 0;  /* the functions as they are in the pages */
static unsigned pages[PAGES];
static int npages = 0;
static unsigned deepest = 0;     /* the largest frame */
static unsigned each = 0;       /* the size of what is in every page, at its beginning */

static void fail(char *msg, char *what)
{
    fprintf(stderr, "c3: %s", msg);
    if (what) fprintf(stderr, " %s", what);
    fprintf(stderr, "\n");
    exit(1);
}

static char *room(unsigned size)
{
    char *p = malloc(size);

    if (!p) fail("there is not enough memory", 0);
    memset(p, 0, size);
    return p;
}

#ifdef NOFAR
static char *memory[17];
static int faralloc(void) { static int n = 0; memory[++n] = room(8192); return n; }
static void farget(int b, unsigned at, void *to, int n) { memcpy(to, memory[b] + at, n); }
static void farput(int b, unsigned at, const void *from, int n) { memcpy(memory[b] + at, from, n); }
#endif

/* n bytes more in one: where. They are all in one block */
static unsigned farther(struct space *x, void *from, unsigned n)
{
    unsigned at = x->used;
    int *b;

    if ((at & 8191) + n > 8192) at = (at | 8191) + 1;
    if (at < x->used || at > 65535u - n) fail("the program is too large", 0);
    b = &x->blocks[at >> 13];
    if (!*b && !(*b = faralloc())) fail("there is not enough memory", 0);
    farput(*b, at & 8191, from, n);
    x->used = at + n;
    return at;
}

/* the name that is there */
static char *text(unsigned at)
{
    static char s[128];
    unsigned n = 8192 - (at & 8191);

    farget(texts.blocks[at >> 13], at & 8191, s, n < 128 ? n : 128);
    return s;
}

/* room for what is small and stays: malloc needs some for each piece. (Where an int has 32 bits, a pointer
 * must be at a multiple of 8) */
static char *keep(unsigned size)
{
    static char *next = 0;
    static unsigned left = 0;
    char *p;

    if (sizeof(int) > 2) size = (size + 7) & ~7u;
    if (size > left) {
        left = size > 500 ? size : 500;
        next = room(left);
    }
    p = next;
    next += size;
    left -= size;
    return p;
}

/* What is read: the last sectors stay here, as the same places are wanted more than once, and going to one that is here takes
 * no call of the system. The first is the one that is read now, from rp to rend */
#define SECTORS 6
static struct sector { FILE *f; long at; int n; uchar *b; } sectors[SECTORS];
static uchar *rp = 0, *rend = 0;
static FILE *nowin = 0;         /* the file that was read last, and where it is */
static long nowat = 0;

#ifdef OS9
/* Behind these are more, as a library is gone through several times: copies of what was read, in the memory that nobody has yet, from
 * its upper end down. Each sector has its one place there. If malloc wants the memory it is just taken: only the copies above _sbrk(0)
 * are there still */
#define STACK 1500              /* what we need below main */
static struct copy { FILE *f; unsigned at; int n; uchar b[256]; } *copies;      /* number k is copies[-k] */
static unsigned ncopies = 0;
char *_sbrk(int n);

static void nocopies(void)
{
    struct copy *c = copies;
    unsigned k;

    ncopies = ((unsigned)copies - (unsigned)_sbrk(0)) / sizeof(struct copy);
    for (k = ncopies; k; k--) (--c)->f = 0;
}

/* the place for sector at of a file, or 0 */
static struct copy *kept(unsigned at)
{
    struct copy *c;

    if (!ncopies) return 0;
    c = copies - 1 - at % ncopies;
    return (unsigned)c < (unsigned)_sbrk(0) ? 0 : c;
}
#endif

/* what f has at at, up to 256 bytes: how many */
static int fetch(FILE *f, long at, uchar *b)
{
    int n;
#ifdef OS9
    struct registers r;             /* fread would take each byte by itself */
    struct copy *c = kept((unsigned)(at >> 8));

    if (c && c->f == f && c->at == (unsigned)(at >> 8)) { memcpy(b, c->b, 256); return c->n; }
    if (nowin != f || nowat != at) {
        nowin = 0;
        r.rg_a = f->_path; r.rg_x = at >> 16; r.rg_u = (unsigned)at;
        if (_os9(I_SEEK, &r) < 0) return 0;
    }
    r.rg_a = f->_path; r.rg_x = (unsigned)b; r.rg_y = 256;
    n = _os9(I_READ, &r) < 0 ? 0 : r.rg_y;
    if (c) { c->f = f; c->at = at >> 8; c->n = n; memcpy(c->b, b, 256); }
#else
    if (nowin != f || nowat != at) fseek(f, at, SEEK_SET);
    n = fread(b, 1, 256, f);
#endif
    nowin = f;
    nowat = at + 256;
    return n;
}

/* that sector of f, to be read from its byte k */
static void sector(FILE *f, long at, int k)
{
    struct sector s;
    int i, j;

    for (i = 0; i < SECTORS - 1 && (sectors[i].f != f || sectors[i].at != at); i++) ;
    s = sectors[i];
    for (j = i; j > 0; j--) sectors[j] = sectors[j - 1];
    if (s.f != f || s.at != at) {
        if (!s.b) s.b = (uchar *)room(256);
        s.f = f;
        s.at = at;
        s.n = fetch(f, at, s.b);
    }
    sectors[0] = s;
    rp = s.b + k;
    rend = s.b + s.n;
    if (rp > rend) rp = rend;
}

static void go(FILE *f, long at)
{
    sector(f, at & ~255L, (int)at & 255);
}

/* files were closed: others may have their places */
static void forget(void)
{
    int k;

    for (k = 0; k < SECTORS; k++) sectors[k].f = 0;
#ifdef OS9
    nocopies();
#endif
    nowin = 0;
    rp = rend = 0;
}

static int nextsector(void)
{
    if (sectors[0].n == 256) sector(sectors[0].f, sectors[0].at + 256, 0);
    if (rp == rend) fail("a file ends too early", 0);
    return *rp++;
}

#define get() (rp < rend ? *rp++ : nextsector())

static int get2(void)
{
    int v;

    if (rp + 1 < rend) { rp += 2; return rp[-2] << 8 | rp[-1]; }
    v = get();

    return v << 8 | get();
}

static long get4(void)
{
    long v = (long)get2() << 16;

    return v | (unsigned)get2();
}

static void put2(unsigned v)
{
    putc(v >> 8 & 255, out);
    putc(v & 255, out);
}

static void put4(long v)
{
    put2((unsigned)(v >> 16) & 65535u);
    put2((unsigned)v & 65535u);
}

/* ------------------------------------------------------------------ names */
static unsigned asking;         /* the hash of the last one */
static struct name **find(char *s)
{
    unsigned h = 0;
    char *p;
    struct name **n;

    for (p = s; *p; p++) h = h * 5 + *p & 65535u;
    asking = h;
    for (n = &names[h & (HASH - 1)]; *n && ((*n)->hash != h || strcmp(text((*n)->s), s) != 0); n = &(*n)->next) ;
    return n;
}

static struct name *newname(char *s)
{
    struct name **n = find(s);

    if (!*n) {
        *n = (struct name *)keep(sizeof(struct name));
        (*n)->hash = asking;
        (*n)->s = farther(&texts, s, strlen(s) + 1);
    }
    return *n;
}

/* file number k's thing number is s */
static void publish(int k, int number, char *s)
{
    struct name *n = newname(s);

    if (n->number) {
        if (files[k].islib && files[k].f != files[things[n->number].file].f) return;        /* the program, or a library before this, has its own */
        fail("defined twice:", s);
    }
    n->number = number;
}

/* ------------------------------------------------------------------ the files */
/* What is not here: its kind is LOST at first, and refs the place of its name in texts */

static void gets0(char *s)
{
    while ((*s++ = get()) != 0) ;
}

/* the file that begins at place at of in: its index */
static void header(long at, char *name)
{
    go(in, at);
    if (get2() != ('c' << 8 | 'c') || get2() != ('O' << 8 | '1')) fail("this is not from c2:", name);
    go(in, get4() + at);
    get4(); get2();
}

/* from there to its names */
static void tonames(void)
{
    int c, i;
    char s[128];

    while (get2()) {
        c = get() & 15; get2();
        if (c == ROOM) continue;
        get4(); get4();
        for (i = get2(); i; i--) get2();
        if (c == FUNC) gets0(s);
    }
}

#define LIBS 8
static struct lib { FILE *f; char *name; } libs[LIBS];
static int nlibs = 0;
static char nine = 0;           /* for a 6809: c3 -l9 marks a library so, and what is linked with it is marked, too */

static void add(FILE *f, char *name, long at, int islib)
{
    if (nfiles == FILES) fail("too many files", 0);
    files[nfiles].f = f;
    files[nfiles].name = name;
    files[nfiles].at = at;
    files[nfiles++].islib = islib;
}

static void fromlib(struct lib *l)
{
    int k, i, count, take, size;
    long at;
    uchar set[(FILES + 7) / 8], one[(FILES + 7) / 8];
    char s[128];

    in = l->f;
    go(in, 4L);
    count = get2(); size = (count + 7) / 8;
    at = 8 + 4L * count + get2();
    memset(set, 0, sizeof set);
    go(in, 8 + 4L * count);
    for (k = 0; k < count; k++) {
        for (i = 0; i < size; i++) one[i] = get();
        for (take = 0; gets0(s), s[0]; ) if (!take && *find(s)) take = 1;
        if (take) for (i = 0; i < size; i++) set[i] |= one[i];
        while (gets0(s), s[0]) if (take) newname(s);
    }
    go(in, 8L);
    for (k = 0; k < count; k++) {
        if (set[k >> 3] & 1 << (k & 7)) add(in, l->name, at, 1);
        at += get4();
    }
}

/* Which files of the libraries are needed? The others' tables would only take room */
static void choose(void)
{
    int k, c;
    char s[128];

    newname("_start");
    for (k = 0; k < nfiles; k++) {
        in = files[k].f;
        header(0L, files[k].name); tonames();
        while ((c = get()) != 0) { get2(); gets0(s); if (c != 'P' && c != 'F') newname(s); }
    }
    for (k = 0; k < nlibs; k++) fromlib(&libs[k]);
}

/* room for what is in all the files */
static void tables(void)
{
    unsigned n = 1, d = 1;
    int k;

    for (k = 0; k < nfiles; k++) {
        in = files[k].f;
        go(in, files[k].at);
        if (get2() != ('c' << 8 | 'c') || get2() != ('O' << 8 | '1')) fail("this is not from c2:", files[k].name);
        go(in, files[k].index = get4() + files[k].at);
        n += get2(); d += get2();
    }
    if (sizeof(int) == 2 && (n > 65535u / sizeof(struct thing) || d > 32767)) fail("the program is too large", 0);
    things = (struct thing *)room(n * sizeof(struct thing));
}

#ifndef OS9
/* C3MAP=file: which function is where: page, place, size, name (for tools that look for the best places) */
static char **mapped = 0;
static int nmapped = 0;

static void mapname(int k, char *s)
{
    if (k >= nmapped) {
        mapped = (char **)realloc(mapped, (k + 1000) * sizeof(char *));
        while (nmapped < k + 1000) mapped[nmapped++] = 0;
    }
    mapped[k] = strcpy((char *)malloc(strlen(s) + 1), s);
}

static void map(void)
{
    FILE *f = fopen(getenv("C3MAP"), "w");
    int k;

    for (k = 0; k < norder; k++)
        fprintf(f, "%d %u %u %s\n", things[order[k]].page, things[order[k]].addr, things[order[k]].size, mapped[order[k]] ? mapped[order[k]] : "?");
    fclose(f);
}
#endif

static void readindex(int k)
{
    struct thing *t;
    int c, i, base = nthings;
    char s[128];

    in = files[k].f;
    files[k].base = base;
    go(in, files[k].index);
    nthings += get2(); get4();
    while ((c = get2()) != 0) {
        t = things + base + c;
        t->file = k;
        t->kind = get();
        t->flag = t->kind & 48;
        t->kind &= 15;
        t->size = get2();
        if (t->kind == ROOM) continue;
        t->nref = get2();
        t->nlin = get2();
        t->where = get4() + files[k].at;
        t->addr = get2();
        t->refs = nneeds;
        for (i = t->addr; i; i--) { int n = base + get2(); farther(&needs, &n, sizeof n); nneeds++; }
        if (t->kind != FUNC) continue;
        for (i = 0; (s[i] = get()) != 0; i++) ;
#ifndef OS9
        if (getenv("C3MAP")) mapname(t - things, s);
#endif
        for (i = 0; i < nwants; i++) if (strcmp(wants[i].s, s) == 0) {
            c = t - things;                     /* after others of this name */
            if (!wants[i].first) wants[i].first = c;
            else {
                i = wants[i].first;
                while (things[i].pointer) i = things[i].pointer;
                things[i].pointer = c;
            }
            break;
        }
    }
    while ((c = get()) != 0) {
        i = base + get2();
        t = things + i;
        for (i = 0; (s[i] = get()) != 0; i++) ;
        if (c == 'F') {
            if (files[k].islib || nsrc == SRCS || !*s) continue;      /* (p7 gives no name) */
            if (t == things + base) files[k].src = nsrc;
            srcs[nsrc++] = strcpy(keep(i + 1), s);
            continue;
        }
        i = t - things;
        if (c == 'P') { publish(k, i, s); continue; }
        t->kind = LOST;
        t->file = k;
        t->size = c;
        t->refs = (int)farther(&texts, s, strlen(s) + 1);
    }
}

static void openfile(char *name)
{
    int k;

    in = fopen(name, "rb");
    if (!in) fail("cannot open", name);
    go(in, 0L);
    k = get2() == ('c' << 8 | 'c') ? get2() : 0;
    if (k == ('O' << 8 | '1')) { add(in, name, 0L, 0); return; }
    if (k == ('M' << 8 | '2')) { nine = 1; k = 'L' << 8 | '2'; }
    if (k == ('L' << 8 | '1')) fail("this library is of an older c3:", name);
    if (k != ('L' << 8 | '2')) fail("this is not from c2:", name);
    if (nlibs == LIBS) fail("too many files", 0);
    libs[nlibs].f = in;
    libs[nlibs++].name = name;
}

/* ------------------------------------------------------------------ what is used */
static int final(int n)
{
    while (things[n].kind == FAR) n = things[n].refs;
    return n;
}

/* where the names that are not here are */
static void resolve(void)
{
    struct thing *t;
    struct name *n;
    char *s, name[128];
    int k;

    for (t = things; t <= things + nthings; t++) {
        if (t->kind != LOST) continue;
        s = text(t->refs);
        strcpy(name, s); s = name;
        if (t->size == 'X') {
            for (k = 0; natives[k].name && strcmp(natives[k].name, s) != 0; k++) ;
            if (natives[k].name) { t->kind = NATIVE; t->refs = k; t->addr = 0; t->nlin = 1; t->size = 6 + natives[k].size - natives[k].size / 4; continue; }
        }
        n = *find(s);
        if (!n || !n->number) continue;
        if ((things[n->number].kind == FUNC) != (t->size == 'X')) fail("in one file a function, in another a variable:", s);
        t->kind = FAR;
        t->refs = n->number;
    }
}

static int number(char *s)
{
    struct name *n = *find(s);

    return n ? n->number : 0;
}

static int floats = 0;          /* the program uses them: it needs crunlib */

/* what is used, but not looked at yet: a list, and if there is no room in it a flag, 64 */
#define LIST 200
static int *list, count = 0, missed = 0;

static void wanting(int n)
{
    things[n].flag |= 1;
    if (count < LIST) list[count++] = n; else { things[n].flag |= 64; missed = 1; }
}

static void use(int n)
{
    int k, wait = 0;
    int print = number("_fltout"), scan = number("_fltin"), none = number("_noflt");
    struct thing *t;

    list = (int *)room(LIST * sizeof(int));
    wanting(n);
    while (count) {
        t = things + list[--count];
        if (t->flag & 16) floats = 1;
        for (k = 0; k < t->addr; k++) {
            unsigned at = (t->refs + k) * sizeof n;

            farget(needs.blocks[at >> 13], at & 8191, &n, sizeof n);
            n = final(n);
            if (things[n].flag & 1) continue;
            if (things[n].kind == LOST) fail("not defined:", text(things[n].refs));
            if (n == print) { wait |= 1; continue; }            /* only if there are floats */
            if (n == scan) { wait |= 2; continue; }
            wanting(n);
        }
        if (!count && missed) for (missed = 0, k = 1; k <= nthings; k++) if (things[k].flag & 64) { things[k].flag &= ~64; wanting(k); }
        if (count || !wait) continue;
        for (k = 1; k < 3; k++) {
            if (!(wait & k)) continue;
            n = k == 1 ? print : scan;
            if (!floats) { things[n].kind = FAR; things[n].refs = none; n = none; }
            if (things[n].flag & 1) continue;
            wanting(n);
        }
        wait = 0;
        if (floats) print = scan = 0;
    }
    free(list);
}

/* where size bytes go: in page want, if they fit there, or the first that has room */
static unsigned place(unsigned size, uchar *page, int want)
{
    int k = want;

    if (want < 0 || (want < npages && pages[want] + size > PAGE))
        for (k = 0; k < npages && pages[k] + size > PAGE; k++) ;
    while (k >= npages) {
        if (npages == PAGES) fail("the program is too large", 0);
        pages[npages++] = each;
    }
    if (pages[k] + size > PAGE) fail("a function does not fit in a page beside those that are in every page", 0);
    *page = k;
    pages[k] += size;
    return pages[k] - size;
}

/* --------------------------------------------------------------- writing */
/* function t, or the engine's */
static void placefunc(int n, int want)
{
    struct thing *t = things + n;

    t->addr = place(t->size, &t->page, want);
    order[norder++] = n;
}

static void readlist(char *name)
{
    int c, k = 0, page = -1, max = 0;
    char s[128];

    in = fopen(name, "r");
    if (!in) fail("cannot open", name);
    while ((c = getc(in)) != EOF) if (c == ' ') max++;
    rewind(in);
    wants = (struct want *)room((max + 1) * sizeof(struct want));
    do {
        c = getc(in);
        if (c != ' ' && c != '\n' && c != EOF) { if (k < 127) s[k++] = c; continue; }
        s[k] = 0;
        if (k && strcmp(s, "page") == 0) page++;
        else if (k && nwants < max) {
            wants[nwants].s = strcpy(keep(k + 1), s);
            wants[nwants++].page = page;
        }
        k = 0;
    } while (c != EOF);
    fclose(in);
}

static void putfar(struct thing *t)
{
    putc(t->page, out);
    put2(t->addr);
}

/* function or variable t, with the addresses in it */
static void copy(struct thing *t)
{
    int k, n, v, w, base = files[t->file].base;
    unsigned at = 0, next;

    in = files[t->file].f;
    if (t->nref) {
        go(in, t->where + t->size);
        for (k = 0; k < t->nref; k++) { reloff[k] = get2(); relto[k] = final(base + get2()); }
    }
    go(in, t->where);
    if (t->kind == FUNC) {
        next = get2();
        if (next > deepest) deepest = next;
        go(in, t->where);
    }
    for (k = 0; k <= t->nref; k++) {
        next = k < t->nref ? reloff[k] & (t->kind == FUNC ? 0x3fff : 0x7fff) : t->size;
        while (at < next) {
            if (rp == rend) { nextsector(); rp--; }
            n = rend - rp;
            if (n > next - at) n = next - at;
            fwrite(rp, 1, n, out);
            rp += n;
            at += n;
        }
        if (k == t->nref) break;
        v = relto[k];
        if (t->kind == FUNC && (reloff[k] & 0x4000)) {          /* native code calls: jsr <, page, place */
            n = get(); w = get();
            get(); get2();
            if ((things[v].flag & 32) && ((things[v].flag & 8) || (things[v].page == t->page && !(t->flag & 8)))) {   /* or pshs d, lbsr */
                put2(0x3406); putc(0x17, out);
                put2(things[v].addr + 5 - (t->addr + at + 5));
            } else { putc(n, out); putc(w, out); putfar(&things[v]); }
            at += 5;
        } else if (reloff[k] & 0x8000u) { get2(); put2(things[v].pointer); at += 2; }
        else if (things[v].kind == FUNC) { get(); get2(); putfar(&things[v]); at += 3; }
        else { w = get2(); put2(w + things[v].addr & 65535u); at += 2; }
    }
}

/* the function for a pointer to one of the engine's */
static void stub(int n)
{
    int k;

    put2(0);
    for (k = natives[n].size - 2; k > 0; k -= 4) { putc(2 * E_ldl2, out); putc(6 + k, out); putc(4 + k, out); }
    if (k == 0) { putc(2 * E_ldl, out); putc(6, out); }
    putc(2 * E_rt, out); putc(n, out); putc(natives[n].size, out);
    putc(2 * E_retf, out);
}

/* whose name is s? The names of all files are a text: a 'P' before those that they have, another before those that they ask for */
static int whose(char *text, char *s)
{
    int k = 0;

    for (; *text != 'E'; text += strlen(text) + 1) {
        if (*text == 'N') k++;
        else if (*text == 'P' && strcmp(text + 1, s) == 0) return k;
    }
    return -1;
}

#ifdef OS9
#define TEXT 9000
#else
#define TEXT 60000
#endif

static void library(char *name, char **argv, int argc)
{
    int k, m, c, i, more, size = (argc + 7) / 8;
    char *text = room(TEXT), *p = text, *q;
    uchar *sets = (uchar *)room(argc * size + 1), *a, *b;
    unsigned dir = 0;

    if (argc > FILES) fail("too many files", 0);
    for (k = 0; k < argc; k++) {
        in = fopen(argv[k], "rb");
        if (!in) fail("cannot open", argv[k]);
        header(0L, argv[k]); tonames();
        while ((c = get()) != 0) {
            get2();
            if (p - text > TEXT - 140) fail("the library is too large", 0);
            *p = c; gets0(p + 1);
            if (c != 'F') p += strlen(p) + 1;
        }
        fclose(in);
        forget();
        *p++ = 'N'; *p++ = 0;
    }
    *p = 'E';
    for (k = 0, p = text; k < argc; k++, p += 2) {      /* whom each needs, */
        sets[k * size + (k >> 3)] |= 1 << (k & 7);
        for (; *p != 'N'; p += strlen(p) + 1) {
            if (*p == 'P') continue;
            m = whose(text, p + 1);
            if (m < 0) *p = 'O';
            else sets[k * size + (m >> 3)] |= 1 << (m & 7);
        }
    }
    do {                        /* and whom those need */
        more = 0;
        for (k = 0; k < argc; k++) for (m = 0; m < argc; m++) {
            a = sets + k * size; b = sets + m * size;
            if (a[m >> 3] & 1 << (m & 7)) for (i = 0; i < size; i++) if (b[i] & ~a[i]) { a[i] |= b[i]; more = 1; }
        }
    } while (more);
    out = fopen(name, "wb");
    if (!out) fail("cannot write", name);
    fwrite(nine ? "ccM2" : "ccL2", 1, 4, out);
    put2(argc); put2(0);
    for (k = 0; k < argc; k++) {
        in = fopen(argv[k], "rb");
        fseek(in, 0L, SEEK_END);
        put4(ftell(in));
        fclose(in);
    }
    for (k = 0, p = text; k < argc; k++, p += 2) {
        a = sets + k * size;
        fwrite(a, 1, size, out);
        for (; *p != 'N'; p += strlen(p) + 1) if (*p == 'P') fwrite(p + 1, 1, strlen(p), out);
        putc(0, out);
        for (m = 0, q = text; m < argc; m++, q += 2)
            for (; *q != 'N'; q += strlen(q) + 1) if (*q == 'O' && a[m >> 3] & 1 << (m & 7)) fwrite(q + 1, 1, strlen(q), out);
        putc(0, out);
    }
    dir = (unsigned)(ftell(out) - 8 - 4L * argc);
    for (k = 0; k < argc; k++) {
        in = fopen(argv[k], "rb");
        while ((c = getc(in)) != EOF) putc(c, out);
        fclose(in);
    }
    fseek(out, 6L, SEEK_SET);
    put2(dir);
    if (fclose(out)) fail("cannot write", name);
}

int main(int argc, char *argv[])
{
    struct thing *t, *end;
    struct name *n;
    unsigned addr, data, mainat, mem, vars;
    uchar mainpage;
    int *used, *u;              /* the numbers of what is used, then 0 */
    int k, m, p, lines = 0, src = 0, f;
    unsigned v, w;
    long codelen;

#ifdef OS9
    copies = (struct copy *)((unsigned)&t - STACK);
    nocopies();
#endif
    if (argc > 3 && strcmp(argv[1], "-l9") == 0) { nine = 1; argv[1] = "-l"; }
    if (argc > 3 && strcmp(argv[1], "-l") == 0) { library(argv[2], argv + 3, argc - 3); return 0; }
    if (argc > 4 && strcmp(argv[1], "-p") == 0) { readlist(argv[2]); argv += 2; argc -= 2; }
    if (argc < 3) { fprintf(stderr, "Usage: c3 [-p list] prog.o ... library prog, or c3 -l library file.o ...\n"); return 1; }
    for (k = 1; k < argc - 1; k++) openfile(argv[k]);
    choose();
    tables();
    for (k = 0; k < nfiles; k++) readindex(k);
    end = things + nthings + 1;
    resolve();
    n = *find("main");
    if (!n || !n->number) fail("not defined:", "main");
    n = *find("_start");
    if (!n || !n->number) fail("not defined:", "_start");
    use(n->number);
    for (k = 1, t = things; t < end; t++) if (t->flag & 1) k++;
    used = u = (int *)room(k * sizeof(int));
    for (t = things; t < end; t++) if (t->flag & 1) *u++ = t - things;
#define USED (u = used; *u && (t = things + *u, 1); u++)
    k = 1;
    for USED if (t->nref > k) k = t->nref;
    reloff = (int *)room(k * sizeof(int));
    relto = (int *)room(k * sizeof(int));

    /* where all goes */
    order = (int *)room((nthings + 1) * sizeof(int));
    for (k = 0; k < nwants && wants[k].page < 0; k++) {
        p = wants[k].first;
        if (!p || !(things[p].flag & 1)) continue;
        things[p].addr = each; things[p].page = 0; things[p].flag |= 12;
        each += things[p].size;
        order[norder++] = p;
    }
    for (k = 0; k < nwants; k++)
        for (p = wants[k].first; p; p = things[p].pointer) if ((things[p].flag & 5) == 1) { placefunc(p, wants[k].page); things[p].flag |= 4; }
    for USED {
        if (t->kind != FUNC && t->kind != NATIVE) continue;
        if (!(t->flag & 4)) placefunc(t - things, -1);
    }
    mainat = place(7, &mainpage, -1);
    addr = DATA0;
    for USED if (t->kind == DATA) { t->addr = addr; addr += t->size; if (addr > 0xe000u) fail("the variables are too large", 0); }
    /* pointers to functions: only c2 knows which there are, in the references */
    for USED {
        if ((t->kind != FUNC && t->kind != DATA) || !t->nref) continue;
        in = files[t->file].f;
        go(in, t->where + t->size);
        for (k = 0; k < t->nref; k++) {
            p = get2();
            mem = get2();
            if (p & 0x8000u) things[final(files[t->file].base + mem)].flag |= 2;
        }
    }
    for USED if (t->flag & 2) { t->pointer = addr; addr += 3; }
    data = addr - DATA0;
    for USED
        if (t->kind == ROOM) {
            t->addr = addr;
            if (t->size > 0xe000u - addr) fail("the variables are too large", 0);
            addr += t->size;
        }

    out = fopen(argv[argc - 1], "wb");
    if (!out) fail("cannot write", argv[argc - 1]);
#ifndef OS9
    if (getenv("C3MAP")) map();
#endif
    codelen = (long)(npages - 1) * PAGE + pages[npages - 1];
    fwrite(nine ? "cc95" : "ccP5", 1, 4, out);       /* the 5 is FVER of ../engine/defs.asm */
    put2(DATA0); put2(data); put2(addr);
    putc(npages | (floats ? 128 : 0), out); putc(mainpage, out); put2(mainat);
    put4(HEADER + data + codelen);
    put2(0);                    /* later: the lines */
    put2(0);                    /* and the memory */
    vars = addr;
    for USED if (t->kind == DATA) copy(t);
    for USED if (t->flag & 2) putfar(t);
    for (p = 0; p < npages; p++) {
        for (k = 0; k < norder; k++) {
            t = things + order[k];
            if (t->page != p && !(t->flag & 8)) continue;
            if (t->kind == FUNC) copy(t);
            else stub(t->refs);
        }
        if (mainpage == p) { put2(0); putc(2 * E_call, out); putfar(&things[n->number]); putc(0, out); }
        if (p < npages - 1) for (addr = pages[p]; addr < PAGE; addr++) putc(0, out);
    }
    /* the lines, for errors; what is the library's has none */
    for (p = 0; p < npages; p++) {
        for (m = 0; m < norder; m++) {
            t = things + order[m];
            if (t->page != p && !(t->flag & 8)) continue;
            if (t->kind == NATIVE || files[t->file].islib) { putc(p, out); put2(t->addr + 2); put2(0); lines++; continue; }
            in = files[t->file].f;
            go(in, t->where + t->size + 4L * t->nref);
            f = files[t->file].src;
            for (k = 0; k < t->nlin; k++) {
                v = get2(); w = get2();
                if (k == 0) {
                    if (w & 0x8000u) { if (f) f += w & 127; if (f >= nsrc) f = 0; }
                    if (f != src) { putc(p, out); put2(t->addr); put2(0x8000u | f); lines++; src = f; }
                    if (w & 0x8000u) continue;
                }
                putc(p, out); put2(t->addr + v); put2(w); lines++;
            }
        }
        if (mainpage == p) { putc(p, out); put2(mainat + 2); put2(0); lines++; }
    }
    for (k = 0; messages[k]; k++) putc(messages[k] == '\n' ? 13 : messages[k], out);
    for (k = 1; k < nsrc; k++) { fprintf(out, "%.80s ", srcs[k]); putc(0, out); putc(13, out); }
    fseek(out, 18L, SEEK_SET);
    put2(lines);
    /* the memory: with the largest frame, but more than MEMBIG (../../engine/defs.asm) takes a window away */
    mem = vars + 3072;
    if (deepest > 256 && mem < 0xa000u) mem = deepest > 0xa000u - mem ? 0xa000u : mem + deepest;
    put2(mem);
    if (fclose(out)) fail("cannot write", argv[argc - 1]);
    return 0;
}
