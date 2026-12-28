/* Functions. A number is on the stack of num.asm, as an argument and as a result; a text has its address and its size */
#include "cb.h"
#include <math.h>
#include <os9.h>

/* room for a text, until eleven others were made */
#define ROOMS 12
char *cb_room(word n)
{
    static char *rooms[ROOMS];
    static int last = 0;

    if (++last == ROOMS) last = 0;
    if (rooms[last]) free(rooms[last]);
    rooms[last] = malloc(n ? n : 1);
    if (!rooms[last]) _fail(9);
    return rooms[last];
}

static char *text(struct field *f, char *p, word n)
{
    f->type = F_ALNUM; f->flags = f->digits = 0; f->scale = 0; f->pic = 0;
    f->size = n;
    return p;
}

/* part of a field that has n characters from p on: len of them, or all, from the one with number from */
char *cb_part(char *p, word n, int from, int len, struct field *f)
{
    if (from < 1 || (word)from > n) _fail(10);
    n -= from - 1;
    if (len != -1) { if (len < 1 || (word)len > n) _fail(10); n = len; }
    return text(f, p + (from - 1), n);
}

/* a group with a table of n elements at its end, before: what is before that */
char *cb_upto(char *p, int n, word before, int max, word each, struct field *f)
{
    if (n < 0 || n > max) _fail(10);
    text(f, p, before + n * each);
    f->type = F_GROUP;
    return p;
}

/* what is on the stack, as a field with that many digits */
char *cb_digits(struct field *f)
{
    struct big *b = TOP;
    char *p = cb_room(MAXD), *q = p;
    int k, m, n = b->n > b->scale ? b->n : b->scale, scale = b->scale * 4;
    word w;

    for (k = n - 1; k >= 0 && q < p + 36; k--) {
        w = k < b->n ? b->w[k] : 0;
        if (q == p && !w && k >= b->scale) continue;
        q[0] = '0' + w / 1000; w %= 1000; q[1] = '0' + w / 100; w %= 100; q[2] = '0' + w / 10; q[3] = '0' + w % 10;
        q += 4;
    }
    scale -= (k + 1) * 4;                       /* (what had no room any more) */
    n = q - p;
    while (scale > 0 && n > 1 && p[n - 1] == '0') { scale--; n--; }
    for (m = 0; m < n - 1 && m < n - scale && p[m] == '0'; m++) ;
    if (!n) p[n++] = '0';
    p += m; n -= m;
    f->type = F_DISP; f->flags = 0; f->size = f->digits = n; f->scale = scale; f->pic = 0;
    if (b->neg) { p[n - 1] |= 0x40; f->flags = SIGNED; }
    cb_ws[1] -= sizeof(struct big);
    return p;
}

/* ---- numbers */
static struct big *push(void)
{
    struct big *b;

    cb_ws[1] += sizeof(struct big);
    b = TOP;
    b->neg = b->bad = b->scale = b->n = 0;
    return b;
}

void cb_whole(long v)
{
    struct big *b = push();

    if (v < 0) { b->neg = 0x40; v = -v; }
    while (v) { b->w[b->n++] = (word)(v % 10000); v /= 10000; }
}

static void drop(void) { cb_ws[1] -= sizeof(struct big); }
static void none(void) { struct big *b = TOP; b->neg = b->scale = b->n = 0; }

/* the whole number on top, and it goes */
static long poplong(void)
{
    struct big *b = TOP;
    long v = 0;
    int k;

    for (k = b->n - 1; k >= b->scale; k--) { if (v > 200000L) { v = 0; break; } v = v * 10000 + b->w[k]; }
    if (b->neg) v = -v;
    drop();
    return v;
}

/* without what is behind the point: was there something? */
static int whole(struct big *b)
{
    int k, some = 0;

    if (!b->scale) return 0;
    for (k = 0; k < b->scale && k < b->n; k++) if (b->w[k]) some = 1;
    if (b->n <= b->scale) b->n = 0;
    else { b->n -= b->scale; memmove((char *)b->w, (char *)(b->w + b->scale), b->n * sizeof(word)); }
    b->scale = 0;
    if (!b->n) b->neg = 0;
    return some;
}

static int iszero(struct big *b)
{
    int k;

    for (k = 0; k < b->n; k++) if (b->w[k]) return 0;
    return 1;
}

