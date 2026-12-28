/* REPORT SECTION: INITIATE, GENERATE, TERMINATE. Where a group goes is as COBOL-85 says it in its tables of presentation rules. A page is as many
 * lines as PAGE LIMIT says, the last one, too: there is no form feed */
#include "report.h"
#include <errno.h>

void cb_perform(int k, int to);
void cb_newlines(struct file *f, int n);

int cb_rwhich = 0;                      /* for the functions that the compiler made */
int cb_rgi = 0;                         /* GROUP INDICATE: is it printed */
int cb_rsuppress = 0;

static void advance(struct report *r);
#define LINE (*r->line)
#define PAGE (r->line[1])

static void fail(char *s)
{
    fflush(stdout);
    fputs(s, stderr);
    exit(1);
}

static void clear(struct report *r)
{
    memset(r->f->rec, ' ', r->f->size);
    if (r->ncode) memcpy(r->f->rec, r->code, r->ncode);
}

/* so many lines of the page shall be written: empty ones */
static void down(struct report *r, word to)
{
    if (r->paper >= to) return;
    if (!r->ncode) { cb_newlines(r->f, to - r->paper); r->f->at = FRESH; r->paper = to; return; }
    clear(r);
    while (r->paper < to) { cb_ink(r->f, r->f->rec, r->ncode); cb_newlines(r->f, 1); r->f->at = FRESH; r->paper++; }
}

static struct rgroup *group(struct report *r, int type, int level)
{
    int k;

    for (k = 0; k < r->ngroups; k++) if (r->groups[k].type == type && r->groups[k].level == level) return r->groups + k;
    return 0;
}

/* 1: it was printed */
static int present(struct report *r, struct rgroup *g)
{
    struct rline *l;
    int k, body, over;
    word n, bound;

    if (!g) return 0;
    k = r->uses[g - r->groups];
    if (k) {
        cb_rsuppress = 0;
        cb_perform(k, k);
        if (cb_rsuppress) { cb_rsuppress = 0; return 0; }
    }
    if (!g->nlines) return 0;
    body = g->type >= G_CH && g->type <= G_CF;
    l = g->lines;
    if (body && r->limit) {                     /* does it fit? */
        bound = g->type == G_CF ? r->foot : r->last;
        if (g->page) over = r->body; else if (l->fixed) over = LINE >= l->n; else over = r->body && LINE + g->sum > bound;
        if (over) advance(r);
        if (!r->body && r->saved) {
            LINE = r->saved; r->saved = 0;
            if (l->fixed ? LINE >= l->n : LINE + 1 + g->sum - l->n > bound) advance(r);
        }
    }
    cb_rgi = g->seen != r->turn;
    for (k = 0; k < g->nlines; k++, l++) {
        n = l->n;
        if (!l->fixed) {
            if (k || !r->limit) n += LINE;
            else if (body) n = r->body ? LINE + n : LINE < r->first ? r->first : LINE + 1;
            else if (g->type == G_RF) n += r->pf ? LINE : r->foot;
            else n += r->rh ? LINE : r->heading - 1;
        }
        LINE = n;                               /* (one can print it) */
        down(r, n - 1);
        clear(r);
        if (l->fields) (*l->fields)();
        cb_ink(r->f, r->f->rec, r->f->size);
        cb_newlines(r->f, 1); r->f->at = FRESH;
        r->paper++;
    }
    g->seen = r->turn;
    if (body) r->body = 1; else if (g->type == G_RH) r->rh = 1; else if (g->type == G_PF) r->pf = 1;
    if (g->type == G_CF && g->level != r->brk) return 1;
    switch (g->next) {
    case N_LINE:
        if (body && g->nextn <= LINE) { r->saved = g->nextn; LINE = r->foot; }
        else LINE = g->nextn;
        break;
    case N_PLUS:
        LINE += g->nextn;
        if (body && r->limit && LINE > r->foot) LINE = r->foot;
        break;
    case N_PAGE: if (body) LINE = r->foot; break;       /* (behind REPORT HEADING: see cb_generate) */
    }
    return 1;
}

/* the page ends, and another begins */
static void eject(struct report *r)
{
    down(r, r->limit);
    PAGE++;
    LINE = r->paper = 0;
    r->body = r->rh = r->pf = 0;
    r->turn++;
}

static void advance(struct report *r)
{
    present(r, group(r, G_PF, 0));
    eject(r);
    present(r, group(r, G_PH, 0));
}

static void with(void (*f)(void), int n)
{
    if (!f) return;
    cb_rwhich = n;
    (*f)();
}

static void printed(struct report *r)
{
    FILE *g = r->f->f;

    if (!g || !ferror(g)) return;
    clearerr(g);
    cb_result(r->f, cb_error(30), 0);
}

static int isopen(struct report *r)
{
    if (r->f->mode == OUTPUT || r->f->mode == EXTEND) return 1;
    cb_result(r->f, 48, 0);
    return 0;
}

void cb_initiate(struct report *r)
{
    int k;

    if (r->active) fail("INITIATE: this report has begun already\n");
    if (!isopen(r)) return;
    errno = 0;
    LINE = 0; PAGE = 1;
    r->active = 1; r->begun = r->body = r->rh = r->pf = 0;
    r->saved = r->paper = 0;
    r->turn++;
    for (k = 0; k <= r->controls; k++) with(r->reset, k);
}

/* CONTROL FOOTINGs, from the most minor one up to this level, while the controls are again what they were before */
static void footings(struct report *r, int level)
{
    int k;

    r->brk = level;
    with(r->keep, 1);
    for (k = r->controls; k >= level; k--) {
        with(r->roll, k);
        present(r, group(r, G_CF, k));
        with(r->reset, k);
    }
}

/* det: the number of the group, or 0 for GENERATE report. which: the one that UPON means */
void cb_generate(struct report *r, int det, int which)
{
    int k = 0;
    struct rgroup *g;

    if (!r->active) fail("GENERATE: this report has not begun: INITIATE is missing\n");
    if (!isopen(r)) return;
    if (!r->begun) {
        r->begun = 1;
        with(r->keep, 0);
        g = group(r, G_RH, 0);
        if (present(r, g) && g->next == N_PAGE) eject(r);
        present(r, group(r, G_PH, 0));
    } else if (!r->sense || (k = (*r->sense)()) == 0) k = r->controls + 1;
    else {
        footings(r, k);
        with(r->keep, 1); with(r->keep, 0);
        r->turn++;
    }
    for (; k <= r->controls; k++) present(r, group(r, G_CH, k));
    with(r->add, which);
    if (det) present(r, r->groups + det - 1);
    printed(r);
}

void cb_terminate(struct report *r)
{
    struct rgroup *g;
    struct rline *l;
    word n;

    if (!r->active) fail("TERMINATE: this report has not begun: INITIATE is missing\n");
    r->active = 0;
    if (!r->begun || !isopen(r)) return;
    footings(r, !r->final);
    present(r, group(r, G_PF, 0));
    g = group(r, G_RF, 0);
    if (g && g->nlines && r->limit) {
        l = g->lines;
        n = l->fixed ? l->n : (r->pf ? LINE : r->foot) + l->n;
        if (g->page || n <= r->paper || n + g->sum - l->n > r->limit) eject(r);
    }
    present(r, g);
    with(r->keep, 1);
    if (r->limit) down(r, r->limit);
    printed(r);
}

/* what the controls are now, and what they were */
void cb_swap(char *a, char *b, word n)
{
    char c;

    for (; n; n--) { c = *a; *a++ = *b; *b++ = c; }
}
