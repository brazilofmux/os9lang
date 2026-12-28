/* The programs: which there are, the first one, CALL and CANCEL */
#include "file.h"
#include <setjmp.h>

struct para { int (*f)(void); int next, last; };
struct prog {                           /* ../src/calls.c writes it */
    struct prog *next;                  /* in the same file */
    char *name; word nname;
    struct prog *up;                    /* the one that it is in */
    char *data, *init;                  /* its storage, and what is in it at first */
    struct para *paras; int begin;
    int (*setup)(void);                 /* sets the addresses of what is GLOBAL or EXTERNAL */
    char **links;                       /* the addresses of what is not in its storage */
    struct { int link; word size; } *usings; int nusing;    /* which of them CALL gives */
    struct { struct file *f; void (*close)(struct file *f, int how); } *files;
    uchar flags, state;                 /* 1: INITIAL, 2: DECIMAL-POINT IS COMMA, 4: it knows RETURN-CODE; 0: as new, 1: called before, 2: it runs */
};
extern struct prog cb_first, *cb_known[];

extern struct para *cb_para;
extern void *cb_active;                 /* run.c: its PERFORMs */
void cb_perform(int k, int to);
void cb_init(char *p, char *s);

long cb_rc = 0;                         /* RETURN-CODE */
char cb_switch[] = "0000000000000000";
void cb_setswitch(int v, char *p) { *p = v; }
static struct prog *now = 0;            /* the one that runs */
static struct called { struct called *out; jmp_buf back; } *calls = 0;

static void run(struct prog *p)
{
    if (!p->state) cb_init(p->data, p->init);
    p->state = 2;
    now = p; cb_para = p->paras; cb_active = 0;
    ((char *)cb_ws)[4] = p->flags & 2;
    if (p->setup) (*p->setup)();
    cb_perform(p->begin, 0);
}

static void again(struct prog *p)
{
    int k;
    struct prog **q, *in;
    struct para *para = cb_para;

    cb_para = p->paras;
    if (p->files) for (k = 0; p->files[k].f; k++) {
        if (p->files[k].f->mode) (*p->files[k].close)(p->files[k].f, 0);
        p->files[k].f->locked = 0;
    }
    cb_para = para;
    p->state = 0;
    for (q = cb_known; *q; q++) for (in = *q; in; in = in->next) if (in->up == p && in->state == 1) again(in);     /* and those in it */
}

static struct prog *find(char *s, word n)
{
    struct prog *p, *best = 0, **q;
    word k;
    int c;

    while (n && s[n - 1] == ' ') n--;
    for (q = cb_known; *q; q++) for (p = *q; p; p = p->next) {
        if (p->nname != n) continue;
        for (k = 0; k < n; k++) { c = s[k]; if (c >= 'a' && c <= 'z') c -= 32; if (c != p->name[k]) break; }
        if (k < n) continue;
        if (p->up == now) return p;             /* (two that are in different ones can have the same name) */
        if (!best) best = p;
    }
    return best;
}

/* has: there is a phrase for the case that there is no such program: 1 is given */
int cb_call(char *s, word n, int has, int nargs, ...)
{
    char **args = (char **)(&nargs + 1);
    struct prog *p = find(s, n), *me = now;
    struct para *para = cb_para;
    void *active = cb_active;
    struct called here;
    char *none = 0, *q;
    int k;

    if (!p || p->state == 2) {
        if (has && !p) return 1;
        fflush(stdout);
        fputs("CALL ", stderr); fwrite(s, 1, n, stderr); fputs(p ? ": it runs already\n" : ": there is no such program\n", stderr);
        exit(1);
    }
    for (k = 0; k < p->nusing; k++) {
        if (k < nargs && args[k]) { p->links[p->usings[k].link] = args[k]; continue; }
        q = calloc(1, p->usings[k].size + sizeof(char *));      /* not given: it has a place, but nobody sees what is there */
        if (!q) _fail(9);
        *(char **)q = none; none = q;
        p->links[p->usings[k].link] = q + sizeof(char *);
    }
    here.out = calls; calls = &here;
    if (setjmp(here.back) == 0) run(p);
    calls = here.out;
    for (; none; none = q) { q = *(char **)none; free(none); }
    if (!(p->flags & 4)) cb_rc = 0;
    p->state = 1;
    if (p->flags & 1) again(p);
    now = me; cb_para = para; cb_active = active;
    ((char *)cb_ws)[4] = me->flags & 2;
    return 0;
}

void cb_cancel(char *s, word n)
{
    struct prog *p = find(s, n);

    if (p && p->state == 1) again(p);
}

/* BY CONTENT */
char *cb_copy(char *p, word n, char *to) { memcpy(to, p, n); return to; }

void cb_exitprogram(void) { if (calls) longjmp(calls->back, 1); }
void cb_goback(void) { cb_exitprogram(); exit((int)cb_rc); }

/* what is EXTERNAL is only once there, for all who know its name */
static struct external { struct external *next; char *name; word size; char data[1]; } *externals = 0;

char *cb_external(char *name, word size)
{
    struct external *e;

    for (e = externals; e; e = e->next) if (strcmp(e->name, name) == 0) {
        if (e->size >= size) return e->data;
        fflush(stdout); fputs(name, stderr); fputs(" is EXTERNAL and has not the same length in all programs\n", stderr);
        exit(1);
    }
    e = (struct external *)calloc(1, sizeof(struct external) + size);
    if (!e) _fail(9);
    e->next = externals; externals = e;
    e->name = name; e->size = size;
    return e->data;
}

/* parameters: +1 sets SWITCH-1 to ON; the others are for the program */
static char **args;
static int nargs = 0, thisarg = 0;

void cb_argno(int n) { thisarg = n - 1; }

/* ACCEPT FROM: 0 ARGUMENT-NUMBER, how many there are; 1 ARGUMENT-VALUE, the next one; 2 COMMAND-LINE, all. 1: there is none */
int cb_arg(char *p, struct field *f, int what)
{
    char s[256], *q;
    struct field g;
    int k, n = 0, m;

    g.flags = g.scale = 0; g.pic = 0;
    if (what == 0) { g.type = F_DISP; n = sprintf(s, "%d", nargs); }
    else {
        g.type = F_ALNUM;
        if (what == 1) { if (thisarg < 0 || thisarg >= nargs) return 1; k = thisarg++; m = k + 1; }
        else { k = 0; m = nargs; }
        for (; k < m; k++) {
            if (n && n < 255) s[n++] = ' ';
            for (q = args[k]; *q && n < 255; ) s[n++] = *q++;
        }
    }
    g.size = g.digits = n;
    cb_move(p, f, s, &g);
    return 0;
}

int main(int argc, char *argv[])
{
    int k;

    args = argv;
    for (k = 1; k < argc; k++) if (argv[k][0] == '+' && (unsigned)atoi(argv[k] + 1) < 16) cb_switch[atoi(argv[k] + 1)] = '1'; else args[nargs++] = argv[k];
    run(&cb_first);
    return 0;
}
