/* Memory variables. Characters of a value belong to its variable */
#include "xb.h"
#include "codes.h"
#include "table.h"
#include "prog.h"
#define VARS 256
#define GONE(v) ((v)->v.t == 'U' && (v)->v.pad == 77)      /* it was released */

/* a name's variable is the one that counts now, so nobody has to look for it. Each has the one that it covers; that is back when
 * the call that made it is over */
static struct { struct var *first, *last; } chains[FRAMES + 1];
int level = 0;
static int nvars = 0;

void freevalue(struct value *v)
{
    int k, n;
    struct array *a;

    if (v->t == 'C') free(v->u.s);
    else if (v->t == 'A' && !--(a = v->u.a)->refs) {
        n = a->rows * (a->cols ? a->cols : 1);
        for (k = 0; k < n; k++) freevalue(a->v + k);
        free(a);
    }
    v->t = 'U';
}

void setvalue(struct value *to, struct value *from)
{
    char *t = 0;
    struct value memo;

    if (from->t == 'M') { memo = *from; from = &memo; aschars(from); }
    if (from->t == 'C') {
        t = malloc(from->len + 1);
        if (!t) error(E_MEMORY);
        memcpy(t, from->u.s, from->len);
        t[from->len] = 0;
    } else if (from->t == 'A') from->u.a->refs++;
    else if (from->t == 'R') error(E_TYPE);
    if (to->t == 'C' || to->t == 'A') freevalue(to);
    *to = *from;
    if (t) to->u.s = t;
}

/* there are too many: one that was released makes room, if it is no call's parameter */
static void reclaim(void)
{
    struct var **q, *v, *w, *last;
    int k, m;

    for (k = level; k >= 0; k--) for (q = &chains[k].first, last = 0; (v = *q) != 0; last = v, q = &v->next) if (GONE(v)) {
        struct var *over = 0;
        for (m = k; m <= level; m++) for (w = chains[m].first; w; w = w->next) {
            if (w->v.t == 'R' && w->v.u.v == v) goto used;
            if (w->saved == v) over = w;
        }
        if (v->name->v == v) v->name->v = v->saved; else if (over) over->saved = v->saved; else goto used;
        *q = v->next;
        if (chains[k].last == v) chains[k].last = last;
        free(v); nvars--;
        return;
used:   ;
    }
    error(E_SLOTS);
}
struct var *bind(struct sym *s, int local)
{
    struct var *v;

    for (v = chains[level].first; v; v = v->next) if (v->name == s) {
        if (v->v.t == 'R') { v->v.t = 'U'; s->v = v; }
        v->local = local; v->v.pad = 0;
        return v;
    }
    if (nvars == VARS) reclaim();
    v = malloc(sizeof *v);
    if (!v) error(E_MEMORY);
    v->next = 0; v->name = s; v->saved = s->v; v->level = level; v->local = local; v->v.t = 'U'; v->v.pad = 0; v->v.len = v->v.dec = 0;
    if (chains[level].last) chains[level].last->next = v; else chains[level].first = v;
    chains[level].last = v; s->v = v; nvars++;
    return v;
}

/* a parameter, as DO or a function was given it */
void parameter(struct sym *s, struct var *v, int local)
{
    v->next = 0; v->name = s; v->saved = s->v; v->level = level; v->local = local;
    if (chains[level].last) chains[level].last->next = v; else chains[level].first = v;
    chains[level].last = v; nvars++;
    s->v = v->v.t == 'R' ? v->v.u.v : v;
}

/* STATIC: a variable that stays. It belongs to the statement that made it; a call that comes there gets one of its own with this name, that says
 * which (its t is 'R'), and so others do not see it. done: all of the statement have their first values */
static struct fixed { struct fixed *next; unsigned at; byte done; struct var v; } *statics = 0;

