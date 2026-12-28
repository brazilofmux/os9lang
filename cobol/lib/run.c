/* The beginning, PERFORM, DISPLAY and ACCEPT, the end */
#include "cb.h"
#include <os9.h>
#include <setjmp.h>

/* the program's paragraphs, from 1 on. Of a section: last is where it ends. No function: nothing in it */
struct para { int (*f)(void); int next, last; };
struct para *cb_para;                   /* of the program that runs: see prog.c */
void cb_goback(void);
extern long cb_rc;

/* the PERFORMs that are not finished */
struct active { struct active *out; int to; jmp_buf back; } *cb_active = 0;

/* From paragraph k to the end of paragraph (or section) to. A paragraph gives 0 when it has come to its end, n for GO TO n, -n if it is
 * as if n had come to its end. GO TO can leave the range, and come to the end of one that is around it: then that one has ended */
void cb_perform(int k, int to)
{
    int r, jumped = 0;
    struct para *p;
    struct active me, *a;

    me.out = cb_active; me.to = to = cb_para[to].last;
    cb_active = &me;
    if (setjmp(me.back) == 0) for (;;) {
        p = cb_para + k;
        r = p->f ? (*p->f)() : 0;
        if (r > 0) { k = r; jumped = 1; continue; }
        if (r < 0) { k = cb_para[-r].last; p = cb_para + k; }
        if (k == to) break;
        if (jumped) for (a = me.out; a; a = a->out) if (a->to == k) longjmp(a->back, 1);
        k = p->next;
        if (!k) cb_goback();                        /* the program's end */
    }
    cb_active = me.out;
}

/* WORKING-STORAGE as it is at the beginning. s: n and text, 0 and a character and how many, -1 and how many bytes again, from how far back; -2 */
void cb_init(char *p, char *s)
{
    int n;
    word m;

    while ((n = *s++) != -2) {
        if (n == -1) {
            m = *(word *)s; s += 2;
            memcpy(p, p - *(word *)s, m);       /* (from the first byte to the last: so it repeats) */
            s += 2;
            p += m;
        } else if (n == 0) {
            m = *(word *)(s + 1);
            memset(p, *s, m);
            s += 3; p += m;
        } else { memcpy(p, s, n); s += n; p += n; }
    }
}

void cb_stop(int n) { exit(n); }
void cb_stoprun(void) { exit((int)cb_rc); }

/* DISPLAY of one thing */
void cb_plain(char *s, int n) { fwrite(s, 1, n, stdout); }
void (*cb_out)(char *s, int n) = cb_plain;

void cb_show(char *p, struct field *f)
{
    char d[MAXD], t[MAXD + 24], *q = t;
    int n = f->digits, s = f->scale, neg, k;

    if (!ISNUM(f)) { (*cb_out)(p, f->size); return; }
    neg = cb_get(d, p, f);
    if (neg) { for (k = 0; k < n && d[k] == '0'; k++) ; if (k == n) neg = 0; }
    if (f->flags & SIGNED) *q++ = neg ? '-' : '+';
    if (s > n) { *q++ = POINT; for (k = s - n; k; k--) *q++ = '0'; s = 0; memcpy(q, d, n); q += n; }
    else if (s <= 0) { memcpy(q, d, n); q += n; for (; s; s++) *q++ = '0'; }
    else {
        memcpy(q, d, n - s); q += n - s;
        *q++ = POINT;
        memcpy(q, d + n - s, s); q += s;
    }
    (*cb_out)(t, q - t);
}

void cb_shows(char *s, word n) { (*cb_out)(s, n); }
void cb_line(void) { putchar('\n'); }
void cb_flush(void) { fflush(stdout); }

static void nothing(void) { }
void (*cb_idle)(void) = nothing;        /* see file.h */

/* the next line of the input as text. 0: there is none */
static char *line(int *n)
{
    static char s[256];
    int c, k = 0;

    fflush(stdout);
    (*cb_idle)();
    while ((c = getchar()) != '\n' && c != EOF) if (k < 255) s[k++] = c;
    *n = k;
    return c == EOF && !k ? 0 : s;
}

void cb_accept(char *p, struct field *f)
{
    struct field g;
    int n;
    char *s = line(&n);

    if (!s) return;
    if (f->type == F_DISP && n > f->digits && strspn(s, "0123456789") >= n) n = f->digits;     /* (more digits than it has: the first ones) */
    g.type = F_ALNUM; g.flags = 0; g.size = n; g.digits = g.scale = 0; g.pic = 0;
    cb_move(p, f, s, &g);
}

static void two(char *p, int n) { p[0] = '0' + n / 10 % 10; p[1] = '0' + n % 10; }

/* ACCEPT FROM: 0 DATE, 1 DAY, 2 TIME, 3 DAY-OF-WEEK; 4 and 5: the first two with four digits for the year */
void cb_when(char *p, struct field *f, int what)
{
    static int before[] = { 0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334 };
    uchar t[6];
    char d[8];
    struct field g;
    int y, day, n = 6, k = 0;

    _now(t);
    y = t[0] + 1900;
    day = before[t[1] - 1] + t[2] + (t[1] > 2 && y % 4 == 0 && (y % 100 != 0 || y % 400 == 0));
    if (what >= 4) { two(d, y / 100); k = 2; what -= 4; }
    switch (what) {
    case 0: two(d + k, y); two(d + k + 2, t[1]); two(d + k + 4, t[2]); n = k + 6; break;
    case 1: two(d + k, y); d[k + 2] = '0' + day / 100; two(d + k + 3, day); n = k + 5; break;
    case 2: two(d, t[3]); two(d + 2, t[4]); two(d + 4, t[5]); two(d + 6, 0); n = 8; break;
    case 3:
        y--;
        d[0] = '1' + (int)((y + (long)(y / 4 - y / 100 + y / 400) + day + 6) % 7); n = 1;     /* 1 is Monday */
        break;
    }
    g.type = F_DISP; g.flags = 0; g.size = g.digits = n; g.scale = 0; g.pic = 0;
    cb_move(p, f, d, &g);
}