double cb_real(struct big *b);
void cb_fromreal(struct big *b, double d);
#define REAL(name, x) void name(void) { double d = cb_real(TOP); cb_fromreal(TOP, x); }
REAL(cbf_sin, sin(d))
REAL(cbf_cos, cos(d))
REAL(cbf_tan, tan(d))
REAL(cbf_atan, atan(d))
REAL(cbf_exp, exp(d))
REAL(cbf_exp10, pow(10.0, d))
void cbf_asin(void) { double d = cb_real(TOP); if (d < -1.0 || d > 1.0) none(); else cb_fromreal(TOP, asin(d)); }
void cbf_acos(void) { double d = cb_real(TOP); if (d < -1.0 || d > 1.0) none(); else cb_fromreal(TOP, acos(d)); }
void cbf_log(void) { double d = cb_real(TOP); if (d <= 0.0) none(); else cb_fromreal(TOP, log(d)); }
void cbf_log10(void) { double d = cb_real(TOP); if (d <= 0.0) none(); else cb_fromreal(TOP, log10(d)); }
void cbf_sqrt(void) { double d = cb_real(TOP); if (d < 0.0) none(); else cb_fromreal(TOP, sqrt(d)); }

static void constant(word *w)
{
    struct big *b = push();
    int k;

    b->n = 6; b->scale = 5;
    for (k = 0; k < 6; k++) b->w[k] = w[k];
}
void cbf_pi(void) { static word w[] = { 3846, 7932, 3589, 9265, 1415, 3 }; constant(w); }
void cbf_e(void) { static word w[] = { 3536, 452, 8459, 8182, 7182, 2 }; constant(w); }

void cbf_abs(void) { TOP->neg = 0; }
void cbf_sign(void) { struct big *b = TOP; int v = iszero(b) ? 0 : b->neg ? -1 : 1; drop(); cb_whole((long)v); }
void cbf_integer_part(void) { whole(TOP); }
void cbf_integer(void) { int neg = TOP->neg; if (whole(TOP) && neg) { cb_whole(1L); cb_n(32 + 2); } }
void cbf_fraction_part(void) { cb_n(32 + 7); whole(TOP); cb_n(32 + 2); }

/* a, b: a - b * (a / b as a whole number) */
void cbf_rem(void)
{
    struct big a, b;

    b = TOP[0]; a = TOP[-1];
    if (iszero(&b)) { drop(); none(); return; }
    cb_n(32 + 5); whole(TOP);
    *push() = b; cb_n(32 + 4);
    *push() = a; cb_n(32 + 3);                  /* a - what was there */
}

void cbf_mod(void)
{
    struct big b;

    b = *TOP;
    cbf_rem();
    if (!iszero(TOP) && !TOP->neg != !b.neg) { *push() = b; cb_n(32 + 1); }
}

void cbf_factorial(void)
{
    long n = poplong();

    cb_whole(n < 0 || n > 30 ? 0L : 1L);
    if (n > 30) n = 0;
    for (; n > 1; n--) { cb_whole(n); cb_n(32 + 4); }
}

void cbf_random(int seed)
{
    static long v = 1;
    struct big *b;
    double d;

    if (seed) v = labs(poplong()) % 2147483646L + 1;
    v = 16807 * (v % 127773L) - 2836 * (v / 127773L);
    if (v < 0) v += 2147483647L;
    d = v / 2147483647.0;
    b = push();
    cb_fromreal(b, d);
}

/* rate, periods */
void cbf_annuity(void)
{
    double n = cb_real(TOP), r;

    drop();
    r = cb_real(TOP);
    if (n < 1.0 || r < 0.0) { none(); return; }
    cb_fromreal(TOP, r == 0.0 ? 1.0 / n : r / (1.0 - pow(1.0 + r, -n)));
}

void cb_length(char *p, word n) { (void)p; cb_whole((long)n); }

/* ---- the days since the last one of 1600 */
static int before[] = { 0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334, 365 };
int cb_cmpx(char *a, word n, char *b, word m);
static int leap(int y) { return y % 4 == 0 && (y % 100 != 0 || y % 400 == 0); }
static long yearbegins(int y) { y -= 1601; return y * 365L + y / 4 - y / 100 + y / 400; }

static long ofday(int y, int d) { return y < 1601 || y > 9999 || d < 1 || d > 365 + leap(y) ? 0 : yearbegins(y) + d; }
void cbf_integer_of_day(void) { long v = poplong(); cb_whole(ofday((int)(v / 1000), (int)(v % 1000))); }
void cbf_integer_of_date(void)
{
    long v = poplong();
    int d = (int)(v % 100), m = (int)(v / 100 % 100), y = (int)(v / 10000), last;

    if (m < 1 || m > 12) v = 0;
    else {
        last = before[m] - before[m - 1] + (m == 2 && leap(y));
        v = d < 1 || d > last ? 0 : ofday(y, before[m - 1] + d + (m > 2 && leap(y)));
    }
    cb_whole(v);
}