static void lay(struct var *to)
{
    struct var *v = bind(to->name, 1);

    freevalue(&v->v);
    v->v.t = 'R'; v->v.u.v = to; to->name->v = to;
}
static unsigned stat1;
static void fix(struct sym *s)
{
    struct fixed *q;

    for (q = statics; q && !(q->at == stat1 && q->v.name == s); q = q->next) ;
    if (!q) {
        if (nvars == VARS) error(E_SLOTS);
        if (!(q = calloc(1, sizeof *q))) error(E_MEMORY);
        q->at = stat1; q->v.name = s; q->v.local = 1; q->v.v.t = 'U';
        q->next = statics; statics = q; nvars++;
    }
    lay(&q->v);
}
/* the statement at this place. Only the first time it is worked out */
void static1(unsigned at)
{
    struct fixed *q;
    int k = 0;

    for (q = statics; q; q = q->next) if (q->at == at && q->done) { lay(&q->v); k = 1; }
    if (k) return;
    stat1 = at; declare('S');
    for (q = statics; q; q = q->next) if (q->at == at) q->done = 1;
}
/* those from this place on, when the program is not kept any more */
void forgetstatics(unsigned from)
{
    struct fixed **q = &statics, *s;

    while ((s = *q) != 0) if (s->at >= from) { *q = s->next; freevalue(&s->v.v); free(s); nvars--; } else q = &s->next;
}

void leave(void)
{
    struct var *v, *w;

    for (v = chains[level].first; v; v = w) {
        w = v->next;
        v->name->v = v->saved;
        freevalue(&v->v); free(v);
        nvars--;
    }
    chains[level].first = chains[level].last = 0;
}

void hide(int back)
{
    struct var *v;

    for (v = chains[level].first; v; v = v->next) if (v->local) {
        if (back) { v->saved = v->name->v; v->name->v = v->v.t == 'R' ? v->v.u.v : v; }
        else v->name->v = v->saved;
    }
}

/* it has no value any more; it goes away when no program runs, or when there is no room, as a parameter of one might be it */
static void drop(struct var *v) { freevalue(&v->v); v->v.pad = 77; }
void sweep(void)
{
    struct var **q = &chains[0].first, *v;

    chains[0].last = 0;
    while ((v = *q) != 0) {
        if (v->v.t == 'U') { *q = v->next; v->name->v = 0; free(v); nvars--; }
        else { chains[0].last = v; q = &v->next; }
    }
}

void clearmemory(void)
{
    int k;
    struct var *v;

    for (k = 0; k <= level; k++) for (v = chains[k].first; v; v = v->next) if (v->v.t != 'R') drop(v);
    if (!running) sweep();
}

void assign(struct sym *s, struct value *a)
{
    if (!s->v) bind(s, 0);
    setvalue(&s->v->v, a);
}

struct var *known(struct sym *s) { if (!s->v || s->v->v.t == 'U') error(E_VARIABLE); return s->v; }
void setto(struct sym *s, struct value *e, struct value *v) { if (e) setvalue(e, v); else assign(s, v); }

struct value *target(struct sym **s)
{
    char n[NAME + 1];
    int k, at = mark(-1);
    struct value *e;

    if (!name(n)) wrong(E_SYNTAX, p);
    *s = symbol(n);
    skip();
    if (*p != '[') return 0;
    k = indexes(); put(K_END);
    run(at); mark(at);
    e = element(&known(*s)->v, sp - k + 1, k);
    sp -= k;
    skip();
    return e;
}

