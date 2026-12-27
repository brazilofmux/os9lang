/* REPORT FORM and LABEL FORM: tables on paper, by the .frm and .lbl files of dBASE III PLUS */
#include "xb.h"
#include "table.h"
#include "scope.h"
#include "screen.h"
#include "text.h"
#include "memo.h"
#include "form.h"
#include "prog.h"

struct rep { struct frm f; int at[COLUMNS]; i32 now[COLUMNS]; struct value v[COLUMNS], sums[COLUMNS][3]; };
static struct rep *r;
static struct value group, sub;         /* what they were */
static int gat, sat;                    /* their codes, -1: none */
static int used, page, avail;
static byte fresh;                      /* nothing is on this page but what is over it */
static byte plain, totals;
static char *heading; static int nheading;

static void line1(void) { newline(); used++; }
static void at3(int n) { static char b[] = "                                "; for (; n > 0; n -= 32) out(b, n > 32 ? 32 : n); }
static void flushline(char *s, int n) { while (n && s[n - 1] == ' ') n--; out(s, n); }

void openform(struct text *t, char *s) { struct value v; v.t = 'C'; v.u.s = s; v.len = strlen(s); opentext(t, &v); t->stop = ';'; }

/* a number in w places: it loses decimals rather than show stars */
static void fitted(struct value *v, int w, int dec, char *to) { do writenumber(v, w, dec, to); while (*to == '*' && dec--); }
static void types(void)                 /* a header is right over a number */
{
    int k;

    for (k = 0; k < r->f.n; k++) {
        struct value *v = run(r->at[k]);
        r->f.c[k].number = NUMERIC(v);
        if (r->f.c[k].total && !NUMERIC(v)) error(E_NOTNUMERIC);
        sp = base;
    }
}

/* the line of all columns that is next; which: -1: the headers, 0: the record. 0: there was none */
static int columns(int which)
{
    struct text t;
    char b[256], one[256];
    int i, k, n, c = r->f.left, some = 0, w;

    memset(b, ' ', sizeof b);
    for (k = 0; k < r->f.n; k++) {
        w = r->f.c[k].width;
        if (r->now[k] >= 0) {
            if (which < 0) openform(&t, r->f.c[k].header); else { opentext(&t, &r->v[k]); t.stop = ';'; }
            if (r->now[k]) t.at = r->now[k];
            n = lineof(&t, w, one);
            r->now[k] = n < 0 ? -1 : t.at;
            if (n > 0) {
                if (c + w < 256) memcpy(b + c + (which < 0 && r->f.c[k].number ? w - n : 0), one, n);
            }
            for (i = 0; i < n && one[i] == ' '; i++) ;
            if (n == 0 || i < n) some = 1;   /* a line of blanks is none */
        }
        c += w + 1;
    }
    if (some) { line1(); flushline(b, c < 256 ? c : 255); }
    return some;
}

static void newpage(int first, int eject1)
{
    struct text t;
    char b[256];
    int n, k;

    fresh = 1;
    if (eject1) otherspage();
    used = 0; page++;
    if (plain && !first) return;
    if (!plain) {
        line1(); at3(r->f.left); sprintf(b, "Page No.%6d", page); outs(b);
        if (nheading && avail > 33) {   /* as wide as what the page number leaves on both sides */
            openform(&t, heading);
            for (k = 1; (n = lineof(&t, avail - 32, b)) >= 0; k = 0) {
                if (!k) { line1(); at3(r->f.left + 14); }
                at3(1 + (avail - 32 - n) / 2); out(b, n);
            }
        }
        line1(); at3(r->f.left); n = writedate(today(), b); out(b, n);
    }
    openform(&t, r->f.title);
    for (k = 0; (n = lineof(&t, avail, b)) >= 0 || !k; k++) { line1(); if (n > 0) { at3(r->f.left + (avail - n) / 2); flushline(b, n); } }
    line1();
    for (k = 0; k < r->f.n; k++) r->now[k] = 0;
    for (k = 0; columns(-1); k++) ;
    if (!k) line1();
    line1(); line1();
}

static int room4(int n) { return fresh || used + n < r->f.lines; }      /* for n more lines */
static void between(int n, int must)    /* an empty line, or a new page if there is no room for n lines */
{
    if (used + n >= r->f.lines) { if (!fresh) newpage(0, 1); }
    else if (must && !fresh) newpage(0, 1);
    else line1();
}

