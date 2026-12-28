/* Fields: MOVE; comparing. Numbers are in num.asm */
#include "cb.h"

/* a number out of text: blanks, a sign, digits, a point; CR and DB, too, for it can be an edited field. Anything else: 0. Below 0? */
int cb_text(char *d, int n, int scale, char *s, int len)
{
    int neg = 0, ints = 0, k, c, points = 0, at, point = POINT;

    memset(d, '0', n);
    for (k = 0; k < len; k++) {
        c = s[k];
        if (c == point) break;
        if (c >= '0' && c <= '9') ints++;
    }
    at = n - scale - ints;                      /* the place of the first digit */
    for (k = 0; k < len; k++) {
        c = s[k];
        if (c >= '0' && c <= '9') { if (at >= 0 && at < n) d[at] = c; at++; }
        else if (c == '-') neg = 1;
        else if (c == point) { if (points++) break; }
        else if (c == 'C' && k + 1 < len && s[k + 1] == 'R') { neg = 1; k++; }
        else if (c == 'D' && k + 1 < len && s[k + 1] == 'B') { neg = 1; k++; }
        else if (c != ' ' && c != ',' && c != '.' && c != '+' && c != '$' && c != '*' && c != '/' && c != 0) break;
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
    char d[MAXD], e[MAXD];
    int neg, n, k;
    word m = ff->size;

    if ((tf->type == F_GROUP || ff->type == F_GROUP) && !(tf->flags & JUST)) {
        if (ISNUM(tf) || tf->type == F_NED || tf->type == F_ANED || tf->type == F_GROUP || ff->type == F_GROUP) { cb_pad(to, tf->size, from, m); return; }
    }
    if (ISNUM(ff)) {
        if (tf->type >= F_NED) { cb_number(to, tf, from, ff); return; }
        cb_get(d, from, ff);
        n = ff->digits;                         /* as text: the digits alone */
        for (k = ff->scale; k < 0; k++) d[n++] = '0';
        from = d; m = n;
    } else if (tf->type >= F_NED) {
        n = tf->digits;
        k = tf->scale;
        if (m > 255) m = 255;
        if (ff->type == F_NED && ff->scale && !memchr(from, POINT, m)) k -= ff->scale;       /* V or P in its picture */
        neg = cb_text(e, n, k, from, m);
        cb_put(to, tf, e, neg);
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
