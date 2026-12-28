/* Indexes: .ndx files as dBASE III has them, a tree in pages of 512 bytes.
 * Page 0: the root's number, how many pages there are, then how long a key is, how many fit, if it is a number, how long an entry is, if
 * keys are unique, and the expression. A page: how many keys, 4 bytes; then entries: the page below, or 0; the record, or 0; the key. In a page
 * that is not a leaf the key is the last one below, or one behind it, and there is one more page below without a key. Numbers have the low byte first */
/* (TREE: only what COBOL's tables need, see ../../cobol/lib/table.c: the tree, not what works a key out) */
#include "xb.h"
#include "codes.h"
#include "table.h"
#include "ndx.h"

static char pg[512];                    /* the page that was used last */
static struct ndx *px = 0;              /* and whose it is */
static i32 pno;
#define COUNT (pg[0] & 255)
#define ENTRY(i) (pg + 4 + (i) * x->size)

#ifdef OS9
static i32 get4(char *s)
{
    union { i32 l; char c[4]; } u;
    u.c[0] = s[3]; u.c[1] = s[2]; u.c[2] = s[1]; u.c[3] = s[0];
    return u.l;
}
static void set4(char *s, i32 n)
{
    union { i32 l; char c[4]; } u;
    u.l = n;
    s[3] = u.c[0]; s[2] = u.c[1]; s[1] = u.c[2]; s[0] = u.c[3];
}
#else
static i32 get4(char *s) { return (s[0] & 255) | (s[1] & 255) << 8 | (s[2] & 255) << 16 | (i32)((unsigned)(s[3] & 255) << 24); }
static void set4(char *s, i32 n) { s[0] = n; s[1] = n >> 8; s[2] = n >> 16; s[3] = n >> 24; }
#endif

static void page(struct ndx *x, i32 no)
{
    if (px == x && pno == no) return;
    px = 0;
    if (no < 1 || no >= x->pages) error(E_DAMAGED);
    diskread(x->file, no << 9, pg, 512);
    if (COUNT > x->most) error(E_DAMAGED);
    px = x; pno = no;
}
static void putpage(struct ndx *x) { diskwrite(x->file, pno << 9, pg, 512); }

static i32 newpage(struct ndx *x)
{
    i32 no = x->unused;
    char b[4];

    x->changed = 1;
    if (!no) return x->pages++;
    diskread(x->file, (no << 9) + 4, b, 4);
    x->unused = get4(b);
    return no;
}
static void freepage(struct ndx *x, i32 no)
{
    char b[4];

    set4(b, x->unused);
    diskwrite(x->file, (no << 9) + 4, b, 4);
    x->unused = no; x->changed = 1;
    if (px == x && pno == no) px = 0;
}

/* ---------------------------------------------------------------- keys */
/* A number: a double, the high byte first, turned so that memcmp says which one is less. The file has them the other way round */
void double8(double d, char *to)
{
    char *s = (char *)&d;
    int k;

    if (d == 0.0) d = 0.0;              /* (no -0) */
#ifdef OS9
    memcpy(to, s, 8);
#else
    for (k = 0; k < 8; k++) to[k] = s[7 - k];
#endif
    if (*to & 0x80) for (k = 0; k < 8; k++) to[k] = ~to[k]; else *to |= 0x80;
}

#ifndef TREE
void number8(struct value *v, char *to) { double8(v->t == 'D' ? (double)v->u.l : real(v), to); }
#endif

/* as it is in the file */
static void turned(struct ndx *x, char *key, char *to)
{
    int k, m;

    if (x->type == 'C' || x->type == 'L') { memcpy(to, key, x->len); return; }
    m = *key & 0x80 ? 0 : 255;
    for (k = 0; k < 8; k++) to[7 - k] = key[k] ^ m;
    if (!m) to[7] ^= 0x80;
}

/* key against one in the file: <0, 0, >0 */
static int against(struct ndx *x, char *key, char *e, int n)
{
    int k, m, d;

    if (x->type == 'C' || x->type == 'L') return memcmp(key, e, n);
    m = e[7] & 0x80 ? 255 : 0;
    d = (key[0] & 255) - ((e[7] ^ (m ? m : 0x80)) & 255);
    for (k = 1; !d && k < 8; k++) d = (key[k] & 255) - ((e[7 - k] ^ m) & 255);
    return d;
}

