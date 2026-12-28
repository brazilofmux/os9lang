/* Indexed and relative files are xBase's tables, .dbf and .ndx, and most of the work is done by its disk.c and ndx.c.
 * A record that is deleted keeps its place and its keys, and is marked; here nobody sees it. A new one with its RECORD KEY gets its place */
#include "table.h"
#include <setjmp.h>
#include <errno.h>
#include <time.h>

typedef unsigned char byte;
typedef long i32;
#include "disk.h"
#include "ndx.h"
enum {
#define E(n, s, k) E_##n,
#include "errors.h"
#undef E
    ERRORS };

#define NAMEOF(t) ((t)->last + KEY)     /* the table's, behind the others in its memory */
#define T(f) ((struct table *)(f)->lin)
#define LENS(t) (t)->tlen
#define TYPES(t) ((t)->tlen + (t)->n)

int cb_int(char *p, struct field *f);
long cb_long(char *p, struct field *f);

extern jmp_buf cb_home;
extern int cb_failed;
#define home cb_home
#define failed cb_failed
#define statusof cb_statusof
int cb_statusof(int e);
void cb_disk(void);
static struct file *opened = 0;
static uchar ends = 0;
static uchar lopt = 0, inlock = 0;      /* the statement's phrases for locks; one is being made */
static int lcount;
static long kept;                       /* the record whose lock stays, if there is one at a time; -1: any */

static unsigned low(char *s) { return (s[0] & 255) | (s[1] & 255) << 8; }
static void setlow(char *s, unsigned v) { s[0] = v; s[1] = v >> 8; }
static long place(struct table *t, long rec) { return t->head + (rec - 1) * t->length; }

/* ---------------------------------------------------------------- a record there and here */
/* a number's digits into a field with w places, dec of them behind the point. 0: it does not fit */
static int number(char *to, int w, int dec, char *d, struct field *f, int neg)
{
    int p = f->digits - f->scale, k, j, i = dec ? w - dec - 1 : w;      /* p: where the point is in d */

    memset(to, ' ', i);
    if (dec) {
        to[i] = '.';
        for (k = 0; k < dec; k++) { j = p + k; to[i + 1 + k] = j >= 0 && j < f->digits ? d[j] : '0'; }
    }
    for (k = 0; k < p && (k >= f->digits || d[k] == '0'); k++) ;        /* the first digit that is not 0 */
    j = p - 1;
    if (k < p) while (j >= k) { if (!i) return 0; to[--i] = j < f->digits ? d[j] : '0'; j--; }
    else if (i > neg) to[--i] = '0';
    if (neg) {
        for (k = 0; k < f->digits && d[k] == '0'; k++) ;
        if (k < f->digits) { if (!i) return 0; to[--i] = '-'; }
    }
    return 1;
}

/* the columns from a to b of the record go to buf. size: so much of the record is there. 0: a number is too large for its field */
static int put(struct file *f, int a, int b, word size)
{
    struct table *t = T(f);
    struct column *c = t->col;
    char *to = t->buf + 1, *s, d[MAXD];
    int k, n, j, good = 1, neg;

    for (k = 0; k < a; k++) to += LENS(t)[k];
    for (c += a; k <= b; k++, c++, to += n) {
        n = LENS(t)[k];
        s = f->rec + c->at;
        if (!c->f) {
            j = c->at >= size ? 0 : size - c->at < n ? size - c->at : n;
            memcpy(to, s, j);
            if (j < n) memset(to + j, ' ', n - j);
            continue;
        }
        if (c->at + c->f->size > size) { memset(to, ' ', n); continue; }
        if (c->f->type == F_DISP && !c->f->flags && !c->f->scale && c->f->digits == n) {
            for (j = 0; j < n && s[j] >= '0' && s[j] <= '9'; j++) ;
            if (j == n) {
                memcpy(to, s, n);
                if (TYPES(t)[k] == 'D') { for (j = 0; j < n && to[j] == '0'; j++) ; if (j == n) memset(to, ' ', n); }
                else for (j = 0; j < n - 1 && to[j] == '0'; j++) to[j] = ' ';
                continue;
            }
        }
        neg = cb_get(d, s, c->f);
        if (TYPES(t)[k] == 'D') { for (j = 0; j < 8 && d[j] == '0'; j++) ; if (j == 8) memset(to, ' ', 8); else memcpy(to, d, 8); }
        else if (!number(to, n, c->dec, d, c->f, neg)) { good = 0; memset(to, '*', n); }
    }
    return good;
}

/* a number's digits from a field: is it below 0? */
static int digits(char *d, struct field *f, char *s, int n, int dec)
{
    int i = dec ? n - dec - 1 : n, p = f->digits - f->scale, j, k, neg = 0, some = 0;

    if (s[n - 1] == ' ' || (dec && s[i] != '.')) neg = cb_text(d, f->digits, f->scale, s, n);     /* not as we write it, or empty */
    else {
        memset(d, '0', f->digits);
        for (k = i - 1, j = p - 1; k >= 0 && s[k] >= '0' && s[k] <= '9'; k--, j--) if (j >= 0 && j < f->digits) d[j] = s[k];
        neg = k >= 0 && s[k] == '-';
        for (k = 0; k < dec; k++) { j = p + k; if (j >= 0 && j < f->digits && s[i + 1 + k] >= '0' && s[i + 1 + k] <= '9') d[j] = s[i + 1 + k]; }
    }
    if (neg) for (k = 0; k < f->digits; k++) if (d[k] != '0') some = 1;
    return some;
}

