/* Sorting keys with their record numbers, for INDEX and SORT: as many as there is room for at once, then runs in a file, that is, mostly in
 * the cache. The number is part of what is compared, so what is the same stays in order */
#include "xb.h"
#include "table.h"
#include "ndx.h"

#ifdef OS9
char *_sbrk(int n);
#endif
#define WAYS 16
static char *buf = 0;                   /* entries of w bytes, then their places */
static unsigned short *places, *spare;
static int w, room2, n;                 /* room2: how many there is room for */
static int file = -1, file2 = -1;       /* the second one: see sortend */
static i32 total, from, done1;          /* total: how much is in the file, in runs of length; from: where that begins there. All in bytes */
static i32 length;
static i32 at[WAYS], stop[WAYS];
static unsigned short order1[WAYS];     /* which run has the next one, the one after it ... */
static int ways, given;
char *sorttemp = "xbsort.tmp";          /* (COBOL has other names) */

static byte made = 0;                   /* the file is there */
static char *second(void)               /* its name */
{
    static char s[92];

    strcpy(s, sorttemp); s[strlen(s) - 1] = '2';
    return s;
}

void sortdone(void)
{
    if (buf) free(buf);
    buf = 0;
    if (file >= 0) { diskclose(file); file = -1; }
    if (file2 >= 0) { diskclose(file2); file2 = -1; remove(second()); }
    if (made) { remove(sorttemp); made = 0; }
}

void sortbegin(int k)
{
    int size;

    sortdone();
    w = k + 4;
    size = 8192;
#ifdef OS9
    {                                   /* the stack will need some of what is free now */
        char here;
        unsigned free1 = &here - _sbrk(0);

        if (free1 < 8192 + 2048) size = free1 < 1536 + 2048 ? 1536 : free1 - 2048;
    }
#endif
    for (; !(buf = malloc(size)); size -= 512) if (size < 1536) error(E_MEMORY);
    if (size > 2560) { free(buf); buf = malloc(size -= 1024); }         /* others need some, too */
    room2 = size / (w + 2 * sizeof *places);
    places = (unsigned short *)(buf + (room2 * w + 1 & ~1));
    if ((char *)(places + 2 * room2) > buf + size) room2--;
    spare = places + room2;
    n = 0; total = 0; from = 0; given = 0; ways = 0;
}

/* the places in order: runs of 1, 2, 4 ... are merged; what is in order already costs one look at each two runs */
static void sort1(void)
{
    unsigned short *a = places, *b = spare, *t;
    int k, i, j, m, e, size;

    for (k = 0; k < n; k++) a[k] = k * w;
    for (size = 1; size < n; size += size) {
        for (k = 0; k < n; k = e) {
            m = n - k > size ? k + size : n; e = n - m > size ? m + size : n;
            if (m == e || memcmp(buf + a[m - 1], buf + a[m], w) < 0) { memcpy(b + k, a + k, (e - k) * sizeof *a); continue; }
            for (t = b + k, i = k, j = m; i < m && j < e; ) *t++ = memcmp(buf + a[i], buf + a[j], w) < 0 ? a[i++] : a[j++];
            if (i < m) memcpy(t, a + i, (m - i) * sizeof *a); else memcpy(t, a + j, (e - j) * sizeof *a);
        }
        t = a; a = b; b = t;
    }
    places = a; spare = b;
}

static void run1(void)                  /* what is there becomes a run in the file */
{
    int k;

    sort1();
    if (file < 0) { file = diskopen(sorttemp, 2); made = 1; }
    for (k = 0; k < n; k++) { diskwrite(file, total, buf + places[k], w); total += w; }
    n = 0;
}

void sortput(char *key, i32 rec)
{
    char *s = buf + n * w;

    memcpy(s, key, w - 4); s += w - 4;
#ifdef OS9
    *(i32 *)s = rec;                    /* (the highest byte is the first one) */
#else
    s[0] = rec >> 24; s[1] = rec >> 16; s[2] = rec >> 8; s[3] = rec;
#endif
    if (++n == room2) { if (!total) length = (i32)n * w; run1(); }
}

/* ---------------------------------------------------------------- merging */
static int more(int r)                  /* the next one of run r is in buf + r * w */
{
    if (at[r] == stop[r]) return 0;
    diskread(file, at[r], buf + r * w, w); at[r] += w;
    return 1;
}

static void enter1(int r, int k)        /* run r among the first k of order1 */
{
    int lo = 0, hi = k, m;

    while (lo < hi) { m = (lo + hi) >> 1; if (memcmp(buf + r * w, buf + order1[m] * w, w) < 0) hi = m; else lo = m + 1; }
    memmove(order1 + lo + 1, order1 + lo, (k - lo) * sizeof *order1);
    order1[lo] = r;
}

static void group(i32 first, i32 last)  /* the runs from there on, as many as go together */
{
    int r;

    for (ways = r = 0; r < WAYS && r < room2 && first < last; r++, first += length) {
        at[r] = first; stop[r] = last - first > length ? first + length : last;
        more(r); enter1(r, ways++);
    }
}

static int least(void)                  /* the run with the least one, or -1. next1 goes on */
{
    return ways ? order1[0] : -1;
}
static void next1(void)
{
    int r = order1[0];

    ways--;
    memmove(order1, order1 + 1, ways * sizeof *order1);
    if (more(r)) enter1(r, ways++);
}

/* What was merged goes behind the rest in the same file, and the next time to its beginning. A long file could not be twice as long (see roomfor
 * in disk.c), so then there is a second one, and they take turns */
#ifdef OS9
#define BIG 4194304L
#else
#define BIG 65536L                      /* (so that the tests here see it) */
#endif

void sortend(void)
{
    i32 k, to, together;
    int most = room2 < WAYS ? room2 : WAYS, r, out;

    if (!total) { sort1(); return; }
    if (n) run1();
    for (from = 0; total > length * most; from = to, length = together) {
        to = from ? 0L : total; together = length * most; out = file;
        if (total > BIG) { to = 0; if (file2 < 0) file2 = diskopen(second(), 2); out = file2; }
        for (done1 = to, k = from; k < from + total; k += together)
            for (group(k, from + total - k > together ? k + together : from + total); (r = least()) >= 0; next1()) { checkbreak(); diskwrite(out, done1, buf + r * w, w); done1 += w; }
        if (out != file) { file2 = file; file = out; }
    }
    group(from, from + total);
}

/* the next one: 0 after the last */
int sortnext(char *key, i32 *rec)
{
    char *s;
    int r;

    if (!total) {
        if (given == n) { sortdone(); return 0; }
        s = buf + places[given++];
    } else {
        if (given) next1();
        given = 1;
        if ((r = least()) < 0) { sortdone(); return 0; }
        s = buf + r * w;
    }
    memcpy(key, s, w - 4); s += w - 4;
#ifdef OS9
    *rec = *(i32 *)s;
#else
    *rec = (i32)(s[0] & 255) << 24 | (i32)(s[1] & 255) << 16 | (unsigned)((s[2] & 255) << 8 | (s[3] & 255));
#endif
    return 1;
}
