/* Fields: a number's digits from it, and into it; MOVE; comparing */
#include "cb.h"

#define MINUS 0x40                      /* in the last digit, or the first */

/* 10 to the power of n, for n to 9 */
static long tens[] = { 1L, 10L, 100L, 1000L, 10000L, 100000L, 1000000L, 10000000L, 100000000L, 1000000000L };

/* the digits of n words, the highest first, which are 0 then */
static void decimal(char *d, int n, word *w, int words)
{
    word r;
    long v;
    int k;

    if (words == 2 && !(w[0] & 0x8000)) {       /* (what most are) */
        v = *(long *)w;
        while (v > 32767) { d[--n] = '0' + (int)(v % 10); v /= 10; if (!n) return; }
        r = (word)v;
        while (n) { d[--n] = '0' + r % 10; r /= 10; }
        return;
    }
    if (words == 1) { r = *w; while (n) { d[--n] = '0' + r % 10; r /= 10; } return; }
    while (n) {
        for (r = 0, k = 0; k < words; k++) {
            v = (long)r << 16 | w[k];
            w[k] = (word)(v / 10);
            r = (word)(v % 10);
        }
        d[--n] = '0' + r;
    }
}

static void negate(word *w, int n)
{
    int carry = 1;

    while (n--) { w[n] = ~w[n] + carry; if (w[n]) carry = 0; }
}

/* the digits of a field, as many as it has, and whether it is below 0. What is no digit counts as its last four bits */
int cb_get(char *d, char *p, struct field *f)
{
    int n = f->digits, neg = 0, k, c;
    word w[4];

    switch (f->type) {
    case F_DISP:
        if (f->flags & SEPARATE) {
            neg = (f->flags & LEADING ? *p++ : p[n]) == '-';
            memcpy(d, p, n);
        } else {
            memcpy(d, p, n);
            if (f->flags & SIGNED) {
                k = f->flags & LEADING ? 0 : n - 1;
                neg = d[k] & MINUS;
            }
        }
        for (k = 0; k < n; k++) if ((c = d[k]) < '0' || c > '9') d[k] = '0' + (c & 15) % 10;
        return neg != 0;
    case F_COMP: case F_COMP5:
        k = f->size / 2;
        memcpy((char *)w, p, f->size);
        if (f->flags & SIGNED && w[0] & 0x8000) { neg = 1; negate(w, k); }
        decimal(d, n, w, k);
        return neg;
    case F_PACK:
        k = f->size * 2 - 1;            /* the digits that there is room for */
        if (k > n) { k = 1; } else k = 0;
        for (; n; n--, k++) { c = p[k >> 1]; *d++ = '0' + (k & 1 ? c & 15 : c >> 4 & 15); }
        c = p[k >> 1] & 15;
        return c == 13 || c == 11;
    }
    return 0;
}

static int nought(char *d, int n)
{
    while (n--) if (*d++ != '0') return 0;
    return 1;
}

/* d, as many digits as the field has, into it. No minus where there is no room for one, */
void cb_put(char *p, struct field *f, char *d, int neg)
{
    int n = f->digits, k;
    word w[4], c;
    long v;

    if (!(f->flags & SIGNED)) neg = 0;
    switch (f->type) {
    case F_DISP:
        if (f->flags & SEPARATE) {
            if (f->flags & LEADING) *p++ = neg ? '-' : '+'; else p[n] = neg ? '-' : '+';
            memcpy(p, d, n);
        } else {
            memcpy(p, d, n);
            if (neg) p[f->flags & LEADING ? 0 : n - 1] |= MINUS;
        }
        break;
    case F_COMP: case F_COMP5:
        k = f->size / 2;
        w[0] = w[1] = w[2] = w[3] = 0;
        while (n--) {
            c = *d++ - '0';
            if (k == 1) { w[0] = w[0] * 10 + c; continue; }
            for (k--; k >= 0; k--) { v = (long)w[k] * 10 + c; w[k] = (word)v; c = (word)(v >> 16); }
            k = f->size / 2;
        }
        if (neg) negate(w, k);
        memcpy(p, (char *)w, f->size);
        break;
    case F_PACK:
        k = f->size * 2 - 1 > n;
        memset(p, 0, f->size);
        for (; n; n--, k++) { c = *d++ & 15; p[k >> 1] |= k & 1 ? c : c << 4; }
        p[k >> 1] |= neg ? 13 : f->flags & SIGNED ? 12 : 15;
        break;
    }
}