/* buf to the record */
static void take(struct file *f)
{
    struct table *t = T(f);
    struct column *c = t->col;
    char *s = t->buf + 1, d[MAXD], *to;
    int k, n, j;

    for (k = 0; k < t->n; k++, c++, s += n) {
        n = LENS(t)[k];
        to = f->rec + c->at;
        if (!c->f) { memcpy(to, s, n); continue; }
        if (c->f->type == F_DISP && !c->f->flags && !c->f->scale && c->f->digits == n) {
            for (j = 0; j < n && s[j] == ' '; j++) to[j] = '0';
            for (; j < n && s[j] >= '0' && s[j] <= '9'; j++) to[j] = s[j];
            if (j == n) continue;
        }
        j = digits(d, c->f, s, n, c->dec);
        cb_put(to, c->f, d, j);
    }
}

/* ---------------------------------------------------------------- keys */
/* as xBase works out a number, so that both have the same key for it */
static double value(char *s, int n, int dec)
{
    static double tens[] = { 1.0, 1e1, 1e2, 1e3, 1e4, 1e5, 1e6, 1e7, 1e8, 1e9, 1e10, 1e11, 1e12, 1e13, 1e14, 1e15 };
    char b[24];
    long l = 0;
    int k, count = 0, neg = 0, point = 0, had = 0;

    memcpy(b, s, n); b[n] = 0;
    for (k = 0; k < n; k++) {
        if (s[k] == '-') neg = 1;
        else if (s[k] == '.') point = 1;
        else if (s[k] >= '0' && s[k] <= '9') { if (count || s[k] != '0') count++; if (count <= 9) l = l * 10 + s[k] - '0'; had += point; }
    }
    if (count > 9) return atof(b);
    for (; had < dec; had++) l *= 10;
    if (neg) l = -l;
    return dec ? (double)l / tens[dec] : (double)l;
}

/* the first characters of key k, for the first size characters of the item, from the record in b. How many */
static int keychars(struct table *t, struct tkey *k, char *b, char *to, word size)
{
    char *s = b + 1, d[MAXD];
    struct column *c = t->col;
    int j, n, m = 0;
    word end = k->at + size;

    for (j = 0; j < k->a; j++, c++) s += LENS(t)[j];
    if (k->x->type != 'C') { double8(value(s, LENS(t)[j], c->dec), to); return 8; }
    for (; j <= k->b && c->at < end; j++, s += LENS(t)[j - 1], c++) {
        n = LENS(t)[j];
        if (!c->f) {
            int from = j == k->a ? k->from : 0;
            if (n > end - c->at) n = end - c->at;
            memcpy(to + m, s + from, n - from); m += n - from;
            continue;
        }
        if (TYPES(t)[j] == 'N' && s[n - 1] == ' ') { digits(d, c->f, s, n, c->dec); number(to + m, n, c->dec, d, c->f, 0); }  /* STR() of an empty one */
        else memcpy(to + m, s, n);
        m += n;
    }
    return m;
}
#define KEYOF(t, k, b, to) keychars(t, k, b, to, (k)->size)

/* the .ndx file's expression for it; its type */
static int expression(struct table *t, struct tkey *k, char *to)
{
    struct column *c;
    char name[33], *q = to;
    int j, n;

    *to = 0;
    for (j = k->a; j <= k->b; j++) {
        c = t->col + j;
        diskread(t->file, 32L + 32 * j, name, 11);
        name[10] = 0;
        n = LENS(t)[j];
        if (j > k->a) *q++ = '+';
        if (TYPES(t)[j] == 'D') sprintf(q, "DTOS(%s)", name);
        else if (TYPES(t)[j] == 'N') {
            if (k->a == k->b && c->f->digits <= 15) { strcpy(q, name); return 'N'; }
            sprintf(q, c->dec ? "STR(%s,%d,%d)" : "STR(%s,%d)", name, n, c->dec);
        } else {
            int from = j == k->a ? k->from : 0, m = k->at + k->size - c->at;

            if (TYPES(t)[j] != 'C') error(E_NDX);
            if (m > n) m = n;
            if (from || m < n) sprintf(q, "SUBSTR(%s,%d,%d)", name, from + 1, m - from); else strcpy(q, name);
        }
        q += strlen(q);
        if (q - to > 200) error(E_NDX);
    }
    return 'C';
}

/* is it the same expression? */
static int same(char *a, char *b)
{
    for (;; a++, b++) {
        while (*a == ' ') a++;
        while (*b == ' ') b++;
        if (toupper(*a & 255) != toupper(*b & 255)) return 0;
        if (!*a) return 1;
    }
}

static int live(struct table *t, long rec)
{
    char c;

    if (rec < 1 || rec > t->count) return 0;
    diskread(t->file, place(t, rec), &c, 1);
    return c != '*';
}

/* a record with that key, but not this one: 0: none. marked: where one is that is deleted */
static long another(struct table *t, struct tkey *k, char *key, long but, long *marked)
{
    struct ndx *x = k->x;
    long r;

    for (r = treeseek(x, key, x->len, 0); r && treesame(x, key, x->len); r = treestep(x, 1)) {
        if (r == but) continue;
        if (live(t, r)) return r;
        if (marked && r <= t->count) *marked = r;
    }
    return 0;
}

/* a key comes or goes. Where READ NEXT goes on stays right */
static void insert(struct table *t, int k, char *key, long rec)
{
    struct ndx *x = t->key[k].x;

    treeinsert(x, key, rec);
    if (k == t->ref && t->state == AHEAD && memcmp(key, t->low, x->len) >= 0 && (!t->rec || memcmp(key, t->poskey, x->len) < 0)) {
        t->rec = rec; memcpy(t->poskey, key, x->len);
    }
}
static void removekey(struct table *t, int k, char *key, long rec)
{
    struct ndx *x = t->key[k].x;

    if (k == t->ref && rec == t->rec && t->state >= ON) {
        if (t->state == ON) { memcpy(t->low, key, x->len); t->lowrec = rec; }
        treefind(x, key, rec);
        t->rec = treestep(x, 1);
        if (t->rec) treekey(x, t->poskey);
        t->state = AHEAD;
    }
    treeremove(x, key, rec);
}