/* name, name[rows], name[rows, columns], name = value, ... */
void declare(int how)
{
    char n[NAME + 1];
    struct sym *s;
    struct value v;
    struct var *w;
    int k, at, was = level;

    do {
        if (*p == ',') p++;
        if (!name(n)) wrong(E_SYNTAX, p);
        s = symbol(n);
        if (how == 'G') {
            if (!s->v) { level = 0; w = bind(s, 0); level = was; } else w = s->v;       /* (if it is there already, it stays) */
            if (w->v.t == 'U') { whole(&v, 0L); v.t = 'L'; setvalue(&w->v, &v); }
        } else if (how == 'S') fix(s);
        else if (how != 'D' || !s->v) bind(s, how == 'L');
        skip();
        if (*p == '[') {
            at = mark(-1); k = indexes(); put(K_END);
            run(at); mark(at);
            if (!NUMERIC(sp) || (k == 2 && !NUMERIC(sp - 1))) error(E_SUBSCRIPT);
            newarray(&v, (i32)integer(sp - k + 1), k == 2 ? (i32)integer(sp) : 0L);
            sp -= k;
            setvalue(&s->v->v, &v);
        } else if (*p == '=' || (*p == ':' && p[1] == '=')) {
            p += *p == ':' ? 2 : 1;
            at = stat1; run(expression()); stat1 = at;          /* (a function in it may have some, too) */
            setvalue(&s->v->v, sp); sp--;
        }
        skip();
    } while (*p == ',');
}

/* ALL [LIKE x | EXCEPT x]: * and ? are allowed there */
static int how;                         /* 0: all, 1: LIKE, 2: EXCEPT */
static char form[40];

static int fits(char *f, char *s)
{
    for (; *f; f++, s++) {
        if (*f == '*') { do if (fits(f + 1, s)) return 1; while (*s++); return 0; }
        if (!*s || (*f != '?' && *f != *s)) return 0;
    }
    return !*s;
}

static void which(void)
{
    int n = 0;

    how = word("LIKE") ? 1 : word("EXCEPT") ? 2 : 0;
    if (!how) return;
    skip();
    while (*p && *p != ' ' && n < 39) form[n++] = toupper(*p++ & 255);
    form[n] = 0;
    if (!n) error(E_SYNTAX);
}
static int meant(struct var *v) { return how == 0 || fits(form, v->name->name) == (how == 1); }

/* PRIVATE ALL [LIKE x | EXCEPT x]: what the callers have is hidden. 0: it is not that */
int privateall(void)
{
    char *was = p;
    struct var *v, *w;
    int k;

    if (!word("ALL")) return 0;
    which();
    if (*p && !how) { p = was; return 0; }      /* (a variable that is called so) */
    for (k = 0; k < level; k++) for (v = chains[k].first; v; v = v->next) if (!v->local && !GONE(v) && meant(v)) {
        for (w = chains[level].first; w && w->name != v->name; w = w->next) ;
        if (!w) bind(v->name, 0);
    }
    return 1;
}

void release(void)
{
    struct var *v;
    struct sym *s;
    char n[NAME + 1];

    if (word("ALL")) {                  /* those of this call */
        which();
        for (v = chains[level].first; v; v = v->next) if (v->v.t != 'R' && meant(v)) drop(v);
        return;
    }
    do {
        if (!name(n)) error(E_SYNTAX);
        s = symbol(n);
        if (s->v) drop(s->v);
        skip();
    } while (*p == ',' && p++);
}

/* LIST and DISPLAY MEMORY */
void display(int stop)
{
    char buf[300];
    struct var *v;
    struct value *a;
    int bytes = 0, lines = 0, k;

    for (k = 0; k <= level; k++) for (v = chains[k].first; v; v = v->next) {
        checkbreak();
        a = v->v.t == 'R' ? &v->v.u.v->v : &v->v;
        if (a->t == 'U') continue;
        if (stop && ++lines == 20) { outs("Press any key to continue..."); getkey(); newline(); lines = 0; }
        sprintf(buf, "%-11s %-4s  %c  ", v->name->name, v->local ? "loc" : k ? "priv" : "pub", a->t == 'F' ? 'N' : a->t);
        outs(buf);
        if (a->t == 'C') { outs("\""); out(a->u.s, a->len); outs("\""); bytes += a->len + 2; }
        else if (a->t == 'A') { sprintf(buf, a->u.a->cols ? "[%d,%d]" : "[%d]", a->u.a->rows, a->u.a->cols); outs(buf); }
        else {
            show(a);
            if (a->t == 'L') bytes += 2;
            else bytes += 9;
            if (NUMERIC(a)) { outs("  ("); writenumber(a, 20, 8, buf); outs(buf); outs(")"); }
        }
        if (v->name->v != v && v->v.t != 'R') outs("  (hidden)");
        newline();
    }
    sprintf(buf, "%5d variables defined, %8d bytes used", nvars, bytes); outs(buf); newline();
    sprintf(buf, "%5d variables available", VARS - nvars); outs(buf); newline();
}