/* n digits, of which scale are behind the point, from others: what does not fit is lost on both sides */
void cb_align(char *to, int n, int scale, char *from, int m, int scale2)
{
    int k = (m - scale2) - (n - scale);         /* from's first that has a place in to */

    if (k > 0) { from += k; m -= k; } else while (k < 0 && n) { *to++ = '0'; n--; k++; }
    if (m < 0) m = 0;
    if (m > n) m = n;
    memcpy(to, from, m);
    memset(to + m, '0', n - m);
}

/* a number out of text: blanks, a sign, digits, a point; CR and DB, too, for it can be an edited field. Anything else: 0. Below 0? */
int cb_text(char *d, int n, int scale, char *s, int len)
{
    int neg = 0, ints = 0, k, c, points = 0, at;

    memset(d, '0', n);
    for (k = 0; k < len; k++) {
        c = s[k];
        if (c == '.') break;
        if (c >= '0' && c <= '9') ints++;
    }
    at = n - scale - ints;                      /* the place of the first digit */
    for (k = 0; k < len; k++) {
        c = s[k];
        if (c >= '0' && c <= '9') { if (at >= 0 && at < n) d[at] = c; at++; }
        else if (c == '-') neg = 1;
        else if (c == '.') { if (points++) break; }
        else if (c == 'C' && k + 1 < len && s[k + 1] == 'R') { neg = 1; k++; }
        else if (c == 'D' && k + 1 < len && s[k + 1] == 'B') { neg = 1; k++; }
        else if (c != ' ' && c != ',' && c != '+' && c != '$' && c != '*' && c != '/' && c != 0) break;
    }
    if (k < len) { memset(d, '0', n); return 0; }
    return neg;
}

/* text into n characters, blanks behind it */
void cb_pad(char *to, word n, char *from, word m)
{
    if (m >= n) { memmove(to, from, n); return; }
    memmove(to, from, m);
    memset(to + m, ' ', n - m);
}

void cb_fill(char *to, word n, int c) { memset(to, c, n); }

/* ALL "text" */
void cb_all(char *to, word n, char *s, word m)
{
    word k;

    for (k = 0; n; n--) { *to++ = s[k]; if (++k == m) k = 0; }
}

/* text into the places of an edited one */
static void insert(char *to, struct field *f, char *s, word m)
{
    char *p;

    for (p = f->pic; *p; p++) {
        if (*p == 'B') *to++ = ' ';
        else if (*p == '0' || *p == '/' || *p == ',') *to++ = *p;
        else if (m) { *to++ = *s++; m--; }
        else *to++ = ' ';
    }
}

void cb_move(char *to, struct field *tf, char *from, struct field *ff)
{
    char d[MAXD], e[MAXD], t[MAXD + 2];
    int neg, n, k;
    word m = ff->size;

    if (tf->type == F_GROUP || ff->type == F_GROUP) {
        if (ISNUM(tf) || tf->type == F_NED || tf->type == F_ANED || tf->type == F_GROUP || ff->type == F_GROUP) { cb_pad(to, tf->size, from, m); return; }
    }
    if (ISNUM(ff)) {
        neg = cb_get(d, from, ff);
        if (tf->type >= F_NED) {
            cb_align(e, tf->digits, tf->scale, d, ff->digits, ff->scale);
            if (tf->type == F_NED) cb_edit(to, tf, e, neg); else cb_put(to, tf, e, neg);
            return;
        }
        n = ff->digits;                         /* as text: the digits alone */
        for (k = ff->scale; k < 0; k++) d[n++] = '0';
        from = d; m = n;
    } else if (tf->type >= F_NED) {
        n = tf->digits;
        k = tf->scale;
        if (m > 255) m = 255;
        if (ff->type == F_NED && ff->scale && !memchr(from, '.', m)) k -= ff->scale;       /* V or P in its picture */
        neg = cb_text(e, n, k, from, m);
        if (tf->type == F_NED) cb_edit(to, tf, e, neg); else cb_put(to, tf, e, neg);
        return;
    }
    if (tf->type == F_ANED) { insert(to, tf, from, m); return; }
    if (tf->flags & JUST) {
        n = tf->size;
        if (m >= n) memmove(to, from + (m - n), n);
        else { memmove(to + (n - m), from, m); memset(to, ' ', n - m); }
        return;
    }
    cb_pad(to, tf->size, from, m);
}