/* ---------------------------------------------------------------- open, close */
static int tidy(void);
static void naming(char *to, char *from, int k);
static void finish(void) { while (opened) { tidy(); } }

/* what is changed goes to the disk */
static void settle(struct file *f)
{
    struct table *t = T(f);
    char h[8], end = 0x1a;
    int k;

    if (t->changed) {
        time_t now = time(0);
        struct tm *m = localtime(&now);

        h[0] = 3; diskread(t->file, 0L, h, 1);
        h[1] = m->tm_year % 100; h[2] = m->tm_mon + 1; h[3] = m->tm_mday;
        setlow(h + 4, (unsigned)t->count); setlow(h + 6, (unsigned)(t->count >> 16));
        diskwrite(t->file, 0L, h, 8);
        if (t->shared) {
            t->version = (t->version + 1) & 0x7fffffffL;
            setlow(h, (unsigned)t->version); setlow(h + 2, (unsigned)(t->version >> 16));
            diskwrite(t->file, 16L, h, 4);
        }
        diskwrite(t->file, place(t, t->count + 1), &end, 1);
        disksettle(t->file);
        t->changed = 0;
    }
    if (f->mode == INPUT) return;
    for (k = 0; k < t->nkeys; k++) indexsettle(t->key[k].x);
}
static void idle(void)
{
    static struct file *f;

    if (setjmp(home)) { T(f)->changed = 2; return; }    /* (it is told when the file is closed) */
    for (f = opened; f; f = T(f)->next) if (!T(f)->shared) settle(f);
}

/* no more files and memory for it */
static void release(struct table *t)
{
    int k;

    for (k = 0; k < t->nkeys; k++) if (t->key[k].x) { t->key[k].x->key = 0; free1(t->key[k].x); t->key[k].x = 0; }
    if (t->file >= 0) diskclose(t->file);       /* (free1 would free the key, too, but it is in the same piece of memory) */
    t->file = -1;
    if (t->buf) free(t->buf);
    t->buf = 0;
    if (t->lk) {
        for (k = 0; k <= LOCKS; k++) if (t->lk->file[k]) diskclose(t->lk->file[k] - 1);
        free(t->lk); t->lk = 0;
    }
    t->shared = t->gated = 0;
}

/* ---------------------------------------------------------------- others use the table, too */
/* As xBase does it (../../xbase/src/share.c), so that both can have the same table open. A statement first locks all of the .dbf, for as long
 * as it takes; a number in the header says if what is in the cache is still true, and all that was changed is on the disk before the others
 * get it. The lock of record n is byte n of NAME.lck. What this program itself has in another file for the same table NitrOS-9 does not see */
static long versionof(char *h) { return low(h) | (long)(low(h + 2) & 0x7fff) << 16; }

static void takeit(struct table *t, char *h)     /* and the beginning of its header */
{
    int k;

    for (k = 0; !diskgate(t->file, h, 20, 60); ) if (++k == 60) error(E_INUSE);
    t->gated = 1;
}

static void gate(struct table *t)
{
    char h[20];
    int k;
    long v;
    struct ndx *x;

    takeit(t, h);
    v = versionof(h + 16);
    if (v == t->version) return;
    t->version = -1;                    /* (if there is an error now) */
    t->count = low(h + 4) | (long)low(h + 6) << 16;
    diskforget(t->file);
    for (k = 0; k < t->nkeys; k++) { diskforget(t->key[k].x->file); indexfresh(t->key[k].x); }
    if (t->nkeys && t->state == AHEAD) {        /* another one may be there now */
        x = t->key[t->ref].x;
        treefind(x, t->low, t->lowrec);
        t->rec = x->between ? treestep(x, 1) : x->at;
        if (t->rec) treekey(x, t->poskey);
    }
    t->version = v;
}

static int holds(struct table *t, long r)       /* where: + 1 */
{
    int k;

    if (t->lk) for (k = 0; k <= LOCKS; k++) if (t->lk->rec[k] == r) return k + 1;
    return 0;
}

static void unlock(struct table *t, long r, int others) /* r, or others: all but r */
{
    int k;

    if (t->lk) for (k = 0; k <= LOCKS; k++) if (t->lk->rec[k] && (t->lk->rec[k] == r) != others) { t->lk->rec[k] = 0; diskunlock(t->lk->file[k] - 1); }
}

/* may record r be ours? keep: it stays so. 0, or a file status */
static int locked(struct file *f, long r, int keep)
{
    struct table *t = T(f);
    struct file *g;
    struct locks *l = t->lk;
    char name[90];
    int k;

    if (!l || holds(t, r)) return 0;
    for (g = opened; g; g = T(g)->next) if (g != f && T(g)->file >= 0 && strcmp(NAMEOF(T(g)), NAMEOF(t)) == 0 && holds(T(g), r)) return 51;
    k = 0;
    if (!(t->sharing & M_MANY)) l->rec[0] = 0;  /* (the path's old lock goes when it gets another) */
    else while (l->rec[k]) if (++k == LOCKS + !keep) return 54;
    inlock = 1;
    if (!l->file[k]) {
        strcpy(name, NAMEOF(t)); strcpy(strrchr(name, '.'), ".lck");
        l->file[k] = diskopen(name, 5) + 1;
    }
    diskgrow(l->file[k] - 1, (r | 255) + 1);
    inlock = 0;
    if (!disklock(l->file[k] - 1, r, 1)) { diskunlock(l->file[k] - 1); return 51; }
    if (keep) l->rec[k] = r; else diskunlock(l->file[k] - 1);
    return 0;
}