/* the year, and which day of it is in *d; 0: there is none */
static int yearof(long n, int *d)
{
    int y;

    if (n < 1 || n > 3067671L) return 0;
    y = (int)(n / 366) + 1601;
    while (y < 9999 && yearbegins(y + 1) < n) y++;
    *d = (int)(n - yearbegins(y));
    return y;
}

void cbf_day_of_integer(void) { int d = 0, y = yearof(poplong(), &d); cb_whole(y * 1000L + d); }
void cbf_date_of_integer(void)
{
    int d = 0, y = yearof(poplong(), &d), m, l;

    if (!y) { cb_whole(0L); return; }
    l = leap(y);
    if (l && d == 60) { cb_whole(y * 10000L + 229); return; }
    if (l && d > 60) d--;
    for (m = 1; before[m] < d; m++) ;
    cb_whole(y * 10000L + m * 100L + (d - before[m - 1]));
}

/* ---- lists of numbers, or of texts. One can be asked for while another is made */
#define DEEP 8
struct atext { char *p; word n; uchar own; };       /* own: a copy */
int (*cb_comparing)(char *, word, char *, word) = cb_cmpx;      /* or by the program's order: alpha.c */
static struct { struct big *b; } all;
static int count = 0, size = 0;                 /* how many are there, and have room */
static int marks[DEEP], nmarks = 0;

void cb_list(void) { if (nmarks == DEEP) _fail(9); marks[nmarks++] = count; }

static void more(void)
{
    if (count == size) {
        size += 10;
        all.b = (struct big *)realloc((char *)all.b, size * sizeof(struct big));
        if (!all.b) _fail(9);
    }
    count++;
}
void cb_numbers(void) { more(); all.b[count - 1] = *TOP; drop(); }
/* (each has the place of a number) */
#define TEXT(k) (*(struct atext *)(all.b + (k)))
void cb_texts(char *p, word n) { more(); TEXT(count - 1).p = p; TEXT(count - 1).n = n; TEXT(count - 1).own = 0; }
/* what a function gave: its room could be needed again before the list is complete */
void cb_textof(char *p, word n)
{
    char *q = malloc(n ? n : 1);

    if (!q) _fail(9);
    memcpy(q, p, n);
    cb_texts(q, n); TEXT(count - 1).own = 1;
}

/* a with b */
static int compare(struct big *a, struct big *b)
{
    *push() = *a; *push() = *b;
    return cb_n(16);
}

/* the number of the largest, or the smallest; the first of them */
static int most(int largest, int istext)
{
    int k = marks[nmarks - 1], best = k, c;

    for (k++; k < count; k++) {
        c = istext ? cb_comparing(TEXT(k).p, TEXT(k).n, TEXT(best).p, TEXT(best).n) : compare(all.b + k, all.b + best);
        if (largest ? c > 0 : c < 0) best = k;
    }
    cb_comparing = cb_cmpx;
    return best;
}
static void endlist(void) { count = marks[--nmarks]; }

static void extreme(int largest) { int k = most(largest, 0); *push() = all.b[k]; endlist(); }
static void endtexts(void) { int k; for (k = marks[nmarks - 1]; k < count; k++) if (TEXT(k).own) free(TEXT(k).p); endlist(); }
static void place(int largest, int istext) { int k = most(largest, istext) - marks[nmarks - 1] + 1; if (istext) endtexts(); else endlist(); cb_whole((long)k); }
void cbf_max(void) { extreme(1); }
void cbf_min(void) { extreme(0); }
void cbf_ord_max(void) { place(1, 0); }
void cbf_ord_min(void) { place(0, 0); }
void cb_ordof(int largest) { place(largest, 1); }
char *cb_mostof(int largest, struct field *f) 
{
    int k = most(largest, 1);
    char *p = text(f, TEXT(k).p, TEXT(k).n);

    if (TEXT(k).own) p = memcpy(cb_room(f->size), p, f->size);
    endtexts();
    return p;
}

static void sum(void)
{
    int k;

    cb_whole(0L);
    for (k = marks[nmarks - 1]; k < count; k++) { *push() = all.b[k]; cb_n(32 + 1); }
}
static void by(int n) { cb_whole((long)n); cb_n(32 + 5); }
void cbf_sum(void) { sum(); endlist(); }
void cbf_mean(void) { sum(); by(count - marks[nmarks - 1]); endlist(); }
static void ends(int op) { int a = most(1, 0), b = most(0, 0); *push() = all.b[a]; *push() = all.b[b]; cb_n(32 + op); endlist(); }
void cbf_range(void) { ends(2); }
void cbf_midrange(void) { ends(1); by(2); }