/* ---------------------------------------------------------------- .mem: dBASE's own. Numbers there are IEEE's, the low byte first */
static void turned(double *d, char *to)
{
    char *s = (char *)d;
    int k, one = 1;

    for (k = 0; k < 8; k++) to[k] = *(char *)&one ? s[k] : s[7 - k];
}

void save(void)
{
    char head[32], file[80], buf[8];
    struct var *v;
    struct value *a;
    FILE *f;
    double d;
    int n, k;

    how = 0;
    if (word("ALL")) which();
    if (!word("TO")) error(E_SYNTAX);
    filename(file, ".mem");
    if (*file == 0) error(E_SYNTAX);
    skip(); if (*p) error(E_PHRASE);
    if (!mayreplace(file)) return;
    if (!(f = fopen(file, "wb"))) error(E_CREATE);
    for (k = 0; k <= level; k++) for (v = chains[k].first; v; v = v->next) {
        a = v->v.t == 'R' ? &v->v.u.v->v : &v->v;
        if (!meant(v) || a->t == 'U' || a->t == 'A' || !v->name->v || &v->name->v->v != a) continue;
        memset(head, 0, 32);
        strcpy(head, v->name->name);
        head[11] = (a->t == 'F' ? 'N' : a->t) | 0x80;
        n = a->t == 'C' ? a->len + 1 : NUMERIC(a) ? a->len ? a->len : width(a) : 1;
        head[16] = n; head[17] = a->t == 'C' ? n >> 8 : NUMERIC(a) ? a->dec : 0;
        fwrite(head, 1, 32, f);
        if (a->t == 'C') fwrite(a->u.s, 1, n, f);
        else if (a->t == 'L') putc((int)a->u.l, f);
        else { d = a->t == 'D' ? (double)a->u.l : real(a); turned(&d, buf); fwrite(buf, 1, 8, f); }
    }
    putc(0x1a, f);
    n = ferror(f);
    if (fclose(f) || n) error(E_WRITE);
}

void restore(void)
{
    char head[32], file[80], buf[256];
    struct value v;
    FILE *f;
    double d, x;
    int n, bad = 0;

    if (!word("FROM")) error(E_SYNTAX);
    filename(file, ".mem");
    n = word("ADDITIVE");
    skip(); if (*p) error(E_PHRASE);
    if (!(f = fopen(file, "rb"))) error(E_NOFILE);
    if (!n) clearmemory();
    while (fread(head, 1, 1, f) == 1 && *head != 0x1a) {
        bad = 1;
        if (fread(head + 1, 1, 31, f) != 31) break;
        head[NAME] = 0;
        v.t = head[11] & 0x7f; v.len = v.dec = 0;
        n = head[16] & 255;
        if (v.t == 'C') {
            n += (head[17] & 255) << 8;
            if (n < 1 || n > LONGEST + 1 || (int)fread(buf, 1, n, f) != n) break;
            v.len = n - 1; v.u.s = buf;
        } else if (v.t == 'L') v.u.l = getc(f) == 1;
        else if (v.t == 'N' || v.t == 'D') {
            if (fread((char *)&x, 1, 8, f) != 8) break;
            turned(&x, (char *)&d);
            if (v.t == 'D') v.u.l = (i32)d;
            else { bad = head[17] & 255; number(&v, d, bad); v.len = n == width(&v) ? 0 : n; }
        } else break;
        assign(symbol(head), &v);
        bad = 0;
    }
    fclose(f);
    if (bad) error(E_NOTMEM);
}