/* READ found record r */
static int readlock(struct file *f, long r)
{
    struct table *t = T(f);
    int st, want = t->sharing & M_AUTO || lopt & L_WITH;

    if (!t->lk || lopt & L_IGNORE || !(t->sharing & (M_MANUAL | M_AUTO))) return 0;
    st = locked(f, r, want);
    if (st) return st;
    if (want) kept = r; else if (lopt & L_NO) unlock(t, r, 0);
    return 0;
}
/* a record was written */
static void writelock(struct table *t, long r) { if (lopt & L_WITH) kept = r; else if (lopt & L_NO) unlock(t, r, 0); }

/* before a shared table is changed: is there room on the disk for all of it? Then others never see half of a change. r: the last record */
static void roomfor(struct table *t, long r)
{
    int k;
    struct ndx *x;

    if (!t->shared) return;
    if (r > t->count) diskgrow(t->file, place(t, r + 1) + 1);
    for (k = 0; k < t->nkeys; k++) {
        x = t->key[k].x;
        if (disksize(x->file) >> 9 < x->pages + LEVELS) diskgrow(x->file, (x->pages + LEVELS + 20) << 9);
    }
}

void cb_locking(int flags, int n) { lopt = flags; lcount = flags & L_SECONDS ? 2 * n : n; }

/* RETRY: once more? */
static int again(void)
{
    if (!(lopt & (L_TIMES | L_SECONDS | L_FOREVER)) || (!(lopt & L_FOREVER) && --lcount < 0)) return 0;
    _sleep(30);
    return 1;
}

/* the disk is full, or so. What there is of the table stays, and the indexes go: the next OPEN makes them again */
static void rescue(struct file *f)
{
    static struct table *t;
    static int k, keys;
    static char name[90];
    long n;

    t = T(f); keys = t->nkeys;
    for (k = 0; k < t->nkeys; k++) if (t->key[k].x) {
        t->key[k].x->key = 0; free1(t->key[k].x); t->key[k].x = 0;
        naming(name, NAMEOF(t), k); remove(name);
    }
    for (k = 0; k < 2; k++) {
        if (setjmp(home)) continue;
        if (k) {
            n = (diskthere(t->file) - 1 - t->head) / t->length;
            if (n < 0) n = 0;
            if (n < t->count) t->count = n;
            disktrim(t->file, place(t, t->count + 1));
        }
        t->changed = 1; t->nkeys = 0;
        settle(f);
        break;
    }
    t->nkeys = keys;
}

/* the first one that is open is closed: a file status */
static int tidy(void)
{
    static struct file *f;
    static int st;

    f = opened; st = 0;
    opened = T(f)->next;
    if (T(f)->shared) { release(T(f)); f->mode = 0; return 0; }        /* all is on the disk */
    if (T(f)->changed == 2) st = 34;
    else if (setjmp(home)) st = statusof(failed);
    else settle(f);
    if (st) rescue(f);
    release(T(f));
    f->mode = 0;
    return st;
}

/* the name of the table, or of an index: 0, 1 ... In tname there are 90 characters */
static void naming(char *to, char *from, int k)
{
    char *q;

    strcpy(to, from);
    q = strrchr(to, '.');
    if (q && strchr(q, '/')) q = 0;
    if (!q) strcpy(q = to + strlen(to), ".dbf");
    if (k == 0) strcpy(q, ".ndx");
    else if (k > 0) sprintf(q, "%d.ndx", k);
}

static char tname[90];                  /* of the table that is opened */

static void newtable(struct file *f)
{
    struct table *t = T(f);
    struct column *c = t->col;
    char h[32];
    int k;

    t->file = diskopen(tname, 2);
    t->head = 32 * t->n + 34; t->length = 1; t->count = 0;
    for (k = 0; k < t->n; k++, c++) {
        memset(h, 0, 32);
        strcpy(h, c->name); h[11] = c->type; h[16] = c->len; h[17] = c->dec;
        diskwrite(t->file, 32L * (k + 1), h, 32);
        LENS(t)[k] = c->len; TYPES(t)[k] = c->type;
        t->length += c->len;
    }
    h[0] = 0x0d; h[1] = 0;
    diskwrite(t->file, 32L * t->n + 32, h, 2);
    memset(h, 0, 32);
    h[0] = 3; setlow(h + 8, t->head); setlow(h + 10, t->length);
    diskwrite(t->file, 0L, h, 32);
    disksettle(t->file); k = t->file; t->file = -1; diskclose(k);
    t->file = diskopen(tname, 4);       /* now nobody else can open it */
    if (!t->changed) t->changed = 1;
}

/* one that is there: is it what the program says? */
static void join(struct table *t, char *lck, int first)
{
    int k;

    t->shared = 1;
    t->lk = calloc(1, sizeof(struct locks));
    if (!t->lk) error(E_MEMORY);
    k = first ? diskshare(lck, tname) : diskopen(lck, 6);
    if (k == -1) error(E_INUSE);
    if (k < 0) { free(t->lk); t->lk = 0; }      /* nobody can change it */
    else t->lk->file[0] = k + 1;
}

