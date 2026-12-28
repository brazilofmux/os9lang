/* STRING, UNSTRING, INSPECT. The compiler calls these one after another: see ../src/more.c */
#include "cb.h"

int cb_over, cb_at1;                    /* was there an overflow; the pointer */
static char *text;
static word size;

void cb_setint(char *p, struct field *f, int v)
{
    static struct field g = { F_COMP5, SIGNED, 2, 5, 0, 0 };

    cb_number(p, f, (char *)&v, &g);
}

void cb_addint(char *p, struct field *f, int v)
{
    static struct field g = { F_COMP5, SIGNED, 2, 5, 0, 0 };

    cb_n(32 + 11, p, f, (char *)&v, &g, 0, 0);
}

/* where s is in p: a pointer; or 0 */
static char *find(char *p, word n, char *s, word m)
{
    if (!m || m > n) return 0;
    for (n -= m - 1; n; n--, p++) if (*p == *s && memcmp(p, s, m) == 0) return p;
    return 0;
}

/* ---- STRING */
void cb_string(char *p, word n, int from)
{
    text = p; size = n; cb_at1 = from;
    cb_over = from < 1 || (word)from > n;
}

void cb_strfrom(char *p, word n, char *d, word m)
{
    char *e;
    word room1;

    if (cb_over) return;
    if (m && (e = find(p, n, d, m)) != 0) n = e - p;
    room1 = size - (cb_at1 - 1);
    if (n > room1) { n = room1; cb_over = 1; }
    memmove(text + (cb_at1 - 1), p, n);
    cb_at1 += n;
}

/* ---- UNSTRING */
#define DELIMS 60
static struct { char *p; word n; uchar all; } delims[DELIMS];
static int ndelims;
static char *delim;                     /* what was found, and how many characters were before it */
static word ndelim, count;

void cb_unstring(char *p, word n, int from)
{
    text = p; size = n; cb_at1 = from; ndelims = 0;
    cb_over = from < 1 || (word)from > n;
}

void cb_undelim(int all, char *p, word n)
{
    delims[ndelims].p = p; delims[ndelims].n = n; delims[ndelims++].all = all;
}

static struct field some = { F_ALNUM, 0, 0, 0, 0, 0 };

/* the next one. 0: there is nothing more */
int cb_uninto(char *to, struct field *f)
{
    char *p, *e, *q;
    word n;
    int k;

    if (cb_over || (word)cb_at1 > size) return 0;
    p = text + (cb_at1 - 1); e = text + size;
    delim = 0; ndelim = 0;
    if (!ndelims) {
        n = ISNUM(f) ? f->digits : f->size;
        if (n > (word)(e - p)) n = e - p;
        q = p + n;
    } else {
        for (q = p; q < e; q++) {
            for (k = 0; k < ndelims; k++) if (*q == *delims[k].p && delims[k].n <= (word)(e - q) && memcmp(q, delims[k].p, delims[k].n) == 0) goto found;
        }
        k = -1;
found:
        n = q - p;
        if (k >= 0) {
            delim = q; ndelim = delims[k].n;
            do q += delims[k].n; while (delims[k].all && delims[k].n <= (word)(e - q) && memcmp(q, delims[k].p, delims[k].n) == 0);
        }
    }
    count = n;
    cb_at1 = q - text + 1;
    some.size = n;
    if (n) cb_move(to, f, p, &some);
    else if (ISNUM(f) || f->type == F_NED) { some.size = 1; cb_move(to, f, "0", &some); }
    else { some.size = 1; cb_move(to, f, " ", &some); }
    return 1;
}

void cb_undelin(char *to, struct field *f)
{
    some.size = ndelim ? ndelim : 1;
    cb_move(to, f, ndelim ? delim : ISNUM(f) ? "0" : " ", &some);
}
int cb_uncount(void) { return count; }
int cb_unend(void) { return cb_over || (word)cb_at1 <= size; }

/* ---- INSPECT */
struct inspect { uchar kind, done; word lo, hi, next, count; char *s, *r; word n; };
static struct inspect *all = 0;
static int nall, room1 = 0;
static char *signat;                    /* where a sign was that has no place of its own, or 0 */
static uchar *table;                    /* CONVERTING */

void cb_inspect(char *p, struct field *f)
{
    text = p; size = f->size; nall = 0; signat = 0; table = 0;
    if (f->type != F_DISP || !(f->flags & SIGNED)) return;
    if (f->flags & SEPARATE) { size--; if (f->flags & LEADING) text++; return; }
    p += f->flags & LEADING ? 0 : size - 1;
    if (*p & 0x40) { signat = p; *p &= ~0x40; }
}

static struct inspect *another(int kind, char *s, word n)
{
    struct inspect *q;

    if (nall == room1) {
        room1 += 6;
        all = (struct inspect *)realloc((char *)all, room1 * sizeof(struct inspect));
        if (!all) _fail(9);
    }
    q = all + nall++;
    q->kind = kind; q->done = 0; q->lo = q->next = q->count = 0; q->hi = size;
    q->s = s; q->n = kind ? n : 1; q->r = 0;
    return q;
}

void cb_intally(int kind, char *s, word n) { another(kind, s, n); }

/* one character for a longer text: a figurative constant, again and again */
static char *aslong(char *r, word m, word n)
{
    char *q;

    if (m == n) return r;
    if (m != 1) _fail(10);
    q = cb_room(n);
    memset(q, *r, n);
    return q;
}

void cb_inby(int kind, char *s, word n, char *r, word m) { another(kind, s, n)->r = aslong(r, m, kind ? n : 1); }

void cb_inconv(char *s, word n, char *r, word m)
{
    word k;

    r = aslong(r, m, n);
    table = (uchar *)cb_room(256);
    for (k = 0; k < 256; k++) table[k] = k;
    while (n--) table[s[n] & 255] = r[n];
    another(0, 0, 0);
}

/* BEFORE, AFTER INITIAL, for the last one */
void cb_inpart(int after, char *s, word n)
{
    struct inspect *q = all + nall - 1;
    char *p = find(text, size, s, n);

    if (after) q->lo = q->next = p ? p - text + n : size;
    else if (p) q->hi = p - text;
}

void cb_indo(void)
{
    word i, k;
    struct inspect *q;

    if (table) for (k = all->lo; k < all->hi; k++) text[k] = table[text[k] & 255];
    else for (i = 0; i < size; ) {
        for (q = all, k = nall; k; k--, q++) {
            if (i < q->lo || i >= q->hi || q->n > q->hi - i) continue;
            if (q->kind) {
                if (q->kind == 2 && i != q->next) continue;
                if (q->kind == 3 && q->done) continue;
                if (text[i] != *q->s || (q->n > 1 && memcmp(text + i, q->s, q->n) != 0)) continue;
            }
            q->count++; q->done = 1;
            if (q->r) memcpy(text + i, q->r, q->n);
            i += q->n;
            q->next = i;
            break;
        }
        if (!k) i++;
    }
    if (signat) *signat |= 0x40;
}
int cb_incount(int k) { return all[k].count; }

/* a number's digits without its sign */
char *cb_unsigned(char *p, struct field *f, char *to) { cb_get(to, p, f); return to; }
