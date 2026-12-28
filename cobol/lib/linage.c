/* LINAGE: a printed file with pages. The printer stands on line LINAGE-COUNTER of the page's body; AFTER n moves it before the record is printed,
 * BEFORE n after it. What would be below the body goes to the first line of the next one */
#include "file.h"

void cb_newlines(struct file *f, int n);
int cb_int(char *p, struct field *f);

static int value(struct linage *l, int k) { return l->v[k].p ? cb_int(l->v[k].p, l->v[k].f) : l->v[k].n; }

static void values(struct linage *l)
{
    l->lines = value(l, 0); l->foot = value(l, 1); l->top = value(l, 2); l->bottom = value(l, 3);
    if (l->lines < 1 || ((l->v[1].p || l->v[1].n) && (l->foot < 1 || l->foot > l->lines))) l->wrong = 1;
    if (l->top < 0) l->top = 0;
    if (l->bottom < 0) l->bottom = 0;
}

void cb_lopen(struct file *f)
{
    struct linage *l = f->lin;

    l->wrong = l->eop = 0; l->first = 1;
    values(l);
    *l->counter = !l->wrong;
}

static void page(struct file *f)
{
    struct linage *l = f->lin;

    cb_newlines(f, l->lines - *l->counter + 1 + l->bottom);
    values(l);
    if (!l->wrong) cb_newlines(f, l->top);
    *l->counter = !l->wrong;
    f->at = FRESH;
}

static void advance(struct file *f, int n)
{
    struct linage *l = f->lin;

    if (n < 0) page(f);
    else if (n > l->lines - (int)*l->counter) { l->eop = 2; page(f); }
    else if (n) { cb_newlines(f, n); *l->counter += n; f->at = FRESH; }
}

int cb_lwrite(struct file *f, int how, int n, word size)
{
    struct linage *l = f->lin;

    l->eop = 0;
    if (l->wrong) return 0;
    if (l->first) { l->first = 0; cb_newlines(f, l->top); }
    if (how != 2) advance(f, n);
    if (!l->wrong && cb_trim(f->rec, size)) cb_ink(f, f->rec, size);
    if (how == 2) advance(f, n);
    if (l->foot && !l->eop && (int)*l->counter >= l->foot) l->eop = 1;
    return 0;
}

int cb_eop(struct file *f) { return f->lin->eop != 0; }
