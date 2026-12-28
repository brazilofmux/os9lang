/* CLASS, and comparing by another order of the characters: ALPHABET */
#include "cb.h"

int cb_inclass(uchar *t, char *p, word n)
{
    for (; n; n--) if (!t[*p++ & 255]) return 0;
    return 1;
}

#define AT(c) t[(c) & 255]
int cb_ocmpx(char *a, word n, char *b, word m, uchar *t)
{
    word k, l = n > m ? n : m;
    int c;

    for (k = 0; k < l; k++) {
        c = AT(k < n ? a[k] : ' ') - AT(k < m ? b[k] : ' ');
        if (c) return c;
    }
    return 0;
}

int cb_ocmpf(char *a, word n, int c, uchar *t)
{
    for (; n; n--, a++) if (AT(*a) != AT(c)) return AT(*a) - AT(c);
    return 0;
}

int cb_ocmpa(char *a, word n, char *s, word m, uchar *t)
{
    word k;

    for (k = 0; n; n--, a++) { if (AT(*a) != AT(s[k])) return AT(*a) - AT(s[k]); if (++k == m) k = 0; }
    return 0;
}

int cb_ocmpt(char *a, struct field *f, char *b, word m, uchar *t)
{
    char d[MAXD];

    cb_get(d, a, f);
    return cb_ocmpx(d, f->digits, b, m, t);
}

/* MAX, MIN and so on, ORD and CHAR, by it */
extern int (*cb_comparing)(char *, word, char *, word);
void cb_whole(long v);
static uchar *its;
static int byit(char *a, word n, char *b, word m) { return cb_ocmpx(a, n, b, m, its); }
void cb_byorder(uchar *t) { its = t; cb_comparing = byit; }
void cb_oord(char *p, word n, uchar *t) { (void)n; cb_whole(AT(*p) + 1L); }
char *cb_ochar(uchar *t, char *p)
{
    int k;

    for (k = 0; k < 255 && t[k] != (*p & 255); k++) ;
    *p = k;
    return p;
}
