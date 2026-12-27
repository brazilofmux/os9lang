/* Memory variables. Characters of a value belong to its variable */
#include "xb.h"
#define VARS 256

struct var *first;
static struct var *last;
int nvars = 0;

void drop(struct var *v)
{
    struct var **q;

    for (q = &first; *q != v; q = &(*q)->next) ;
    *q = v->next;
    if (last == v) for (last = first; last && last->next; last = last->next) ;
    v->name->v = 0;
    if (v->v.t == 'C') free(v->v.u.s);
    free(v);
    nvars--;
}

void clearmemory(void) { while (first) drop(first); }

void assign(struct sym *s, struct value *a)
{
    struct var *v = s->v;
    char *t = 0;

    if (a->t == 'C') {
        t = malloc(a->len + 1);
        if (!t) error(E_MEMORY);
        memcpy(t, a->u.s, a->len);
        t[a->len] = 0;
    }
    if (!v) {
        if (nvars == VARS) { if (t) free(t); error(E_SLOTS); }
        v = malloc(sizeof *v);
        if (!v) { if (t) free(t); error(E_MEMORY); }
        v->next = 0; v->name = s; v->scope = 0;
        if (last) last->next = v; else first = v;
        last = v; s->v = v; nvars++;
    } else if (v->v.t == 'C') free(v->v.u.s);
    v->v = *a;
    if (t) v->v.u.s = t;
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

void release(void)
{
    struct var *v, *w;
    struct sym *s;
    char n[NAME + 1];

    if (word("ALL")) {
        which();
        for (v = first; v; v = w) { w = v->next; if (meant(v)) drop(v); }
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
    int bytes = 0, lines = 0;

    for (v = first; v; v = v->next) {
        checkbreak();
        if (stop && ++lines == 20) { outs("Press any key to continue..."); getkey(); newline(); lines = 0; }
        sprintf(buf, "%-11s pub   %c  ", v->name->name, v->v.t == 'F' ? 'N' : v->v.t);
        outs(buf);
        if (v->v.t == 'C') { outs("\""); out(v->v.u.s, v->v.len); outs("\""); bytes += v->v.len + 2; }
        else {
            show(&v->v);
            if (v->v.t == 'L') bytes += 2;
            else bytes += 9;
            if (NUMERIC(&v->v)) { outs("  ("); writenumber(&v->v, 20, 8, buf); outs(buf); outs(")"); }
        }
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
    FILE *f;
    double d;
    int n;

    how = 0;
    if (word("ALL")) which();
    if (!word("TO")) error(E_SYNTAX);
    filename(file, ".mem");
    if (*file == 0) error(E_SYNTAX);
    skip(); if (*p) error(E_PHRASE);
    if (set.safety && terminal1 && (f = fopen(file, "r")) != 0) {
        fclose(f);
        outs(file); outs(" already exists, overwrite it? (Y/N) ");
        n = getkey(); newline();
        if (n != 'y' && n != 'Y') return;
    }
    if (!(f = fopen(file, "wb"))) error(E_CREATE);
    for (v = first; v; v = v->next) {
        if (!meant(v)) continue;
        memset(head, 0, 32);
        strcpy(head, v->name->name);
        head[11] = (v->v.t == 'F' ? 'N' : v->v.t) | 0x80;
        n = v->v.t == 'C' ? v->v.len + 1 : NUMERIC(&v->v) ? v->v.len ? v->v.len : width(&v->v) : 1;
        head[16] = n; head[17] = v->v.t == 'C' ? n >> 8 : NUMERIC(&v->v) ? v->v.dec : 0;
        fwrite(head, 1, 32, f);
        if (v->v.t == 'C') fwrite(v->v.u.s, 1, n, f);
        else if (v->v.t == 'L') putc((int)v->v.u.l, f);
        else { d = v->v.t == 'D' ? (double)v->v.u.l : real(&v->v); turned(&d, buf); fwrite(buf, 1, 8, f); }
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