#ifndef TREE
/* the key for that value */
void keyvalue(struct ndx *x, struct value *v, char *to)
{
    struct value d;
    int n;

    if (NUMERIC(v) ? x->type != 'N' : v->t != x->type) error(E_TYPE);
    if (v->t == 'C') {
        n = v->len < x->len ? v->len : x->len;
        memcpy(to, v->u.s, n);
        if (n < x->len) memset(to + n, ' ', x->len - n);
    } else if (v->t == 'L') *to = v->u.l ? 'T' : 'F';
    else if (v->t == 'D' && !v->u.l) { d.t = 'F'; d.u.d = 1e100; number8(&d, to); }     /* empty: the last one, as in dBASE's indexes (but not in SORT) */
    else number8(v, to);
}
void keyof(struct area *a, struct ndx *x, char *to)
{
    if (x->from) { load(a); memcpy(to, a->buf + x->from, x->len); }
    else keyvalue(x, runkept(a, x->key), to);
}
#endif

/* ---------------------------------------------------------------- going through the tree */
/* from the page at depth d - 1 down on its left side, or on its right one. d 0: from the root */
static void down(struct ndx *x, int d, int last)
{
    i32 no = d ? get4(ENTRY(x->slot[d - 1])) : x->root;

    for (;; d++) {
        if (d == LEVELS) error(E_DAMAGED);
        page(x, no);
        x->page[d] = no; x->slot[d] = last ? COUNT : 0;
        no = get4(ENTRY(x->slot[d]));
        if (!get4(ENTRY(0))) break;
    }
    if (last && COUNT) x->slot[d]--;
    x->depth = d + 1; x->between = 0;
}

/* to the leaf where the key is, or would be; after: behind those that are the same */
static void descend(struct ndx *x, char *key, int n, int after)
{
    int d, lo, hi, m, c;
    i32 no = x->root;

    x->at = 0;
    for (d = 0; ; d++) {
        if (d == LEVELS) error(E_DAMAGED);
        page(x, no);
        x->page[d] = no;
        for (lo = 0, hi = COUNT; lo < hi; ) {
            m = (lo + hi) >> 1;
            c = against(x, key, ENTRY(m) + 8, n);
            if (c > 0 || (after && !c)) lo = m + 1; else hi = m;
        }
        x->slot[d] = lo;
        if (!get4(ENTRY(0))) break;
        no = get4(ENTRY(lo));
    }
    x->depth = d + 1; x->between = 0;
}

/* to the leaf before or behind this one */
static int aside(struct ndx *x, int by)
{
    int d;

    for (d = x->depth - 1; d-- > 0; ) {
        page(x, x->page[d]);
        if (by > 0 ? x->slot[d] < COUNT : x->slot[d] > 0) { x->slot[d] += by; down(x, d + 1, by < 0); return 1; }
    }
    return 0;
}

static i32 there(struct ndx *x)
{
    int d = x->depth - 1;

    page(x, x->page[d]);
    if (x->slot[d] < COUNT || (aside(x, 1) && COUNT)) return x->at = get4(ENTRY(x->slot[x->depth - 1]) + 4);
    return x->at = 0;
}

i32 treeend(struct ndx *x, int last) { down(x, 0, last); return x->at = COUNT ? get4(ENTRY(x->slot[x->depth - 1]) + 4) : 0L; }

i32 treestep(struct ndx *x, int by)
{
    int d = x->depth - 1;

    if (by > 0) {
        if (x->between) x->between = 0; else x->slot[d]++;
        return there(x);
    }
    x->between = 0;
    if (x->slot[d]) { x->slot[d]--; return there(x); }
    if (!aside(x, -1)) return x->at = 0;
    return there(x);
}