/* share: 1: with those who change it, 2: only if there are any: see disk.c */
static void oldtable(struct file *f, int share)
{
    struct table *t = T(f);
    char lck[90];
    struct column *c = t->col;
    char h[32];
    int k, n, l;
    long size;

    strcpy(lck, tname); strcpy(strrchr(lck, '.'), ".lck");
    if (share == 1) join(t, lck, 1);
    t->file = diskopen(tname, !share ? 4 : share == 2 ? 0 : 3);
    if (share == 2 && inuse(lck)) {
        join(t, lck, 0);
        k = diskopen(tname, 3); diskclose(t->file); t->file = k;        /* a path that only reads does not see that the file got longer */
    }
    if (f->mode != INPUT && readonly(t->file)) error(E_READONLY);
    if (t->shared) { takeit(t, h); diskforget(t->file); }          /* (it may have grown since) */
    size = disksize(t->file);
    if (size < 33) error(E_NOTDBF);
    diskread(t->file, 0L, h, 32);
    t->head = low(h + 8); l = low(h + 10); t->count = low(h + 4) | (long)low(h + 6) << 16; t->version = versionof(h + 16);
    if ((h[0] & 0x7f) != 3 || t->head < 32 * t->n + 33 || t->head > size) error(E_NOTDBF);
    t->length = 1;
    for (k = 0; k < t->n; k++, c++) {
        diskread(t->file, 32L * (k + 1), h, 32);
        if (*h == 0x0d) error(E_NOTDBF);
        n = h[16] & 255;
        TYPES(t)[k] = h[11] == 'F' ? 'N' : h[11];
        LENS(t)[k] = n;
        t->length += n;
        if (!c->f) { if (n != c->len || h[11] == 'N' || h[11] == 'F') error(E_NOTDBF); }
        else if (h[11] == 'D') { if (c->f->digits != 8 || c->f->scale || c->f->flags & SIGNED) error(E_NOTDBF); }
        else if (TYPES(t)[k] != 'N' || h[17] != c->dec || (n != c->len && (n != c->len - 1 || !(c->f->flags & SIGNED)))) error(E_NOTDBF);
    }
    diskread(t->file, 32L * (k + 1), h, 1);
    if (*h != 0x0d || t->length != l) error(E_NOTDBF);
    if (t->count < 0 || place(t, t->count + 1) > size) t->count = (size - t->head) / t->length;
}

static struct ndx *anindex(struct table *t, struct tkey *k)
{
    char s[256];
    struct ndx *x;
    struct kept *e;
    int type = expression(t, k, s);

    x = calloc(1, sizeof *x + sizeof *e + strlen(s) + 1);
    if (!x) error(E_MEMORY);
    k->x = x;
    x->file = -1;
    x->key = e = (struct kept *)(x + 1);
    e->text = strcpy((char *)(e + 1), s);
    x->type = type;
    x->len = 8;
    if (type == 'C') {
        memset(t->old, ' ', t->length);
        x->len = KEYOF(t, k, t->old, t->low);
    }
    x->size = (x->len + 11) & ~3;
    x->most = 504 / x->size;
    return x;
}

static void anewindex(struct table *t, struct tkey *k, char *name)
{
    struct ndx *x = k->x;
    long r;

    if (x->file >= 0) { r = x->file; x->file = -1; diskclose((int)r); }
    x->file = diskopen(name, 2);
    treenew(x);
    for (r = 1; r <= t->count; r++) {
        diskread(t->file, place(t, r), t->old, t->length);
        KEYOF(t, k, t->old, t->low);
        if (!k->dups && *t->old != '*' && another(t, k, t->low, 0L, (long *)0)) { x->changed = 0; diskclose(x->file); x->file = -1; remove(name); error(E_NDX); }
        treeinsert(x, t->low, r);
    }
}

static void oldindex(struct file *f, struct tkey *k, char *name)
{
    struct table *t = T(f);
    struct ndx *x = k->x;
    char h[256], h2[8];

    x->file = diskopen(name, t->shared ? 3 : f->mode == INPUT ? 0 : 4);
    if (f->mode != INPUT && readonly(x->file)) error(E_READONLY);
    if (disksize(x->file) < 1024) error(E_NDX);
    diskread(x->file, 0L, h, 255); h[255] = 0;
    x->root = low(h) | (long)low(h + 2) << 16; x->pages = low(h + 4) | (long)low(h + 6) << 16;
    x->unique = h[23];
    if (!same(h + 24, x->key->text) || low(h + 12) != x->len || low(h + 14) != x->most || low(h + 18) != x->size || (h[16] != 0) != (x->type == 'N')
        || x->root < 1 || x->root >= x->pages || x->pages << 9 > disksize(x->file)) error(E_NDX);
}

static int exists(char *s)
{
    struct registers r;

    r.rg_a = 1; r.rg_x = (word)s;
    if (_os9(I_OPEN, &r) < 0) return errno != ENOENT;
    _os9(I_CLOSE, &r);
    return 1;
}

static void columns(struct table *t)    /* which ones each key has */
{
    int k, j;
    struct tkey *q = t->key;

    for (k = 0; k < t->nkeys; k++, q++) {
        for (j = t->n - 1; t->col[j].at > q->at; j--) ;
        q->a = j; q->from = q->at - t->col[j].at;
        while (j + 1 < t->n && t->col[j + 1].at < q->at + q->size) j++;
        q->b = j;
    }
}

/* the statement did its work: others may do theirs */
static void leave(struct file *f)
{
    struct table *t = T(f);
    int k;

    if (!t->gated) return;
    settle(f);
    if (t->lk && !(t->sharing & M_MANY) && kept >= 0) unlock(t, kept, 1);
    for (k = 0; k < t->nkeys; k++) diskunlock(t->key[k].x->file);       /* (reading locks, too) */
    diskunlock(t->file);
    t->gated = 0;
}

