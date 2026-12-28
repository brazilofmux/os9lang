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

static jmp_buf home;
static int failed;
static struct file *opened = 0;
static uchar ends = 0;

void error(int e) { failed = e; longjmp(home, 1); }

/* what an error of the two others is */
static int statusof(int e)
{
    switch (e) {
    case E_INUSE: return 61;
    case E_NOFILE: case E_CREATE: return cb_error(30);
    case E_NOTDBF: case E_NDX: return 39;
    case E_READONLY: return 37;
    }
    return e == E_WRITE ? cb_error(30) : 30;
}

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
        if (t->state == ON) memcpy(t->low, key, x->len);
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
    for (f = opened; f; f = T(f)->next) settle(f);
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
static void oldtable(struct file *f)
{
    struct table *t = T(f);
    struct column *c = t->col;
    char h[32];
    int k, n, l;
    long size;

    t->file = diskopen(tname, f->mode == INPUT ? 0 : 4);
    if (f->mode != INPUT && readonly(t->file)) error(E_READONLY);
    size = disksize(t->file);
    if (size < 33) error(E_NOTDBF);
    diskread(t->file, 0L, h, 32);
    t->head = low(h + 8); l = low(h + 10); t->count = low(h + 4) | (long)low(h + 6) << 16;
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

    x->file = diskopen(name, f->mode == INPUT ? 0 : 4);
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

void cb_topen(struct file *f, int mode)
{
    static struct file *g;              /* (static: errors come back here) */
    static int st, k, new;
    static char name[90];
    struct table *t = T(f);
    char *s;

    f->tried = mode;
    if (f->mode) { cb_result(f, 41, 0); return; }
    if (f->locked) { cb_result(f, 38, 0); return; }
    f->eof = 0; errno = 0; st = 0; g = f;
    t->ref = t->written = t->changed = 0; t->got = t->rec = t->count = 0; t->state = FIRST;
    t->file = -1;
    s = cb_filename(f);
    if (!*s) { cb_result(f, 31, 0); return; }
    naming(tname, s, -1);
    if (!ends) { ends = 1; initdisk(); atexit(finish); cb_idle = idle; }
    /* OS-9 keeps others away from a file that is changed, but not this program */
    for (g = opened; g; g = T(g)->next) if ((mode != INPUT || g->mode != INPUT) && strcmp(NAMEOF(T(g)), tname) == 0) { cb_result(f, 61, 0); return; }
    g = f;
    new = mode == OUTPUT;
    if (!new && !exists(tname)) {
        if (!(f->flags & OPTIONAL)) { cb_result(f, 35, 0); return; }
        st = 5;
        if (mode == INPUT) { f->eof = 1; f->mode = mode; cb_result(f, 5, 0); return; }
        new = 1;
    }
    f->mode = mode;
    if (setjmp(home)) { st = statusof(failed); goto bad; }
    if (new) newtable(g); else oldtable(g);
    t = T(g);
    t->buf = malloc(2 * t->length + 3 * KEY + strlen(tname) + 1);
    if (!t->buf) error(E_MEMORY);
    t->old = t->buf + t->length; t->poskey = t->old + t->length; t->low = t->poskey + KEY; t->last = t->low + KEY;
    strcpy(NAMEOF(t), tname);
    columns(t);
    for (k = 0; k < T(g)->nkeys; k++) {
        naming(name, tname, k);
        anindex(T(g), T(g)->key + k);
        if (new || !exists(name)) anewindex(T(g), T(g)->key + k, name);
        else oldindex(g, T(g)->key + k, name);
    }
    t = T(g);
    if (mode == INPUT) for (k = 0; k < t->nkeys; k++) indexsettle(t->key[k].x);         /* one that was not there */
    if (mode == EXTEND && !t->nkeys) while (t->count && !live(t, t->count)) t->count--;      /* it goes on behind the last one that is there */
    if (mode == EXTEND && t->nkeys) {
        long r = treeend(t->key->x, 1);

        while (r && !live(t, r)) r = treestep(t->key->x, -1);
        if (r) { treekey(t->key->x, t->last); t->written = 1; }
    }
    t->next = opened; opened = g;
    cb_result(g, st, 0);
    return;
bad:
    release(T(g));
    g->mode = 0;
    cb_result(g, st, 0);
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
static int broken(struct file *f, int how)
{
    struct table *t = T(f);

    if (failed == E_WRITE) { t->changed = 2; if (t->count > before) t->count = before; }
    return cb_result(f, statusof(failed), how);
}
#define BEGIN(f, how) before = T(f)->count; if (setjmp(home)) return broken(f, how)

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
static int deliver(struct file *f, long r, int how)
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
    return cb_result(f, st, how);
}

/* READ in order */
int cb_tnext(struct file *f, int how)
{
    struct table *t = T(f);
    struct ndx *x;
    long r;

    if (f->mode != INPUT && f->mode != IO) return cb_result(f, 47, how);
    t->got = 0;
    if (t->file < 0 || t->state == NOWHERE) {   /* one that is not there: the end is said once */
        if (f->eof != 1) return cb_result(f, 46, how);
        goto end;
    }
    BEGIN(f, how);
    if (!t->nkeys) {
        r = t->state == FIRST ? 1 : t->state == ON ? t->rec + 1 : t->rec;
        while (r <= t->count && !live(t, r)) r++;
        if (r > t->count) goto end;
        if (!relkey(t, r)) { t->state = ON; t->rec = r; return cb_result(f, 14, how); }
        return deliver(f, r, how);
    }
    x = t->key[t->ref].x;
    if (t->state == FIRST) r = treeend(x, 0);
    else {
        r = t->rec;
        if (r && (x->at != r || x->between)) treefind(x, t->poskey, r);
        if (t->state == ON) r = treestep(x, 1);
    }
    while (r && !live(t, r)) r = treestep(x, 1);
    if (r) return deliver(f, r, how);
end:
    f->eof = 2; t->state = NOWHERE;
    return cb_result(f, 10, how);
}

/* READ the one with key k as it is in the record, or RELATIVE KEY */
int cb_tread(struct file *f, int k, int how)
{
    struct table *t = T(f);
    struct tkey *q = t->key + k;
    long r;

    if (f->mode != INPUT && f->mode != IO) return cb_result(f, 47, how);
    t->got = 0; t->state = NOWHERE; f->eof = 0;
    if (t->file < 0) return cb_result(f, 23, how);
    BEGIN(f, how);
    if (!t->nkeys) {
        r = cb_long(t->rel, t->relf);
        if (!live(t, r)) return cb_result(f, 23, how);
        return deliver(f, r, how);
    }
    if (!put(f, q->a, q->b, f->size)) return cb_result(f, 23, how);
    KEYOF(t, q, t->buf, t->low);
    r = another(t, q, t->low, 0L, (long *)0);
    if (!r) return cb_result(f, 23, how);
    t->ref = k;
    return deliver(f, r, how);
}

/* START. rel: 0 =, 1 >, 2 >=, 3 <, 4 <=; so much of the key is compared */
int cb_tstart(struct file *f, int k, int rel, word size, int how)
{
    struct table *t = T(f);
    struct tkey *q = t->key + k;
    struct ndx *x;
    long r;
    int n, by = rel >= 3 ? -1 : 1;

    if (f->mode != INPUT && f->mode != IO) return cb_result(f, 47, how);
    t->got = 0; t->state = NOWHERE; f->eof = 0;
    if (t->file < 0) return cb_result(f, 23, how);
    BEGIN(f, how);
    if (!t->nkeys) {
        r = cb_long(t->rel, t->relf);
        if (rel == 1) r++; else if (rel == 3) r--;
        if (rel) {
            if (by > 0 && r < 1) r = 1;
            if (by < 0 && r > t->count) r = t->count;
            while (r >= 1 && r <= t->count && !live(t, r)) r += by;
        }
        if (!live(t, r)) return cb_result(f, 23, how);
        t->rec = r; t->state = AHEAD;
        return cb_result(f, 0, how);
    }
    if (!put(f, q->a, q->b, f->size)) return cb_result(f, 23, how);
    n = keychars(t, q, t->buf, t->low, size);
    x = q->x;
    r = treeseek(x, t->low, n, rel == 1 || rel == 4);
    if (by < 0) r = r ? treestep(x, -1) : treeend(x, 1);
    while (r && !live(t, r)) r = treestep(x, by);
    if (!r || (!rel && !treesame(x, t->low, n))) return cb_result(f, 23, how);
    t->ref = k; t->rec = r; t->state = AHEAD;
    treekey(x, t->poskey); memcpy(t->low, t->poskey, x->len);
    return cb_result(f, 0, how);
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

int cb_twrite(struct file *f, word size, int how)
{
    struct table *t = T(f);
    char key[KEY], key2[KEY];
    long r, had = 0;
    int k, st = 0;

    if (f->mode == IO ? t->access == SEQUENTIAL : f->mode != OUTPUT && f->mode != EXTEND) { t->got = 0; return cb_result(f, 48, how); }
    BEGIN(f, how);
    if (!t->nkeys) {
        if (t->access == SEQUENTIAL) { r = t->count + 1; if (!relkey(t, r)) return cb_result(f, 24, how); }
        else {
            r = cb_long(t->rel, t->relf);
            if (r < 1 || r > (0x7fffffffL - t->head) / t->length) return cb_result(f, 24, how);
            if (live(t, r)) return cb_result(f, 22, how);
        }
        if (!put(f, 0, t->n - 1, size)) return cb_result(f, 44, how);
        *t->buf = ' ';
        if (!t->changed) t->changed = 1;
        if (r > t->count + 1) {
            memset(t->old, ' ', t->length); *t->old = '*';
            while (t->count + 1 < r) { diskwrite(t->file, place(t, t->count + 1), t->old, t->length); t->count++; }
        }
        diskwrite(t->file, place(t, r), t->buf, t->length);
        if (r > t->count) t->count = r;
        return cb_result(f, 0, how);
    }
    if (!put(f, 0, t->n - 1, size)) return cb_result(f, 44, how);
    *t->buf = ' ';
    if (t->access == SEQUENTIAL) {
        KEYOF(t, t->key, t->buf, key);
        if (t->written && memcmp(key, t->last, t->key->x->len) <= 0) return cb_result(f, 21, how);
    }
    st = allowed(t, 0L, &had);
    if (st > 2) return cb_result(f, st, how);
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
    return cb_result(f, st, how);
}

/* the record that REWRITE and DELETE are for; or 0, and st says why. Its number is as READ found it, or the key in buf says it */
static long target(struct table *t, int *st)
{
    char key[KEY];
    long r;

    if (t->access == SEQUENTIAL) { if (!t->got) *st = 43; return t->got; }
    if (!t->nkeys) { r = cb_long(t->rel, t->relf); if (!live(t, r)) r = 0; }
    else {
        KEYOF(t, t->key, t->buf, key);
        r = another(t, t->key, key, 0L, (long *)0);
    }
    if (!r) *st = 23;
    return r;
}

int cb_trewrite(struct file *f, word size, int how)
{
    struct table *t = T(f);
    char key[KEY], key2[KEY];
    long r;
    int k, st = 0;

    if (f->mode != IO) return cb_result(f, 49, how);
    BEGIN(f, how);
    k = put(f, 0, t->n - 1, size);
    *t->buf = ' ';
    r = target(t, &st);
    t->got = 0;
    if (!r) return cb_result(f, st, how);
    if (!k) return cb_result(f, 44, how);
    if (t->nkeys) {
        diskread(t->file, place(t, r), t->old, t->length);
        if (t->access == SEQUENTIAL) {
            KEYOF(t, t->key, t->buf, key); KEYOF(t, t->key, t->old, key2);
            if (memcmp(key, key2, t->key->x->len)) return cb_result(f, 21, how);
        }
        st = allowed(t, r, (long *)0);
        if (st > 2) return cb_result(f, st, how);
        for (k = 1; k < t->nkeys; k++) {
            KEYOF(t, t->key + k, t->buf, key); KEYOF(t, t->key + k, t->old, key2);
            if (!memcmp(key, key2, t->key[k].x->len)) continue;
            removekey(t, k, key2, r);
            insert(t, k, key, r);
        }
    }
    if (!t->changed) t->changed = 1;
    diskwrite(t->file, place(t, r), t->buf, t->length);
    return cb_result(f, st, how);
}

int cb_tdelete(struct file *f, int how)
{
    struct table *t = T(f);
    long r;
    int st = 0;
    char c = '*';

    if (f->mode != IO) return cb_result(f, 49, how);
    BEGIN(f, how);
    if (t->nkeys && t->access != SEQUENTIAL && !put(f, t->key->a, t->key->b, f->size)) return cb_result(f, 23, how);
    r = target(t, &st);
    if (!r) return cb_result(f, st, how);
    if (!t->changed) t->changed = 1;
    t->got = 0;
    diskwrite(t->file, place(t, r), &c, 1);
    return cb_result(f, 0, how);
}