i32 treeseek(struct ndx *x, char *key, int n, int after) { descend(x, key, n, after); return there(x); }
int treesame(struct ndx *x, char *key, int n) { page(x, x->page[x->depth - 1]); return !against(x, key, ENTRY(x->slot[x->depth - 1]) + 8, n); }

/* the entry of that record. If there is none, the place is between two */
void treefind(struct ndx *x, char *key, i32 rec)
{
    i32 r;

    for (r = treeseek(x, key, x->len, 0); r; r = treestep(x, 1)) {
        if (!treesame(x, key, x->len)) break;
        if (r == rec) return;
    }
    descend(x, key, x->len, 1);
    x->between = 1; x->at = rec;
}

/* ---------------------------------------------------------------- changing it */
/* a new entry at slot s of the page that is there: it has room */
static void put1(struct ndx *x, int s, i32 below, i32 rec, char *key)
{
    char *e = ENTRY(s);

    memmove(e + x->size, e, (COUNT - s) * x->size + 4);
    set4(e, below); set4(e + 4, rec); memcpy(e + 8, key, x->len);
    pg[0]++;
    putpage(x);
}

static void putin(struct ndx *x, int d, i32 below, i32 rec, char *key)
{
    char up[KEY], b[4];
    int s = x->slot[d], n, m, leaf, right;
    i32 no = x->page[d], other;

    page(x, no);
    n = COUNT;
    if (n < x->most) { put1(x, s, below, rec, key); return; }
    /* it is full: what is behind m goes to a new page. What comes in order leaves full pages */
    leaf = !get4(ENTRY(0));
    m = leaf ? s == n ? n : (n + 1) / 2 : s == n ? n - 1 : n / 2;
    right = m + !leaf;
    other = newpage(x);                 /* (pg stays as it is) */
    diskwrite(x->file, other << 9, pg, 512);
    if (right <= n) diskwrite(x->file, (other << 9) + 4, ENTRY(right), (n - right) * x->size + 4);
    set4(b, (i32)(n - right)); diskwrite(x->file, other << 9, b, 4);
    if (leaf) set4(ENTRY(m), 0L); else memcpy(up, ENTRY(m) + 8, x->len);
    pg[0] = m;
    putpage(x);
    if (leaf ? s <= m && m < n : s <= m) put1(x, s, below, rec, key);
    else { page(x, other); put1(x, s - right, below, rec, key); }
    if (leaf) { page(x, no); memcpy(up, ENTRY(COUNT - 1) + 8, x->len); }
    if (d) {
        page(x, x->page[d - 1]);
        set4(ENTRY(x->slot[d - 1]), other); putpage(x);
        putin(x, d - 1, no, 0L, up);
        return;
    }
    x->root = newpage(x);
    px = 0; memset(pg, 0, 512);
    pg[0] = 1; set4(ENTRY(0), no); memcpy(ENTRY(0) + 8, up, x->len); set4(ENTRY(1), other);
    px = x; pno = x->root; putpage(x);
}

void treeinsert(struct ndx *x, char *key, i32 rec)
{
    char k[KEY];

    x->changed = 1;
    if (x->unique && treeseek(x, key, x->len, 0) && treesame(x, key, x->len)) { x->at = 0; return; }
    descend(x, key, x->len, 1);
    turned(x, key, k);
    putin(x, x->depth - 1, 0L, rec, k);
    x->at = 0;
}

static void repair(struct ndx *x, int d);

/* the page below slot[d] is not there any more */
static void drop(struct ndx *x, int d)
{
    char *e;
    i32 no = x->page[d];

    page(x, no);
    e = ENTRY(x->slot[d]);
    if (x->slot[d] < COUNT) memmove(e, e + x->size, (COUNT - x->slot[d] - 1) * x->size + 4);
    pg[0]--;
    putpage(x);
    if (COUNT) return;
    if (d) repair(x, d);
    else { x->root = get4(ENTRY(0)); freepage(x, no); }
}