static int opening(struct file *f, int mode)
{
    static struct file *g;              /* (static: errors come back here) */
    static int st, k, new, share;
    static char name[90];
    struct table *t = T(f);
    char *s;
    struct ndx *x;
    long r;

    if (f->mode) return 41;
    if (f->locked) return 38;
    f->eof = 0; errno = 0; st = 0; g = f;
    t->ref = t->written = t->changed = 0; t->got = t->rec = t->count = 0; t->state = FIRST;
    t->file = -1;
    s = cb_filename(f);
    if (!*s) return 31;
    k = lopt & (S_ALL | S_NONE) ? lopt : t->sharing;
    share = k & S_NONE || mode == OUTPUT ? 0 : k & S_ALL ? 1 : mode == INPUT ? 2 : 0;
    naming(tname, s, -1);
    if (!ends) { ends = 1; cb_disk(); atexit(finish); cb_idle = idle; }
    /* OS-9 keeps others away from a file that is changed, but not this program */
    for (g = opened; g; g = T(g)->next) if ((!share || (!T(g)->shared && (share == 1 || g->mode != INPUT))) && strcmp(NAMEOF(T(g)), tname) == 0) return 61;
    g = f;
    new = mode == OUTPUT;
    if (!new && !exists(tname)) {
        if (!(f->flags & OPTIONAL)) return 35;
        st = 5;
        if (mode == INPUT) { f->eof = 1; f->mode = mode; return 5; }
        new = 1;
    }
    f->mode = mode; t->shared = share == 1 && !new;
    if (setjmp(home)) { st = statusof(failed); goto bad; }
    if (new) newtable(g); else oldtable(g, share);
    t = T(g);
    t->buf = malloc(2 * t->length + 3 * KEY + strlen(tname) + 1);
    if (!t->buf) error(E_MEMORY);
    t->old = t->buf + t->length; t->poskey = t->old + t->length; t->low = t->poskey + KEY; t->last = t->low + KEY;
    strcpy(NAMEOF(t), tname);
    columns(t);
    for (k = 0; k < T(g)->nkeys; k++) {
        naming(name, tname, k);
        anindex(T(g), T(g)->key + k);
        if (new || !exists(name)) {
            anewindex(T(g), T(g)->key + k, name);
            if (!T(g)->shared) continue;
            x = T(g)->key[k].x; indexsettle(x); r = x->file; x->file = -1; diskclose((int)r);
        }
        oldindex(g, T(g)->key + k, name);
    }
    t = T(g);
    if (mode == INPUT && !t->shared) for (k = 0; k < t->nkeys; k++) indexsettle(t->key[k].x);         /* one that was not there */
    if (mode == EXTEND && !t->nkeys && !t->shared) while (t->count && !live(t, t->count)) t->count--;      /* it goes on behind the last one that is there */
    if (mode == EXTEND && t->nkeys) {
        r = treeend(t->key->x, 1);
        while (r && !live(t, r)) r = treestep(t->key->x, -1);
        if (r) { treekey(t->key->x, t->last); t->written = 1; }
    }
    leave(g);
    T(g)->next = opened; opened = g;
    if (share == 1 && new) {                 /* it was ours alone until now */
        if ((st = tidy()) != 0) return st;
        return (st = opening(g, mode)) != 0 ? st : 5;
    }
    return st;
bad:
    release(T(g));
    g->mode = 0;
    return st;
}

void cb_topen(struct file *f, int mode)
{
    int st;

    f->tried = mode;
    while ((st = opening(f, mode)) == 61 && again()) ;
    lopt = 0;
    cb_result(f, st, 0);
}

void cb_tclose(struct file *f, int how)
{
    struct file **p;
    int st;

    if (!f->mode) { cb_result(f, 42, 0); return; }
    if (how == 2) { cb_result(f, 7, 0); return; }
    st = 0;
    if (T(f)->file >= 0) {
        for (p = &opened; *p != f; p = &T(*p)->next) ;
        *p = T(f)->next;
        T(f)->next = opened; opened = f;
        st = tidy();
    }
    f->mode = 0;
    if (how == 1) f->locked = 1;
    if (how == 4 && !st) st = 7;
    cb_result(f, st, 0);
}

/* ---------------------------------------------------------------- the statements */
static long before;                     /* how many records there were */
static void enter(struct file *f)
{
    struct table *t = T(f);

    if (t->shared) gate(t);
    before = t->count; kept = 0;
}
static int relkey(struct table *t, long n)      /* RELATIVE KEY gets it. 0: it is too small */
{
    static struct field g = { F_COMP5, 0, 4, 10, 0, 0 };
    long v = n;
    int k;

    if (!t->rel) return 1;
    for (k = 0; k < t->relf->digits; k++) v /= 10;
    if (v) return 0;
    cb_number(t->rel, t->relf, (char *)&n, &g);
    return 1;
}

/* record r is read. Is there one with the same key behind it? */
static int deliver(struct file *f, long r)
{
    struct table *t = T(f);
    int st = 0;

    diskread(t->file, place(t, r), t->buf, t->length);
    take(f);
    t->rec = t->got = r; t->state = ON;
    if (t->nkeys) {
        struct tkey *k = t->key + t->ref;
        struct ndx *x = k->x;

        treekey(x, t->poskey);
        if (k->dups) {
            static struct ndx was;

            memcpy(&was, x, sizeof was);
            while ((r = treestep(x, 1)) != 0 && treesame(x, t->poskey, x->len)) if (live(t, r)) { st = 2; break; }
            memcpy(x, &was, sizeof was);
        }
    }
    return st;
}