/* what: 0 all, 1 the group, 2 the group in it */
static void total(int what)
{
    static char *names[] = { "*** Total ***", "** Subtotal **", "* Subsubtotal *" };
    char b[256];
    int k, c = r->f.left;

    if (totals) {
        if (!room4(2)) newpage(0, 1);
        fresh = 0;
        line1(); at3(c - 1); outs(names[what]);
        memset(b, ' ', sizeof b);
        for (k = 0; k < r->f.n; k++) {
            if (r->f.c[k].total && c + r->f.c[k].width < 255) { fitted(&r->sums[k][what], r->f.c[k].width, r->f.c[k].dec, b + c); b[c + r->f.c[k].width] = ' '; }
            c += r->f.c[k].width + 1;
        }
        line1(); flushline(b, c < 256 ? c : 255);
    }
    for (k = 0; k < r->f.n; k++) whole(&r->sums[k][what], 0L);
}

static int differs(struct value *was, int at, int first)        /* what it is now is on the stack */
{
    struct value *v = run(at);

    aschars(v);
    if (v->t == 'A' || v->t == 'R') error(E_TYPE);
    if (!first && was->t == v->t && (v->t == 'C' ? v->len == was->len && !memcmp(v->u.s, was->u.s, v->len) : !order(v, was))) return 0;
    setvalue(was, v);
    return 1;
}
static void begins(char *stars, char *head, struct value *v)
{
    line1(); at3(r->f.left - 1);
    outs(stars); outs(head); out(" ", 1); show(v);
}

int compiled(char *s)                   /* an expression of a form: where its codes are, -1: there is none */
{
    int at;
    char *q;

    for (q = s; *q == ' '; q++) ;
    if (!*q) return -1;
    p = theline = s;
    at = expression();
    skip(); if (*p) wrong(E_SYNTAX, p);
    return at;
}

/* the words behind LABEL FORM name, REPORT FORM name: 1: one was there */
static byte noeject, summary, sample;
static int more1(int label)
{
    char *was = p;

    clauses();
    if (whereto()) ;
    else if (label && word("SAMPLE")) sample = 1;
    else if (!label && word("PLAIN")) plain = 1;
    else if (!label && word("NOEJECT")) noeject = 1;
    else if (!label && word("SUMMARY")) summary = 1;
    else if (!label && word("HEADING")) { eval('C'); nheading = sp->len; heading = room1(nheading + 1); memcpy(heading, sp->u.s, nheading); heading[nheading] = 0; sp--; }
    return p != was;
}

void reporting(void)
{
    char f[80], *wasp, *wasline;
    int k, first = 1, begun, g, h;

    if (!word("FORM")) wrong(E_PHRASE, p);
    needed(); filename(f, ".frm");
    r = (struct rep *)room1(sizeof *r);
    readfrm(f, &r->f);
    noclauses(); plain = noeject = summary = 0; nheading = 0;
    while (more1(0)) ;
    skip(); if (*p) wrong(E_PHRASE, p);
    plain |= r->f.plain; noeject |= r->f.noeject; summary |= r->f.summary;
    wasp = p; wasline = theline;
    gat = compiled(r->f.group); sat = compiled(r->f.sub);
    for (k = totals = 0; k < r->f.n; k++) {
        r->at[k] = compiled(r->f.c[k].expr); if (r->at[k] < 0) error(E_FORM);
        if (r->f.c[k].total) totals = 1;
        for (g = 0; g < 3; g++) whole(&r->sums[k][g], 0L);
    }
    p = wasp; theline = wasline;
    avail = r->f.width - r->f.left - r->f.right;
    if (avail < 1 || avail > LONGEST) error(E_FORM);
    begin(ALL);
    page = 0;
    while (another()) {
        sp = base; forgetchars();
        if (first) { types(); newpage(1, !noeject); }
        g = gat >= 0 && differs(&group, gat, first);
        h = sat >= 0 && (differs(&sub, sat, first || g) || g);
        if (!first) {
            if ((g || h) && !totals && !room4(0)) newpage(0, 1);
            if (h) total(2);
            if (g) {
                total(1);
                between(sat < 0 ? 2 : 5, r->f.eject);
            }
        }
        if (g) begins("** ", r->f.ghead, &group);
        if (h) {
            between(2, 0);
            begins("* ", r->f.shead, &sub);
        }
        first = 0; begun = g || h;
        sp = base; forgetchars();
        for (k = 0; k < r->f.n; k++) {
            struct value *v = run(r->at[k]);
            if (r->f.c[k].total) {
                if (!NUMERIC(v)) error(E_NOTNUMERIC);
                for (g = 0; g < 3; g++) add(&r->sums[k][g], v, 0);
            }
            if (!summary && v->t != 'C' && v->t != 'M') {
                char *b = room(140);
                if (NUMERIC(v)) { fitted(v, r->f.c[k].width, r->f.c[k].dec, b); h = r->f.c[k].width; } else h = text(v, b);
                v->t = 'C'; v->u.s = b; v->len = h; top = b + h;
            }
            r->v[k] = *v; sp--;
        }
        if (summary) { fresh = 0; continue; }
        if (!room4(0) && !begun) newpage(0, 1);
        fresh = 0;
        for (k = 0; k < r->f.n; k++) r->now[k] = 0;
        for (k = 0; columns(0); k++) ;
        if (!k) line1();
        if (r->f.spaced) line1();
    }
    if (first) { types(); newpage(1, !noeject); }
    if (sat >= 0) total(2);
    if (gat >= 0) total(1);
    total(0);
    if (r->f.after) otherspage(); else newline();
    usual(0);
}