/* the page at depth d has one below it and no key: the one beside it takes it, or gives one */
static void repair(struct ndx *x, int d)
{
    char up[KEY], up2[KEY];
    int q = x->slot[d - 1], left = q > 0, n;
    i32 no = x->page[d], below, beside, given;

    page(x, no); below = get4(ENTRY(0));
    page(x, x->page[d - 1]);
    beside = get4(ENTRY(left ? q - 1 : 1));
    memcpy(up, ENTRY(left ? q - 1 : 0) + 8, x->len);
    page(x, beside); n = COUNT;
    if (n < x->most) {
        if (left) {
            set4(ENTRY(n) + 4, 0L); memcpy(ENTRY(n) + 8, up, x->len);
            set4(ENTRY(n + 1), below);
            pg[0]++; putpage(x);
            page(x, x->page[d - 1]); set4(ENTRY(q), beside); putpage(x);
            x->slot[d - 1] = q - 1;
        } else put1(x, 0, below, 0L, up);
        freepage(x, no);
        drop(x, d - 1);
        return;
    }
    if (left) { given = get4(ENTRY(n)); memcpy(up2, ENTRY(n - 1) + 8, x->len); }
    else { given = get4(ENTRY(0)); memcpy(up2, ENTRY(0) + 8, x->len); memmove(ENTRY(0), ENTRY(1), (n - 1) * x->size + 4); }
    pg[0]--; putpage(x);
    page(x, no);
    set4(ENTRY(0), left ? given : below); set4(ENTRY(0) + 4, 0L); memcpy(ENTRY(0) + 8, up, x->len); set4(ENTRY(1), left ? below : given);
    pg[0] = 1; putpage(x);
    page(x, x->page[d - 1]); memcpy(ENTRY(left ? q - 1 : 0) + 8, up2, x->len); putpage(x);
}

void treeremove(struct ndx *x, char *key, i32 rec)
{
    int d;
    char *e;

    treefind(x, key, rec);
    x->at = 0;
    if (x->between) return;             /* (one that is not unique, or the index is not up to date) */
    x->changed = 1;
    d = x->depth - 1;
    page(x, x->page[d]);
    e = ENTRY(x->slot[d]);
    memmove(e, e + x->size, (COUNT - x->slot[d] - 1) * x->size + 4);
    pg[0]--;
    putpage(x);
    if (COUNT || !d) return;
    freepage(x, x->page[d]);
    drop(x, d - 1);
}

/* another process changed it */
void indexfresh(struct ndx *x)
{
    char b[8];

    if (px == x) px = 0;
    x->at = 0; x->changed = 0;
    diskread(x->file, 0L, b, 8);
    x->root = get4(b); x->pages = get4(b + 4);
}

#ifndef TREE
/* ---------------------------------------------------------------- making it */
static struct { i32 no; int n; } level[LEVELS];         /* where each one ends, while it is made */
static int levels;

static void begin1(struct ndx *x, int d)
{
    if (d == LEVELS) error(E_KEY);
    level[d].no = newpage(x); level[d].n = 0;
    px = 0; memset(pg, 0, 512);
    if (d) diskwrite(x->file, level[d].no << 9, pg, 512);
}

/* page below is complete, and key is its last one. pg is free */
static void above(struct ndx *x, int d, i32 below, char *key)
{
    char b[8 + KEY];
    i32 no;

    if (d >= levels) { begin1(x, d); levels = d + 1; }
    no = level[d].no;
    set4(b, below); set4(b + 4, 0L); memcpy(b + 8, key, x->len);
    if (level[d].n == x->most - x->most / 8) {
        diskwrite(x->file, (no << 9) + 4 + level[d].n * x->size, b, 4);
        begin1(x, d);
        above(x, d + 1, no, key);
        return;
    }
    diskwrite(x->file, (no << 9) + 4 + level[d].n * x->size, b, 8 + x->len);
    set4(b, (i32)++level[d].n); diskwrite(x->file, no << 9, b, 4);
}