/* READ in order */
static int tnext(struct file *f)
{
    struct table *t = T(f);
    struct ndx *x;
    long r;
    int st;

    if (f->mode != INPUT && f->mode != IO) return 47;
    t->got = 0;
    if (t->file < 0 || t->state == NOWHERE) {   /* one that is not there: the end is said once */
        if (f->eof != 1) return 46;
        goto end;
    }
    enter(f);
    if (!t->nkeys) {
        r = t->state == FIRST ? 1 : t->state == ON ? t->rec + 1 : t->rec;
        for (;; r++) {
            while (r <= t->count && !live(t, r)) r++;
            if (r > t->count) goto end;
            if ((st = readlock(f, r)) != 51 || !(lopt & L_SKIP)) break;
        }
        if (st) return st;
        if (!relkey(t, r)) { t->state = ON; t->rec = r; return 14; }
        return deliver(f, r);
    }
    x = t->key[t->ref].x;
    if (t->state == FIRST) r = treeend(x, 0);
    else {
        r = t->rec;
        if (r && (x->at != r || x->between)) treefind(x, t->poskey, r);
        if (t->state == ON) r = treestep(x, 1);
    }
    for (;; r = treestep(x, 1)) {
        while (r && !live(t, r)) r = treestep(x, 1);
        if (!r) goto end;
        if ((st = readlock(f, r)) != 51 || !(lopt & L_SKIP)) break;
    }
    return st ? st : deliver(f, r);
end:
    f->eof = 2; t->state = NOWHERE;
    return 10;
}

/* READ the one with key k as it is in the record, or RELATIVE KEY */
static int tread(struct file *f, int k)
{
    struct table *t = T(f);
    struct tkey *q = t->key + k;
    long r;
    int st;
    uchar state, eof;

    if (f->mode != INPUT && f->mode != IO) return 47;
    t->got = 0;
    if (t->file < 0) { t->state = NOWHERE; f->eof = 0; return 23; }
    enter(f);
    state = t->state; eof = f->eof;
    t->state = NOWHERE; f->eof = 0;
    if (!t->nkeys) {
        r = cb_long(t->rel, t->relf);
        if (!live(t, r)) return 23;
        if ((st = readlock(f, r)) != 0) goto stay;
        return deliver(f, r);
    }
    if (!put(f, q->a, q->b, f->size)) return 23;
    KEYOF(t, q, t->buf, t->low);
    r = another(t, q, t->low, 0L, (long *)0);
    if (!r) return 23;
    if ((st = readlock(f, r)) != 0) goto stay;
    t->ref = k;
    return deliver(f, r);
stay:                                   /* READ NEXT goes on where it would have */
    t->state = state; f->eof = eof;
    return st;
}

/* START. rel: 0 =, 1 >, 2 >=, 3 <, 4 <=; so much of the key is compared */
static int tstart(struct file *f, int k, int rel, word size)
{
    struct table *t = T(f);
    struct tkey *q = t->key + k;
    struct ndx *x;
    long r;
    int n, by = rel >= 3 ? -1 : 1;

    if (f->mode != INPUT && f->mode != IO) return 47;
    t->got = 0; t->state = NOWHERE; f->eof = 0;
    if (t->file < 0) return 23;
    enter(f);
    kept = -1;
    if (!t->nkeys) {
        r = cb_long(t->rel, t->relf);
        if (rel == 1) r++; else if (rel == 3) r--;
        if (rel) {
            if (by > 0 && r < 1) r = 1;
            if (by < 0 && r > t->count) r = t->count;
            while (r >= 1 && r <= t->count && !live(t, r)) r += by;
        }
        if (!live(t, r)) return 23;
        t->rec = r; t->state = AHEAD;
        return 0;
    }
    if (!put(f, q->a, q->b, f->size)) return 23;
    n = keychars(t, q, t->buf, t->low, size);
    x = q->x;
    r = treeseek(x, t->low, n, rel == 1 || rel == 4);
    if (by < 0) r = r ? treestep(x, -1) : treeend(x, 1);
    while (r && !live(t, r)) r = treestep(x, by);
    if (!r || (!rel && !treesame(x, t->low, n))) return 23;
    t->ref = k; t->rec = t->lowrec = r; t->state = AHEAD;
    treekey(x, t->poskey); memcpy(t->low, t->poskey, x->len);
    return 0;
}

/* are the keys in buf allowed? 0, 2: there is another one, 22. was: the record that has them, or 0. marked: as in another */
static int allowed(struct table *t, long was, long *marked)
{
    char key[KEY];
    int k, st = 0;
    struct tkey *q = t->key;

    for (k = 0; k < t->nkeys; k++, q++) {
        if (!k && was) continue;                /* RECORD KEY is what it was */
        KEYOF(t, q, t->buf, key);
        if (another(t, q, key, was, k ? (long *)0 : marked)) { if (!q->dups) return 22; st = 2; }
    }
    return st;
}

static int twrite(struct file *f, word size)
{
    struct table *t = T(f);
    char key[KEY], key2[KEY];
    long r, had = 0;
    int k, st = 0;

    if (f->mode == IO ? t->access == SEQUENTIAL : f->mode != OUTPUT && f->mode != EXTEND) { t->got = 0; return 48; }
    enter(f);
    if (!t->nkeys) {
        if (t->access == SEQUENTIAL) {
            r = t->count + 1;
            if (t->shared) while (r > 1 && !live(t, r - 1)) r--;
            if (!relkey(t, r)) return 24; }
        else {
            r = cb_long(t->rel, t->relf);
            if (r < 1 || r > (0x7fffffffL - t->head) / t->length) return 24;
            if (live(t, r)) return 22;
        }
        if (!put(f, 0, t->n - 1, size)) return 44;
        *t->buf = ' ';
        if ((st = locked(f, r, lopt & L_WITH)) != 0) return st;
        roomfor(t, r);
        if (!t->changed) t->changed = 1;
        if (r > t->count + 1) {
            memset(t->old, ' ', t->length); *t->old = '*';
            while (t->count + 1 < r) { diskwrite(t->file, place(t, t->count + 1), t->old, t->length); t->count++; }
        }
        diskwrite(t->file, place(t, r), t->buf, t->length);
        if (r > t->count) t->count = r;
        writelock(t, r);
        return 0;
    }
    if (!put(f, 0, t->n - 1, size)) return 44;
    *t->buf = ' ';
    if (t->access == SEQUENTIAL) {
        KEYOF(t, t->key, t->buf, key);
        if (t->written && memcmp(key, t->last, t->key->x->len) <= 0) return 21;
    }
    st = allowed(t, 0L, &had);
    if (st > 2) return st;
    if (had && locked(f, had, lopt & L_WITH)) had = 0;
    if (!had && (k = locked(f, t->count + 1, lopt & L_WITH)) != 0) return k;
    roomfor(t, had ? had : t->count + 1);
    if (t->access == SEQUENTIAL) { memcpy(t->last, key, t->key->x->len); t->written = 1; }
    if (!t->changed) t->changed = 1;
    if (had) {                                  /* the place of one that was deleted */
        r = had;
        diskread(t->file, place(t, r), t->old, t->length);
    } else r = ++t->count;
    diskwrite(t->file, place(t, r), t->buf, t->length);
    for (k = 0; k < t->nkeys; k++) {
        KEYOF(t, t->key + k, t->buf, key);
        if (had) {
            if (!k) continue;
            KEYOF(t, t->key + k, t->old, key2);
            removekey(t, k, key2, r);
        }
        insert(t, k, key, r);
    }
    writelock(t, r);
    return st;
}