/* LABEL FORM */
static struct lbl *l;
static char *strip;                       /* one row of labels: height lines of 256 */

static void rowout(void)
{
    int k;

    for (k = 0; k < l->height; k++) { newline(); flushline(strip + 256 * k, 255); }
    for (k = 0; k < l->between; k++) newline();
    memset(strip, ' ', 256 * l->height);
}

/* a label of n lines at column x moves to the middle of its height */
static void middle(int n, int x)
{
    int down = (l->height - n) / 2, w = x + l->width < 256 ? l->width : 256 - x;

    if (down && w > 0) while (n--) {
        char *q = strip + 256 * n + x;
        memcpy(q + 256 * down, q, w); memset(q, ' ', w);
    }
}

/* the values of a line of a label, with blanks between them; how long */
static int labelline(int *at, char *to)
{
    char b[140], *s;
    int n = 0, k, more = 0;
    struct value *v;

    for (; *at >= 0; at++) {
        sp = base; forgetchars();
        v = run(*at); aschars(v);
        if (v->t == 'C') { s = v->u.s; k = v->len; } else { s = b; k = text(v, b); }
        while (k && s[k - 1] == ' ') k--;
        if (more) {                     /* a blank between two; an empty one does not make it two blanks */
            while (n && to[n - 1] == ' ') n--;
            if (n < 255) to[n++] = ' ';
        }
        more = 1;
        if (k > 255 - n) k = 255 - n;
        memcpy(to + n, s, k); n += k;
    }
    while (n && to[n - 1] == ' ') n--;
    return n;
}

#define ITEMS 48                        /* expressions of all lines, with an end for each line */
void labeling(void)
{
    char f[80], b[256], *wasp, *wasline;
    int at[LABELLINES + ITEMS], begins1[LABELLINES], n, k, x, i;

    if (!word("FORM")) wrong(E_PHRASE, p);
    needed(); filename(f, ".lbl");
    l = (struct lbl *)room1(sizeof *l);
    readlbl(f, l);
    noclauses(); sample = 0;
    while (more1(1)) ;
    skip(); if (*p) wrong(E_PHRASE, p);
    wasp = p; wasline = theline;
    for (k = n = 0; k < l->height; k++) {
        begins1[k] = n;
        p = theline = l->line[k];
        skip();
        if (*p) do { if (n >= LABELLINES + ITEMS - 1) wrong(E_FORM, p); at[n++] = expression(); } while (skip(), *p == ',' && p++);
        skip(); if (*p) wrong(E_SYNTAX, p);
        if (n >= LABELLINES + ITEMS) error(E_FORM);
        at[n++] = -1;
    }
    p = wasp; theline = wasline;
    strip = room1(256 * l->height); memset(strip, ' ', 256 * l->height);
    if (sample) do {
        for (k = 0; k < l->height; k++)
            for (i = 0, x = l->left; i < l->across && x + l->width < 256; i++, x += l->width + l->spaces) memset(strip + 256 * k + x, '*', l->width);
        rowout();
        n = sinks; sinks = 0; newline(); k = asked("More samples"); sinks = n;
    } while (k);
    begin(ALL);
    i = 0; x = l->left;
    while (another()) {
        if (i == l->across) { rowout(); i = 0; x = l->left; }
        for (k = n = 0; k < l->height; k++) {
            int w = labelline(at + begins1[k], b);

            if (w > l->width) w = l->width;
            while (w && b[w - 1] == ' ') w--;
            if (w) { if (x + w < 256) memcpy(strip + 256 * n + x, b, w); n++; }   /* empty lines close up */
        }
        middle(n, x);
        i++; x += l->width + l->spaces;
    }
    if (i) rowout();
    usual(0);
}