/* all of it from the records */
void indexbuild(struct area *a, struct ndx *x)
{
    char k[KEY], was[KEY];
    struct value *v;
    i32 n, rec;
    int most = 0, m, d, begun = 0;

    keep(a);
    px = 0;
again:
    x->size = (x->len + 11) & ~3;
    x->most = 504 / x->size;
    x->at = 0; x->pages = 1; x->unused = 0; x->root = 0; x->changed = 1;
    disktrim(x->file, 512L);
    sortbegin(x->len);
    for (n = 1; n <= a->count; n++) {
        checkbreak();
        go(a, n);
        if (x->from) { load(a); sortput(a->buf + x->from, n); continue; }
        v = runkept(a, x->key);
        if (v->t == 'C' && v->len > x->len && v->len > most) {  /* TRIM(): then once more, with keys as long as the longest */
            if (v->len > KEY) error(E_KEY);
            most = v->len;
        }
        if (!most) { keyvalue(x, v, k); sortput(k, n); }
    }
    if (most) { x->len = most; most = 0; goto again; }
    sortend();
    begin1(x, 0); levels = 1;
    m = x->most - x->most / 8;          /* some room for more */
    while (sortnext(k, &rec)) {
        checkbreak();
        if (begun && x->unique && !memcmp(k, was, x->len)) continue;
        if (level[0].n == m) {
            char last[KEY];
            pg[0] = m; diskwrite(x->file, level[0].no << 9, pg, 512);
            turned(x, was, last);
            above(x, 1, level[0].no, last);
            begin1(x, 0);
        }
        set4(ENTRY(level[0].n) + 4, rec); turned(x, k, ENTRY(level[0].n) + 8);
        level[0].n++;
        memcpy(was, k, x->len); begun = 1;
    }
    pg[0] = level[0].n; diskwrite(x->file, level[0].no << 9, pg, 512);
    for (d = 1; d < levels; d++) {      /* the last page of each is what the one above has no key for */
        char b[4];
        set4(b, level[d - 1].no);
        diskwrite(x->file, (level[d].no << 9) + 4 + level[d].n * x->size, b, 4);
    }
    x->root = level[levels - 1].no;
    for (;;) {                          /* one that got no key */
        down(x, 0, 1);
        for (d = 1; d < x->depth - 1; d++) { page(x, x->page[d]); if (!COUNT) break; }
        if (d >= x->depth - 1) break;
        repair(x, d);
    }
    x->at = 0;
}

/* ---------------------------------------------------------------- files */
/* what type an expression has, and how long that is */
static void typeof1(struct area *a, struct ndx *x)
{
    struct value *v = runkept(a, x->key);
    int k;

    x->type = v->t == 'F' ? 'N' : v->t;
    if (!strchr("CNDL", x->type)) error(E_TYPE);
    if (v->t == 'C' && v->len > KEY) error(E_KEY);
    k = v->t == 'C' ? v->len : v->t == 'L' ? 1 : 8;
    x->len = k ? k : 1;
    x->from = 0;
    if (v->t == 'C' && *x->key->codes == K_NAME && x->key->codes[3] == K_END) {
        k = fieldno(a, SYMBOL(x->key->codes + 1));
        if (k >= 0) x->from = a->f[k].at;
    }
}

#endif

void indexsettle(struct ndx *x)
{
    char h[512];

    if (x->changed) {
        memset(h, 0, 512);
        set4(h, x->root); set4(h + 4, x->pages);
        h[12] = x->len; h[14] = x->most; h[16] = x->type == 'N' || x->type == 'D'; h[18] = x->size; h[23] = x->unique;
        strcpy(h + 24, x->key->text);
        diskwrite(x->file, 0L, h, 512);
        x->changed = 0;
    }
    disksettle(x->file);
}

#ifndef TREE
static
#endif
void free1(struct ndx *x)
{
    if (px == x) px = 0;
    if (x->file >= 0) diskclose(x->file);
    if (x->key) free(x->key);
    free(x);
}

#ifndef TREE
void indexclose(struct area *a)
{
    jmp_buf now, *old = home;
    int bad = 0;

    if (a->held) error(E_BUSY);
    home = &now;
    if (!setjmp(now)) { keep(a); while (a->nix) { indexsettle(a->ix[a->nix - 1]); free1(a->ix[--a->nix]); } } else bad = failed;
    home = old;
    while (a->nix) indexlost(a);
    a->order = 0;
    if (bad) error(bad);
}

