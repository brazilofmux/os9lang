/* What goes to the screen, errors, and what is typed */
#include "xb.h"
#include "table.h"
#include "screen.h"
#include "text.h"

int column = 0;
byte prompting = 0;
jmp_buf *home;
int failed;
char *badat;

static char *texts[] = {
#define E(n, s, k) s,
#include "errors.h"
#undef E
    0
};

static byte numbers[] = {
#define E(n, s, k) k,
#include "errors.h"
#undef E
    0
};
int errornumber(int e) { return numbers[e]; }
char *errortext(int e) { return texts[e]; }

static void back(void) { if (lent >= 0) { select1(lent); lent = -1; } }
void error(int e) { back(); failed = e; badat = 0; longjmp(*home, 1); }
void wrong(int e, char *at) { back(); failed = e; badat = at; longjmp(*home, 1); }

void out(char *s, int n)
{
    if (sinks) { others(s, n); if (!console) return; }
#ifndef OS9
    if (picture1()) { printed(s, n); return; }
#endif
    fwrite(s, 1, n, stdout);
    moved1(n);
}
void outs(char *s) { out(s, strlen(s)); }
void newline(void)
{
    if (sinks) { othersline(); if (!console) return; }
    if (column >= 0) {
#ifndef OS9
        if (picture1()) { if (row >= rows - 1) scrolled(); } else
#endif
        putchar('\n');
        if (row < rows - 1) row++;
    }
    column = 0;
}

/* a value as characters: how many */
int text(struct value *v, char *to)
{
    int w, dec;

    switch (v->t) {
    case 'N': case 'F':
        w = v->len ? v->len : width(v); dec = v->dec;
        if (set.fixed && !v->len) { if (dec) w -= dec + 1; dec = set.decimals; if (dec) w += dec + 1; }
        writenumber(v, w, dec, to);
        return w;
    case 'D': return writedate(v->u.l, to);
    case 'L': strcpy(to, v->u.l ? ".T." : ".F."); return 3;
    }
    return 0;
}

void show(struct value *v)
{
    char buf[140];
    int n;

    if (v->t == 'M') { showmemo(v); return; }
    if (v->t == 'C') { out(v->u.s, v->len); return; }
    n = text(v, buf);
    out(buf, n);
}

void report(void)
{
    int k;

    if (failed == E_UNWIND) return;
    if (!console) { console = 1; }
    if (column > 0) newline();
    outs(texts[failed]); newline();
    if (failed != E_BREAK && theline) {
        if (badat || p) { for (k = (badat ? badat : p) - theline; k > 0; k--) out(" ", 1); outs("?"); newline(); }
        outs(theline); newline();
    }
    fflush(stdout);
}

int getkey(void)
{
    int k = key();
    char c = k;

    if (screened && k >= ' ' && k < 127) out(&c, 1);
    return k == ENTER ? '\n' : k == ESC ? -1 : k;
}