/* ---- comparing: below 0, 0, above 0 */
int cb_cmpn(char *a, struct field *f, char *b, struct field *g)
{
    char d[MAXD], e[MAXD], x[2 * MAXD], y[2 * MAXD];
    int m, n, s, neg = cb_get(d, a, f), neg2 = cb_get(e, b, g);

    n = f->digits; m = g->digits;
    if (f->scale == g->scale && n == m) s = memcmp(d, e, n);
    else {
        s = f->scale > g->scale ? f->scale : g->scale;
        if (s < 0) s = 0;
        if (n - f->scale > m - g->scale) m = n - f->scale; else m -= g->scale;
        if (m < 0) m = 0;
        n = m + s;
        cb_align(x, n, s, d, f->digits, f->scale);
        cb_align(y, n, s, e, g->digits, g->scale);
        s = memcmp(x, y, n);
        if (neg != neg2 && nought(x, n) && nought(y, n)) return 0;
        goto signs;
    }
    if (neg != neg2 && s == 0 && nought(d, n)) return 0;
signs:
    if (neg != neg2) return neg ? -1 : 1;
    return neg ? -s : s;
}

/* text; the shorter one as if blanks followed */
int cb_cmpx(char *a, word n, char *b, word m)
{
    word k = n < m ? n : m;
    int c = memcmp(a, b, k);

    if (c) return c;
    a += k; b += k;
    for (n -= k; n; n--, a++) if (*a != ' ') return (*a & 255) - ' ';
    for (m -= k; m; m--, b++) if (*b != ' ') return ' ' - (*b & 255);
    return 0;
}

/* with a character again and again, or a text */
int cb_cmpf(char *a, word n, int c)
{
    for (; n; n--, a++) if ((*a & 255) != (c & 255)) return (*a & 255) - (c & 255);
    return 0;
}

int cb_cmpa(char *a, word n, char *s, word m)
{
    word k;

    for (k = 0; n; n--, a++) { if (*a != s[k]) return (*a & 255) - (s[k] & 255); if (++k == m) k = 0; }
    return 0;
}

/* a number with text: its digits as text */
int cb_cmpt(char *a, struct field *f, char *b, word m)
{
    char d[MAXD];

    cb_get(d, a, f);
    return cb_cmpx(d, f->digits, b, m);
}

/* the sign: -1, 0, 1 */
int cb_sign(char *a, struct field *f)
{
    char d[MAXD];
    int neg = cb_get(d, a, f);

    return nought(d, f->digits) ? 0 : neg ? -1 : 1;
}

/* class conditions: 0 NUMERIC, 1 ALPHABETIC, 2 ALPHABETIC-LOWER, 3 -UPPER */
int cb_class(char *a, struct field *f, int what)
{
    word n = f->size;
    int c, k;

    if (what == 0) {
        if (f->type == F_COMP || f->type == F_COMP5) return 1;
        if (f->type == F_PACK) {
            k = f->size * 2 - 1;
            for (c = 0; c < k; c++) if ((c & 1 ? a[c >> 1] & 15 : a[c >> 1] >> 4 & 15) > 9) return 0;
            if (k > f->digits && *a & 0xf0) return 0;
            c = a[c >> 1] & 15;
            return f->flags & SIGNED ? c == 12 || c == 13 : c == 15;
        }
        if (f->type == F_DISP && f->flags & SIGNED) {
            if (f->flags & SEPARATE) {
                n--;
                c = f->flags & LEADING ? *a++ : a[n];
                if (c != '+' && c != '-') return 0;
            } else {
                k = f->flags & LEADING ? 0 : n - 1;
                if (((c = a[k]) < '0' || c > '9') && (c < 'p' || c > 'y')) return 0;
                if (k) n--; else { a++; n--; }
            }
        }
        for (; n; n--, a++) if (*a < '0' || *a > '9') return 0;
        return 1;
    }
    for (; n; n--, a++) {
        c = *a;
        if (c == ' ') continue;
        if (what != 3 && c >= 'a' && c <= 'z') continue;
        if (what != 2 && c >= 'A' && c <= 'Z') continue;
        return 0;
    }
    return 1;
}

/* a subscript: the number of a field, if it is one that an int can have; else 0, which no table has */
int cb_int(char *p, struct field *f)
{
    char d[MAXD];
    int neg = cb_get(d, p, f), n = f->digits - f->scale, k;
    long v = 0;

    for (k = 0; k < n; k++) {
        v = v * 10 + (k < f->digits ? d[k] - '0' : 0);
        if (v > 32767) return 0;
    }
    return neg ? -(int)v : (int)v;
}

/* how many times: also more than an int has */
long cb_long(char *p, struct field *f)
{
    char d[MAXD];
    int neg = cb_get(d, p, f), n = f->digits - f->scale, k;
    long v = 0;

    for (k = 0; k < n; k++) {
        v = v * 10 + (k < f->digits ? d[k] - '0' : 0);
        if (v > 200000000L) break;
    }
    return neg ? -v : v;
}