void indexlost(struct area *a) { a->order = 0; free1(a->ix[--a->nix]); }

void indexagain(struct area *a)
{
    jmp_buf now, *old = home;
    int k, bad;

    home = &now;
    if (setjmp(now)) {                  /* what is not complete must not be used: no root says so */
        bad = failed; home = old;
        for (k = 0; k < a->nix; k++) { a->ix[k]->root = 0; a->ix[k]->changed = 1; }
        sortdone();
        indexclose(a);
        error(bad);
    }
    for (k = 0; k < a->nix; k++) indexbuild(a, a->ix[k]);
    home = old;
}

static struct ndx *newindex(char *name)
{
    struct ndx *x = calloc(1, sizeof *x + strlen(name) + 1);

    if (!x) error(E_MEMORY);
    x->name = strcpy((char *)(x + 1), name); x->file = -1;
    return x;
}

void indexopen(struct area *a, char *name)
{
    static struct ndx *x;
    char h[512], *was = p;
    jmp_buf now, *old = home;
    int bad = 0;

    if (a->nix == INDEXES) error(E_FILES);
    theopen(name, -1);
    GATE;
    keep(a);
    x = newindex(name);
    home = &now;
    if (setjmp(now)) bad = failed;
    else {
        x->file = diskopen(name, a->shared ? 3 : 1);
        if (disksize(x->file) < 1024) error(E_NDX);
        diskread(x->file, 0L, h, 512);
        x->root = get4(h); x->pages = get4(h + 4); x->unique = h[23] != 0; x->size = h[18] & 255;
        h[511] = 0; p = h + 24;
        x->key = keepcode();
        typeof1(a, x);
        if ((h[16] != 0) != (x->type == 'N' || x->type == 'D') || (x->type != 'C' && x->len != h[12]) || h[12] < 1 || h[12] > KEY) error(E_NDX);
        if (h[12] != x->len) x->from = 0;
        x->len = h[12]; x->most = h[14];
        if (x->size < x->len + 8 || x->most < 2 || x->most * x->size > 504 || x->root < 1 || x->root >= x->pages || x->pages << 9 > disksize(x->file)) error(E_NDX);
    }
    home = old; p = was;
    if (bad) { free1(x); error(bad == E_NOFILE || bad == E_MEMORY || bad == E_FILES || bad == E_BREAK ? bad : E_NDX); }
    a->ix[a->nix++] = x;
}

/* the expression is next in the line; its key is x->key already */
void indexnew(struct area *a, char *name, int unique)
{
    static struct ndx *x;
    jmp_buf now, *old = home;
    int bad = 0;

    theopen(name, -1);
    x = newindex(name);
    home = &now;
    if (setjmp(now)) bad = failed;
    else {
        x->key = keepcode(); x->unique = unique;
        if (strlen(x->key->text) > 220) error(E_KEY);
        go(a, 0L);
        typeof1(a, x);
        x->file = diskopen(name, 2);
        memset(pg, 0, 512); px = 0; diskwrite(x->file, 0L, pg, 512);
        indexbuild(a, x);
    }
    home = old;
    if (bad) { int made = x->file >= 0; free1(x); if (made) remove(name); sortdone(); error(bad); }
    a->ix[a->nix++] = x;
    a->order = 1;
}
#else

/* the key at the place that treestep and the others found */
void treekey(struct ndx *x, char *to)
{
    char *e;
    int k, m;

    page(x, x->page[x->depth - 1]);
    e = ENTRY(x->slot[x->depth - 1]) + 8;
    if (x->type == 'C') { memcpy(to, e, x->len); return; }
    m = e[7] & 0x80 ? 255 : 0;
    for (k = 0; k < 8; k++) to[k] = e[7 - k] ^ m;
    if (!m) *to ^= 0x80;
}

/* one without keys */
void treenew(struct ndx *x)
{
    x->pages = 1; x->unused = 0; x->at = 0;
    px = 0; memset(pg, 0, 512);
    diskwrite(x->file, 0L, pg, 512);
    x->root = newpage(x);
    diskwrite(x->file, x->root << 9, pg, 512);
}
#endif