/* the record that REWRITE and DELETE are for; or 0, and st says why. Its number is as READ found it, or the key in buf says it */
static long target(struct table *t, int *st)
{
    char key[KEY];
    long r;

    if (t->access == SEQUENTIAL) {
        if (!t->got) *st = 43;
        else if (t->shared && !live(t, t->got)) { *st = 23; return 0; }         /* another program deleted it */
        return t->got;
    }
    if (!t->nkeys) { r = cb_long(t->rel, t->relf); if (!live(t, r)) r = 0; }
    else {
        KEYOF(t, t->key, t->buf, key);
        r = another(t, t->key, key, 0L, (long *)0);
    }
    if (!r) *st = 23;
    return r;
}

static int trewrite(struct file *f, word size)
{
    struct table *t = T(f);
    char key[KEY], key2[KEY];
    long r;
    int k, st = 0;

    if (f->mode != IO) return 49;
    enter(f);
    k = put(f, 0, t->n - 1, size);
    *t->buf = ' ';
    r = target(t, &st);
    if (r && (st = locked(f, r, lopt & L_WITH)) != 0) return st;
    t->got = 0;
    if (!r) return st;
    if (!k) return 44;
    if (t->nkeys) {
        diskread(t->file, place(t, r), t->old, t->length);
        if (t->access == SEQUENTIAL) {
            KEYOF(t, t->key, t->buf, key); KEYOF(t, t->key, t->old, key2);
            if (memcmp(key, key2, t->key->x->len)) return 21;
        }
        st = allowed(t, r, (long *)0);
        if (st > 2) return st;
        roomfor(t, r);
        for (k = 1; k < t->nkeys; k++) {
            KEYOF(t, t->key + k, t->buf, key); KEYOF(t, t->key + k, t->old, key2);
            if (!memcmp(key, key2, t->key[k].x->len)) continue;
            removekey(t, k, key2, r);
            insert(t, k, key, r);
        }
    }
    if (!t->changed) t->changed = 1;
    diskwrite(t->file, place(t, r), t->buf, t->length);
    writelock(t, r);
    return st;
}

static int tdelete(struct file *f)
{
    struct table *t = T(f);
    long r;
    int st = 0;
    char c = '*';

    if (f->mode != IO) return 49;
    enter(f);
    if (t->nkeys && t->access != SEQUENTIAL && !put(f, t->key->a, t->key->b, f->size)) return 23;
    r = target(t, &st);
    if (!r || (st = locked(f, r, 0)) != 0) return st;
    if (!t->changed) t->changed = 1;
    t->got = 0;
    diskwrite(t->file, place(t, r), &c, 1);
    unlock(t, r, 0);
    return 0;
}

/* ---------------------------------------------------------------- from outside */
/* an error came back to here: a file status */
static int broken(struct file *f)
{
    struct table *t = T(f);
    int k, st = inlock && (failed == E_FILES || errno == 200) ? 53 : statusof(failed);          /* 200: OS-9 has no more paths for this program */

    inlock = 0;
    if (!t->shared) {
        if (failed == E_WRITE) { t->changed = 2; if (t->count > before) t->count = before; }
        return st;
    }
    t->changed = 0; t->version = -1;            /* what is in memory is forgotten */
    if (t->gated) {
        for (k = 0; k < t->nkeys; k++) { t->key[k].x->changed = 0; t->key[k].x->unused = 0; diskforget(t->key[k].x->file); diskunlock(t->key[k].x->file); }
        diskforget(t->file); diskunlock(t->file);
        t->gated = 0;
    }
    return st;
}

#define STATEMENT(what) int st; \
    do { if (setjmp(home)) st = broken(f); else { st = what; leave(f); } } while (st == 51 && again()); \
    lopt = 0; \
    if (st == 51) T(f)->got = 0; \
    return cb_result(f, st, how)

int cb_tnext(struct file *f, int how) { STATEMENT(tnext(f)); }
int cb_tread(struct file *f, int k, int how) { STATEMENT(tread(f, k)); }
int cb_tstart(struct file *f, int k, int rel, word size, int how) { STATEMENT(tstart(f, k, rel, size)); }
int cb_twrite(struct file *f, word size, int how) { STATEMENT(twrite(f, size)); }
int cb_trewrite(struct file *f, word size, int how) { STATEMENT(trewrite(f, size)); }
int cb_tdelete(struct file *f, int how) { STATEMENT(tdelete(f)); }

void cb_tunlock(struct file *f)
{
    if (f->mode && T(f)->file >= 0) unlock(T(f), 0L, 1);
    cb_result(f, f->mode ? 0 : 42, 0);
}