void cbf_median(void)
{
    int first = marks[nmarks - 1], n = count - first, k, j;
    struct big t;

    for (k = first + 1; k < count; k++) {
        t = all.b[k];
        for (j = k; j > first && compare(&t, all.b + j - 1) < 0; j--) all.b[j] = all.b[j - 1];
        all.b[j] = t;
    }
    *push() = all.b[first + n / 2];
    if (!(n & 1)) { *push() = all.b[first + n / 2 - 1]; cb_n(32 + 1); by(2); }
    endlist();
}

void cbf_variance(void)
{
    int k, n = count - marks[nmarks - 1];
    struct big mean;

    sum(); by(n);
    mean = *TOP; drop();
    cb_whole(0L);
    for (k = marks[nmarks - 1]; k < count; k++) { *push() = all.b[k]; *push() = mean; cb_n(32 + 2); cb_n(32 + 7); cb_n(32 + 4); cb_n(32 + 1); }
    by(n);
    endlist();
}
void cbf_standard_deviation(void) { cbf_variance(); cbf_sqrt(); }

void cbf_present_value(void)
{
    int k = marks[nmarks - 1];
    double r = 1.0 + cb_real(all.b + k), p = 1.0, v = 0.0;

    if (r <= 0.0) { endlist(); push(); return; }
    for (k++; k < count; k++) { p = p * r; v = v + cb_real(all.b + k) / p; }
    endlist();
    push();
    cb_fromreal(TOP, v);
}

/* ---- text */
char *cbf_upper_case(char *p, word n, struct field *f)
{
    char *q = cb_room(n);
    word k;

    for (k = 0; k < n; k++) q[k] = p[k] >= 'a' && p[k] <= 'z' ? p[k] - 32 : p[k];
    return text(f, q, n);
}
char *cbf_lower_case(char *p, word n, struct field *f)
{
    char *q = cb_room(n);
    word k;

    for (k = 0; k < n; k++) q[k] = p[k] >= 'A' && p[k] <= 'Z' ? p[k] + 32 : p[k];
    return text(f, q, n);
}
char *cbf_reverse(char *p, word n, struct field *f)
{
    char *q = cb_room(n);
    word k;

    for (k = 0; k < n; k++) q[k] = p[n - 1 - k];
    return text(f, q, n);
}
/* how: 1 only blanks at the beginning, 2 at the end, 0 both. One stays if there is nothing else */
char *cbf_trim(char *p, word n, int how, struct field *f)
{
    if (how != 1) while (n > 1 && p[n - 1] == ' ') n--;
    if (how != 2) while (n > 1 && *p == ' ') { p++; n--; }
    return text(f, p, n);
}
char *cbf_char(int n, struct field *f)
{
    char *q = cb_room(1);

    *q = n < 1 || n > 256 ? 0 : n - 1;
    return text(f, q, 1);
}
void cbf_ord(char *p, word n) { (void)n; cb_whole((*p & 255) + 1L); }

static void two(char *p, int n) { p[0] = '0' + n / 10 % 10; p[1] = '0' + n % 10; }
char *cbf_current_date(struct field *f)
{
    char *q = cb_room(21);
    uchar t[6];

    _now(t);
    memset(q, '0', 21);
    two(q, 19 + t[0] / 100); two(q + 2, t[0]); two(q + 4, t[1]); two(q + 6, t[2]);
    two(q + 8, t[3]); two(q + 10, t[4]); two(q + 12, t[5]);
    return text(f, q, 21);
}

/* a number out of a text, with a currency sign (its size is m) if m is not 0: spaces, sign, digits, point; the sign can be behind, or CR, DB */
static void numval(char *p, word n, char *c, word m)
{
    char d[MAXD];
    int digits = 0, scale = 0, point = 0, neg = 0;
    char *e = p + n;
    struct field f;

    memset(d, '0', MAXD);
    while (p < e) {
        if (m && (word)(e - p) >= m && memcmp(p, c, m) == 0) { p += m; continue; }
        if (*p >= '0' && *p <= '9') {
            if (digits < 36) { if (digits || *p != '0') d[digits++] = *p; if (point) scale++; }
        }
        else if (*p == POINT) point = 1;
        else if (*p == '-' || *p == 'C' || *p == 'c' || *p == 'D' || *p == 'd') neg = 1;
        p++;
    }
    if (!digits) { push(); return; }
    f.type = F_DISP; f.flags = SIGNED; f.size = f.digits = digits; f.scale = scale; f.pic = 0;
    if (neg) d[digits - 1] |= 0x40;
    cb_n(32, d, &f);
}
void cbf_numval(char *p, word n) { numval(p, n, "", 0); }
void cbf_numval_c(char *p, word n, char *c, word m)
{
    while (m && c[m - 1] == ' ') m--;
    while (m && *c == ' ') { c++; m--; }
    numval(p, n, c, m);
}
