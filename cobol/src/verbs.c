/* PROCEDURE DIVISION: sections and paragraphs, each a function, and the statements */
#include "cob.h"

/* ---- paragraphs and sections. A section has an entry of its own, with what is before its first paragraph, and one for its end.
 * A long paragraph has more than one */
struct para {
    unsigned name;                      /* 0: a piece, or a section's end */
    uchar hash, flags;
    int section;                        /* the entry of the section that it is in; before it is defined: where it is asked for */
    unsigned in;                        /* the name after OF, before it is defined */
    int func, next, last, line;
};
#define SECTION 1
#define DEFINED 2
#define PCHUNK 32
static struct para *pchunks[64];
static int nparas = 0;
static int here = 0, section = 0;       /* where we are */
static struct para *para(int k) { return pchunks[k / PCHUNK] + k % PCHUNK; }

static int newpara(void)
{
    int k = ++nparas;

    if (k / PCHUNK == 64) fatal("there are too many paragraphs", 0);
    if (!pchunks[k / PCHUNK]) pchunks[k / PCHUNK] = (struct para *)room(PCHUNK * sizeof(struct para));
    memset((char *)para(k), 0, sizeof(struct para));
    para(k)->last = k;
    return k;
}

static int isname(int k, char *name, int h)
{
    char s[256];

    if (!para(k)->name || para(k)->hash != h) return 0;
    fetch(para(k)->name, s);
    return strcmp(s, name) == 0;
}

/* the paragraph or section s, OF a section or not; and past it. It may come later */
static int findpara1(char *s)
{
    char in[62];
    int k, h = hashof(s), found = 0, h2 = 0, isin = 0;

    *in = 0;
    if (tok == W_OF || tok == W_IN) { next(); strcpy(in, tbuf); h2 = hashof(in); isin = 1; next(); }
    for (k = 1; k <= nparas; k++) {
        if (!isname(k, s, h)) continue;
        if (!(para(k)->flags & DEFINED)) {      /* somebody asked for it already, in the same way */
            char t[256];

            if (para(k)->section != section) continue;
            if (para(k)->in) fetch(para(k)->in, t); else *t = 0;
            if (strcmp(t, in) == 0) return k;
            continue;
        }
        if (isin) { if (para(k)->section && !(para(k)->flags & SECTION) && isname(para(k)->section, in, h2)) return k; continue; }
        if (para(k)->section == section && !(para(k)->flags & SECTION)) return k;
        found = found ? -1 : k;
    }
    if (found > 0 && !isin) {
        /* one in this section could come still, but then it would be the only one that is defined later */
        if (para(found)->flags & SECTION || !section) return found;
    }
    k = newpara();
    para(k)->name = keep(s, strlen(s)); para(k)->hash = h;
    para(k)->section = section; para(k)->line = line;
    if (isin) para(k)->in = keep(in, strlen(in));
    return k;
}

int findpara(void)
{
    char s[62];

    if ((tok != T_NAME && tok != T_NUM) || tlen > 60) error("the name of a paragraph is missing", tbuf);
    strcpy(s, tbuf);
    next();
    return findpara1(s);
}

/* those that were asked for before they were there: which is which. An entry like that only leads on */
static void resolve(void)
{
    int k, j, found, more, h2;
    char s[256], in[256];

    for (k = 1; k <= nparas; k++) {
        if (!para(k)->name || para(k)->flags & DEFINED) continue;
        fetch(para(k)->name, s);
        *in = 0; h2 = 0;
        if (para(k)->in) { fetch(para(k)->in, in); h2 = hashof(in); }
        for (found = more = 0, j = 1; j <= nparas; j++) {
            if (!(para(j)->flags & DEFINED) || !isname(j, s, para(k)->hash)) continue;
            if (*in) { if (para(j)->section && !(para(j)->flags & SECTION) && isname(para(j)->section, in, h2)) found = j; continue; }
            if (para(j)->section == para(k)->section && !(para(j)->flags & SECTION)) { found = j; more = 0; break; }
            if (found) more = 1;
            found = j;
        }
        errorline = para(k)->line;
        if (!found) { warn("there is no paragraph of this name", s); continue; }
        if (more) { warn("there is more than one paragraph of this name; say in which section (OF)", s); continue; }
        para(k)->func = 0; para(k)->next = found; para(k)->last = para(found)->last;
    }
    errorline = 0;
}

static int inproc = 0;
static int declaring = 0;               /* in DECLARATIVES */
static int begin = 0;                   /* the first paragraph behind them */

static void startproc(int k)
{
    char s[256];

    if (here) para(here)->next = k;
    here = k;
    para(k)->func = ++things;
    if (!declaring && !begin) begin = k;
    if (para(k)->name) fetch(para(k)->name, s); else strcpy(s, "...");
    beginproc(things, s);
    inproc = 1;
}

static void stopproc(void)
{
    if (!inproc) return;
    op1(O_con, 0); op0(O_retf);
    endproc();
    inproc = 0;
}

/* the section ends: an entry without a function */
static void endsection(void)
{
    int k;

    stopproc();
    if (!section) return;
    k = newpara();
    para(here)->next = k;
    para(section)->last = k;
    here = k;
    section = 0;
}

/* the name is in s, and it is followed by a period or by SECTION */
static void heading(char *s, int issection)
{
    int k, h = hashof(s);

    if (issection) endsection(); else stopproc();
    for (k = 1; k <= nparas; k++) if (para(k)->flags & DEFINED && isname(k, s, h) && (issection ? para(k)->flags & SECTION : para(k)->section == section && !(para(k)->flags & SECTION)))
        warn(issection ? "there is a section of this name already" : "there is a paragraph of this name already", s);
    k = newpara();
    para(k)->name = keep(s, strlen(s)); para(k)->hash = h;
    para(k)->flags = DEFINED | (issection ? SECTION : 0);
    para(k)->section = section;
    if (issection) section = k;
    startproc(k);
}

/* the paragraph is long enough for a page: the next statement begins another function */
#define LONG 400
static int topara = 0;                  /* the paragraph's first piece */
static void cut(void)
{
    int k;

    stopproc();
    k = newpara();
    para(topara)->last = k;
    startproc(k);
}

/* ---- statements */
static int sentence = 0;                /* the label at the end of the sentence, if NEXT SENTENCE needs one */
struct loop { struct loop *out; int end, again; };
static struct loop *loops = 0;          /* PERFORMs in line that we are in */

static struct opnd *list[100];           /* operands of a statement; copied from here if a statement is in it */
static uchar rounded[100];
static int nlist;

static void add1(struct opnd *o) { if (nlist == 100) error("there are too many fields", 0); rounded[nlist] = 0; list[nlist++] = o; }

int isoperand(void)
{
    switch (tok) {
    case T_NAME: case T_NUM: case T_STR: case '-': case '+': case W_ALL: case W_ZERO: case W_ZEROS: case W_ZEROES: case W_SPACE: case W_SPACES:
    case W_QUOTE: case W_QUOTES: case W_HIGH_VALUE: case W_HIGH_VALUES: case W_LOW_VALUE: case W_LOW_VALUES: case W_FUNCTION: return 1;
    }
    return 0;
}

static struct opnd *numeric(struct opnd *o)
{
    if (!NUMBER(o) && !(o->kind == K_FIG && o->fig == '0')) error("this must be a number", 0);
    return o;
}

/* receivers: each with ROUNDED; edited ones only after GIVING */
static void receivers(int edited)
{
    struct opnd *o;

    do {
        o = receiver();
        if (!NUMBER(o) && !(edited && o->type == F_NED)) error("the result needs a field for a number", 0);
        add1(o);
        if (have(W_ROUNDED)) rounded[nlist - 1] = 1;
    } while (tok == T_NAME);
}

/* ON SIZE ERROR comes, or NOT: then what does not fit must be noticed */
static int sizephrase(void)
{
    if (tok != W_ON && tok != W_SIZE && !notphrase(W_SIZE, 0, 0)) return 0;
    op1(O_con, 0); opg(O_stg, extvar("cb_ws"), 0);
    return 1;
}

static void phrases(int is, int end)
{
    int no, done;

    if (is) {
        no = newlabel(); done = newlabel();
        opg(O_ldg, extvar("cb_ws"), 0);
        jump(O_jf, no);
        if (tok != W_NOT) { have(W_ON); want(W_SIZE, "SIZE is missing"); want(W_ERROR, "ERROR is missing"); statements(); }
        jump(O_jmp, done);
        label(no);
        if (notphrase(W_SIZE, 0, 0)) { next(); have(W_ON); want(W_SIZE, "SIZE is missing"); want(W_ERROR, "ERROR is missing"); statements(); }
        label(done);
    }
    have(end);
}

static void store(struct opnd *o, int how)
{
    op1(O_con, how);
    both(o);
    number1(9, 3, 0);
}

static void doop(int c) { number1(c == '+' ? 1 : c == '-' ? 2 : c == 'r' ? 3 : c == '*' ? 4 : c == '/' ? 5 : c == 'd' ? 7 : 8, 0, 0); }

/* field o += from, or -= */
void addto(struct opnd *o, struct opnd *from, int how, int sub)
{
    int neg = 0, k, v;
    struct node *n;

    if (!(how & 2) && small(o)) {
        n = node(sub ? N_SUB : N_ADD, leaf(o), leaf(from));
        if (o->type == F_COMP5 ? small(from) : intable(n, &neg)) {
            if (!neg || o->flags & SIGNED) {
                loadnode(n);
                if (o->type != F_COMP5) { for (v = 1, k = 0; k < o->digits; k++) v *= 10; op1(O_con, v); op0(O_mod); }
                storeint(o);
                return;
            }
        }
    }
    op1(O_con, sub); op1(O_con, how);
    both(from); both(o);
    number1(11, 6, 0);
}

/* the number on the stack into the fields from list[k] on */
static void giving(int k, int how)
{
    for (; k < nlist; k++) store(list[k], how | rounded[k] | (k < nlist - 1 ? 4 : 0));
}

static void loadopnd(struct opnd *o) { load(leaf(o)); }

static void addsub(int sub)
{
    int n, k, is, how;

    next();
    nlist = 0;
    if (tok == W_CORR || tok == W_CORRESPONDING) {
        next();
        add1(operand());
        if (tok != (sub ? W_FROM : W_TO)) error(sub ? "FROM is missing" : "TO is missing", tbuf);
        next();
        add1(receiver());
        k = have(W_ROUNDED);
        is = sizephrase();
        corresponding(list[0], list[1], sub ? '-' : '+', (is ? 2 : 0) | k);
        goto end;
    }
    while (isoperand()) add1(numeric(operand()));
    n = nlist;
    if (!n) error("a number is missing", tbuf);
    if (tok == (sub ? W_FROM : W_TO)) {
        next();
        if (sub) {                              /* FROM b GIVING c: b need not be a field */
            add1(numeric(operand()));
            if (tok == W_GIVING) goto give;
            if (list[n]->kind != K_ITEM) error("the result needs a field", 0);
            if (have(W_ROUNDED)) rounded[n] = 1;
            if (tok == T_NAME) receivers(0);
        } else {
            while (isoperand()) { add1(numeric(operand())); if (have(W_ROUNDED)) rounded[nlist - 1] = 1; }
            if (tok == W_GIVING) goto give;
        }
        if (nlist == n) error("the result needs a field", 0);
        for (k = n; k < nlist; k++) if (list[k]->kind != K_ITEM) error("the result needs a field", 0);
        is = sizephrase(); how = is ? 2 : 0;
        if (n == 1) once(list[0]);
        for (k = 1; n == 1 && k < nlist - 1; k++) if (overlap(list[0], list[k])) break;
        if (n == 1 && k >= nlist - 1) for (k = 1; k < nlist; k++) addto(list[k], list[0], how | rounded[k], sub);
        else {
            loadopnd(list[0]);
            for (k = 1; k < n; k++) { loadopnd(list[k]); doop('+'); }
            for (k = n; k < nlist; k++) {
                if (k < nlist - 1) doop('d');
                loadopnd(list[k]);
                doop(sub ? 'r' : '+');
                store(list[k], how | rounded[k]);
            }
        }
        goto end;
    }
    if (sub) error("FROM is missing", tbuf);
give:
    want(W_GIVING, "TO or GIVING is missing");
    {
        int m = nlist;

        receivers(1);
        is = sizephrase(); how = is ? 2 : 0;
        loadopnd(list[0]);
        for (k = 1; k < (sub ? n : m); k++) { loadopnd(list[k]); doop('+'); }
        if (sub) { loadopnd(list[n]); doop('r'); }
        giving(m, how);
    }
end:
    phrases(is, sub ? W_END_SUBTRACT : W_END_ADD);
}

static void multiply(void)
{
    struct opnd *a, *b;
    int is, k, how;

    next();
    a = numeric(operand());
    want(W_BY, "BY is missing");
    nlist = 0;
    add1(b = numeric(operand()));
    if (have(W_GIVING)) {
        nlist = 0;
        receivers(1);
        is = sizephrase(); how = is ? 2 : 0;
        loadopnd(a); loadopnd(b); doop('*');
        giving(0, how);
    } else {
        if (b->kind != K_ITEM) error("the result needs a field", 0);
        if (have(W_ROUNDED)) rounded[0] = 1;
        if (tok == T_NAME) receivers(0);
        is = sizephrase(); how = is ? 2 : 0;
        loadopnd(a);
        for (k = 0; k < nlist; k++) { if (k < nlist - 1) doop('d'); loadopnd(list[k]); doop('*'); store(list[k], how | rounded[k]); }
    }
    phrases(is, W_END_MULTIPLY);
}

static void divide(void)
{
    struct opnd *a, *b, *r;                     /* a / b */
    int is, k, how, by;

    next();
    a = numeric(operand());
    by = tok == W_BY;
    if (!by && tok != W_INTO) error("INTO or BY is missing", tbuf);
    next();
    nlist = 0;
    add1(b = numeric(operand()));
    if (!by) { r = a; a = b; b = r; }
    if (tok != W_GIVING) {
        if (by) error("GIVING is missing", tbuf);
        if (a->kind != K_ITEM) error("the result needs a field", 0);
        if (have(W_ROUNDED)) rounded[0] = 1;
        if (tok == T_NAME) receivers(0);
        is = sizephrase(); how = is ? 2 : 0;
        if (nlist > 1) loadopnd(b);
        for (k = 0; k < nlist; k++) {
            if (k < nlist - 1) doop('d');
            loadopnd(list[k]);
            if (nlist > 1) doop('s'); else loadopnd(b);
            doop('/');
            store(list[k], how | rounded[k]);
        }
    } else {
        next();
        nlist = 0;
        receivers(1);
        if (have(W_REMAINDER)) {
            struct opnd *q = list[0];

            k = rounded[0];
            if (nlist > 1) error("REMAINDER needs one quotient", 0);
            r = receiver();
            if (!NUMBER(r) && r->type != F_NED) error("the result needs a field for a number", 0);
            is = sizephrase(); how = is ? 2 : 0;
            if (!is) { op1(O_con, 0); opg(O_stg, extvar("cb_ws"), 0); }
            loadopnd(a); loadopnd(b); loadopnd(a); loadopnd(b); doop('/');
            store(q, how | k | 4);
            opb(O_lag, describe(q)); number1(10, 1, 0);
            doop('*'); doop('-');
            store(r, how | 8);
        } else {
            is = sizephrase(); how = is ? 2 : 0;
            loadopnd(a); loadopnd(b); doop('/');
            giving(0, how);
        }
    }
    phrases(is, W_END_DIVIDE);
}

static void compute(void)
{
    struct node *n;
    int is, how, neg = 0, k, v;

    next();
    nlist = 0;
    receivers(1);
    if (tok != '=' && tok != W_EQUAL) error("= is missing", tbuf);
    next();
    n = expression();
    if (n->op >= N_COND) error("this is no number", 0);
    if (n->op == N_OPND) numeric(n->o);
    is = sizephrase(); how = is ? 2 : 0;
    if (!is && nlist == 1 && small(list[0]) && intable(n, &neg) && (!neg || list[0]->flags & SIGNED)) {
        loadnode(n);
        if (list[0]->type != F_COMP5) { for (v = 1, k = 0; k < list[0]->digits; k++) v *= 10; op1(O_con, v); op0(O_mod); }
        storeint(list[0]);
    } else { load(n); giving(0, how); }
    phrases(is, W_END_COMPUTE);
}

static void moves(void)
{
    struct opnd *from, *to;

    next();
    if (tok == W_CORR || tok == W_CORRESPONDING) {
        next();
        from = operand();
        want(W_TO, "TO is missing");
        do corresponding(from, receiver(), 0, 0); while (tok == T_NAME);
        return;
    }
    from = operand();
    want(W_TO, "TO is missing");
    do {
        to = receiver();
        if (tok == T_NAME && (from->kind == K_ITEM || from->kind == K_FUNC)) once(from);
        checkmove(to, from);
        move(to, from);
    } while (tok == T_NAME);
}

static void ifs(void)
{
    struct node *n;
    int no = newlabel(), done;

    next();
    n = condition();
    have(W_THEN);
    branch(n, no, 0);
    statements();
    if (have(W_ELSE)) {
        done = newlabel();
        jump(O_jmp, done);
        label(no);
        statements();
        label(done);
    } else label(no);
    have(W_END_IF);
}

/* one subject with one object of WHEN */
static struct node *when1(struct node *s)
{
    struct node *n, *m;
    int neg = 0;

    if (have(W_ANY)) return node(N_TRUE, 0, 0);
    if (tok == W_TRUE || tok == W_FALSE) {
        neg = tok == W_FALSE;
        next();
        if (s->op < N_COND) error("TRUE or FALSE cannot be here", 0);
        return neg ? node(N_NOT, s, 0) : s;
    }
    if (s->op >= N_COND) {
        n = condition();
        if (s->op == N_TRUE) return n;
        if (s->op == N_FALSE) return node(N_NOT, n, 0);
        return node(N_OR, node(N_AND, s, n), node(N_AND, node(N_NOT, s, 0), node(N_NOT, n, 0)));
    }
    if (have(W_NOT)) neg = 1;
    n = expression();
    if (n->op >= N_COND) error("a value is missing", 0);
    if (tok == W_THRU || tok == W_THROUGH) {
        next();
        m = expression();
        if (m->op >= N_COND) error("a value is missing", 0);
        n = node(N_AND, relation(s, R_GE, n), relation(s, R_LE, m));
    } else n = relation(s, R_EQ, n);
    return neg ? node(N_NOT, n, 0) : n;
}

static void evaluate(void)
{
    struct node *s[10], *n, *w;
    int ns = 0, k, no, body, done = newlabel();

    do {
        next();
        if (ns == 10) error("there are too many subjects", 0);
        if (have(W_TRUE)) s[ns++] = node(N_TRUE, 0, 0);
        else if (have(W_FALSE)) s[ns++] = node(N_FALSE, 0, 0);
        else s[ns++] = expression();
    } while (tok == W_ALSO);
    if (tok != W_WHEN) error("WHEN is missing", tbuf);
    while (tok == W_WHEN) {
        no = newlabel(); body = newlabel();
        while (tok == W_WHEN) {
            next();
            if (have(W_OTHER)) {
                if (tok == W_WHEN) error("WHEN OTHER must be the last one", 0);
                label(body);
                statements();
                if (tok == W_WHEN) error("WHEN OTHER must be the last one", 0);
                goto ended;
            }
            for (w = 0, k = 0; k < ns; k++) {
                if (k) want(W_ALSO, "ALSO is missing");
                n = when1(s[k]);
                w = w ? node(N_AND, w, n) : n;
            }
            if (tok == W_WHEN) branch(w, body, 1); else branch(w, no, 0);
        }
        label(body);
        statements();
        jump(O_jmp, done);
        label(no);
    }
ended:
    label(done);
    have(W_END_EVALUATE);
}

/* ---- PERFORM */
static int procedure1, procedure2;      /* from, to; 0: in line */

static void body(void)
{
    if (procedure1) { op1(O_con, procedure2); op1(O_con, procedure1); call("cb_perform", 2, 0); return; }
    statements();
}

struct varying { struct opnd *x, *from, *by; struct node *until; };

static void step(struct varying *v) { addto(v->x, v->by, 0, 0); }

static void perform(void)
{
    int p1 = 0, p2 = 0, after = 0, saved, k, n, end, again, l, cycle;
    struct varying v[7];
    struct node *until;
    struct loop loop;
    struct opnd *o;
    int first;

    next();
    saved = localsave();
    end = newlabel();
    /* a name can be that of a paragraph or of a field: PERFORM N TIMES. Only the word after it tells */
    if (tok == T_NAME || tok == T_NUM) {
        char s[62];
        int num = tok == T_NUM;

        strcpy(s, tbuf);
        if (!num) {
            int h = hashof(s);

            for (k = 1, n = 0; k <= nitems && !n; k++) if (item(k)->name && item(k)->hash == h) { char t[256]; fetch(item(k)->name, t); n = strcmp(s, t) == 0; }
        } else n = 1;
        if (n) {
            if (num) {                          /* or a paragraph with a number for its name */
                if (tlen > 60) error("this number is too long", 0);
                next();
                o = number(atol(s));
                if (tok != W_TIMES) { p1 = p2 = findpara1(s); goto thru; }
            } else {
                o = named(finditem());

            }
            if (tok != W_TIMES) error("TIMES is missing", tbuf);
            goto times;
        }
        p1 = p2 = findpara();
thru:
        if (tok == W_THRU || tok == W_THROUGH) { next(); p2 = findpara(); }
        if (isoperand()) {
            o = operand();
            if (tok != W_TIMES) error("TIMES is missing", tbuf);
            goto times;
        }
    }
    loop.out = loops; loop.end = end;
    if (have(W_WITH) || tok == W_TEST) {
        want(W_TEST, "TEST is missing");
        if (have(W_AFTER)) after = 1; else want(W_BEFORE, "BEFORE or AFTER is missing");
    }
    if (have(W_UNTIL)) {
        until = condition();
        again = newlabel(); cycle = newlabel();
        loop.again = cycle;
        if (!p1) loops = &loop;
        if (after) {
            label(again);
            procedure1 = p1; procedure2 = p2; body();
            label(cycle);
            branch(until, again, 0);
        } else {
            jump(O_jmp, cycle);
            label(again);
            procedure1 = p1; procedure2 = p2; body();
            label(cycle);
            branch(until, again, 0);
        }
        goto done;
    }
    if (tok == W_VARYING) {
        n = 0;
        do {
            if (n == 7) error("there are too many AFTER", 0);
            next();
            v[n].x = receiver();
            if (!NUMBER(v[n].x)) error("this must be a number", 0);
            want(W_FROM, "FROM is missing"); v[n].from = numeric(operand());
            want(W_BY, "BY is missing"); v[n].by = numeric(operand());
            want(W_UNTIL, "UNTIL is missing"); v[n].until = condition();
            n++;
        } while (tok == W_AFTER);
        if (n > 1 && !p1 && 0) error("AFTER needs the name of a paragraph", 0);
        for (k = 0; k < n; k++) move(v[k].x, v[k].from);
        cycle = newlabel(); loop.again = cycle;
        if (!p1) loops = &loop;
        if (after) {
            again = newlabel(); label(again);
            procedure1 = p1; procedure2 = p2; body();
            label(cycle);
            for (k = n - 1; k >= 0; k--) {
                l = newlabel();
                branch(v[k].until, l, 1);
                step(v + k);
                for (first = k + 1; first < n; first++) move(v[first].x, v[first].from);
                jump(O_jmp, again);
                label(l);
            }
        } else {
            int test[7], inc[7];

            for (k = 0; k < n; k++) { test[k] = newlabel(); inc[k] = newlabel(); }
            for (k = 0; k < n; k++) { label(test[k]); branch(v[k].until, k ? inc[k - 1] : end, 1); }
            procedure1 = p1; procedure2 = p2; body();
            label(cycle);
            for (k = n - 1; k >= 0; k--) {
                label(inc[k]);
                step(v + k);
                if (k + 1 < n) move(v[k + 1].x, v[k + 1].from);
                jump(O_jmp, test[k]);
            }
        }
        goto done;
    }
    if (p1) { procedure1 = p1; procedure2 = p2; body(); goto finished; }
    /* PERFORM ... END-PERFORM, once */
    loop.again = end; loops = &loop;
    procedure1 = 0; body();
    goto done;
times:
    next();
    loop.out = loops; loop.end = end;
    again = newlabel(); cycle = newlabel(); loop.again = cycle;
    if (!p1) loops = &loop;
    if (small(o)) {
        n = local(2);
        loadint(o); op1(O_stl, n);
        jump(O_jmp, cycle);
        label(again);
        op2(O_incl, n, -1);
        procedure1 = p1; procedure2 = p2; body();
        label(cycle);
        op1(O_ldl, n); op1(O_con, 0); op0(O_gt); jump(O_jt, again);
    } else {
        n = local(4);
        both(numeric(o)); call("cb_long", 2, 2); op1(O_lal, n); op0(O_lsa);
        jump(O_jmp, cycle);
        label(again);
        op1(O_lal, n); op0(O_lld); op1(O_con, 1); op1(O_con, 0); op0(O_lsub); op1(O_lal, n); op0(O_lsa);
        procedure1 = p1; procedure2 = p2; body();
        label(cycle);
        op1(O_lal, n); op0(O_lld); op1(O_con, 0); op1(O_con, 0); op0(O_lcmp); op1(O_con, 0); op0(O_gt); jump(O_jt, again);
    }
done:
    if (!p1) { loops = loop.out; want(W_END_PERFORM, "END-PERFORM is missing"); }
finished:
    label(end);
    localend(saved);
}

/* ---- the others */
static char text1[LONGEST + 2];
static int ntext = 0;
static void flushtext(void)
{
    if (!ntext) return;
    op1(O_con, ntext); opb(O_lag, textdata(text1, ntext));
    call("cb_shows", 2, 0);
    ntext = 0;
}

static void addtext(char *s, int n)
{
    if (ntext + n > LONGEST) flushtext();
    memcpy(text1 + ntext, s, n);
    ntext += n;
}

static void show1(struct opnd *o)
{
    int k;

    if (o->kind == K_ITEM || o->kind == K_FUNC) { flushtext(); both(o); call("cb_show", 2, 0); return; }
    if (o->neg) addtext("-", 1);
    if (o->kind == K_NUM) { addtext(o->text, o->size - o->scale); if (o->scale > 0) { addtext(".", 1); addtext(o->text + o->size - o->scale, o->scale); } return; }
    for (k = 0; k < o->size; k++) addtext(o->text + k, 1);
}

static void display(void)
{
    struct opnd *o[24];
    int k, n = 0, placed = 0;

    next();
    ntext = 0;
    if (!isoperand()) error("a field or a literal is missing", tbuf);
    while (isoperand()) {
        n = 0;
        while (isoperand() && !isplace()) {
            if (n == 24) { if (placed) error("this statement is too long", 0); for (k = 0; k < n; k++) show1(o[k]); n = 0; }
            if (tok == T_NUM || tok == '-' || tok == '+') {     /* as it is written */
                struct opnd *q = (struct opnd *)temp(sizeof(struct opnd));

                q->kind = K_STR; q->type = F_ALNUM;
                q->text = (char *)temp(LONGEST);
                if (tok != T_NUM) { q->text[q->size++] = tok; next(); if (tok != T_NUM) error("a number is missing", tbuf); }
                memcpy(q->text + q->size, tbuf, tlen); q->size += tlen;
                next();
                o[n++] = q;
                continue;
            }
            if (tok == T_NAME && !figure(tok) && (strcmp(tbuf, "LENGTH") || isitem())) {
                k = finditem();
                if (item(k)->type == F_SCREEN) {
                    if (n) error("a screen needs a DISPLAY of its own", 0);
                    showscreen(k);
                    placed = 1;
                    continue;
                }
                o[n++] = named(k);
            } else o[n++] = operand();
        }
        if (!n) { if (placed) break; error("a field or a literal is missing", tbuf); }
        if ((k = displayat(o, n)) == 2) { have(W_END_DISPLAY); return; }
        if (k) {
            placed = 1;
            for (k = 0; k < n; k++) show1(o[k]);
            flushtext();
        } else {
            for (k = 0; k < n; k++) show1(o[k]);       /* (behind one with a place: right behind it) */
            if (placed) flushtext();
            break;
        }
    }
    if (placed) { have(W_WITH); if (have(W_NO)) have(W_ADVANCING); if (n) call("cb_atend", 0, 0); have(W_END_DISPLAY); return; }
    if (tok == W_UPON) { next(); if (tok != T_NAME) error("UPON what?", tbuf); next(); }
    if (tok == W_WITH || tok == W_NO) {
        have(W_WITH);
        want(W_NO, "this is not known: NO is missing"); have(W_ADVANCING);
        flushtext();
        call("cb_flush", 0, 0);
    } else {
        addtext("\015", 1);            /* ('\\n' is 13 only for our own C) */
        flushtext();
    }
    have(W_END_DISPLAY);
}

static void accept1(void)
{
    struct opnd *o;
    int k = -1;

    next();
    if (tok != T_NAME) error("the name of a field is missing", tbuf);
    k = finditem();
    if (item(k)->type == F_SCREEN) { acceptscreen(k); return; }
    o = named(k);
    k = -1;
    if (isplace()) { acceptat(o); return; }
    if (have(W_FROM)) {
        switch (tok) {
        case W_DATE: next(); k = have(W_YYYYMMDD) ? 4 : 0; break;
        case W_DAY: next(); k = have(W_YYYYDDD) ? 5 : 1; break;
        case W_TIME: next(); k = 2; break;
        case W_DAY_OF_WEEK: next(); k = 3; break;
        case T_NAME: if (mnemonic()) { next(); both(o); call("cb_accept", 2, 0); have(W_END_ACCEPT); return; }
            if (is("CRT")) { next(); acceptat(o); return; }
            k = is("ARGUMENT-NUMBER") ? 0 : is("ARGUMENT-VALUE") ? 1 : is("COMMAND-LINE") ? 2 : -1;
            if (k >= 0) { next(); op1(O_con, k); both(o); call("cb_arg", 3, 1); onphrase(-1, "EXCEPTION"); have(W_END_ACCEPT); return; }    /* no break */
        default: error("ACCEPT FROM what?", tbuf);
        }
        op1(O_con, k); both(o); call("cb_when", 3, 0);
    } else { both(o); call("cb_accept", 2, 0); }
    have(W_END_ACCEPT);
}

static void goback(int k) { op1(O_con, k); op0(O_retf); }

static void goes(void)
{
    int to[61], l[61], n = 0, k;
    struct opnd *o;

    next(); have(W_TO);
    do {
        if (n == 60) error("there are too many paragraphs", 0);
        to[n++] = findpara();
    } while (tok == T_NAME || tok == T_NUM);
    if (tok != W_DEPENDING) { if (n > 1) error("DEPENDING is missing", tbuf); goback(*to); return; }
    next(); have(W_ON);
    o = receiver();
    if (!NUMBER(o) || o->scale > 0) error("this must be a whole number", 0);
    loadint(o);
    for (k = 0; k < n; k++) caseq(k + 1, l[k] = newlabel());
    op0(O_drop);
    to[n] = newlabel();
    jump(O_jmp, to[n]);
    for (k = 0; k < n; k++) { label(l[k]); goback(to[k]); }
    label(to[n]);
}

static void exits(void)
{
    next();
    if (have(W_PROGRAM)) { call("cb_exitprogram", 0, 0); return; }
    if (have(W_PARAGRAPH)) { goback(-topara); return; }
    if (have(W_SECTION)) { if (!section) error("this is in no section", 0); goback(-section); return; }
    if (have(W_PERFORM)) {
        if (!loops) error("this is in no PERFORM", 0);
        jump(O_jmp, have(W_CYCLE) ? loops->again : loops->end);
    }
}

/* SET index TO n, UP BY n; SET condition TO TRUE */
static void sets(void)
{
    int k, up, n = 0, ns = 0, switches[16];
    struct opnd *o, *v;

    next();
    nlist = 0;
    while (tok == T_NAME) {
        k = finditem();
        if (item(k)->type == F_COND) {
            struct node *c;

            o = itemopnd(item(k)->parent);
            subscripts(o, item(k)->parent);
            for (c = condname(k, o); c->op != N_REL; c = c->l) ;        /* the first value */
            v = c->r->o;
            add1(o); add1(v); n++;
            continue;
        }
        if (item(k)->level == SWITCH) {
            switches[ns++] = k;
            if (ns < 16 && !have(W_TO)) continue;
            up = tok == W_ON;
            if (!up && tok != W_OFF) error("ON or OFF is missing", tbuf);
            next();
            while (ns) { address(itemopnd(switches[--ns])); op1(O_con, '0' + up); call("cb_setswitch", 2, 0); }
            if (tok != T_NAME) return;
            continue;
        }
        o = named(k);
        if (!NUMBER(o)) error("SET needs an index or a condition", 0);
        add1(o);
    }
    if (n) {
        if (nlist != 2 * n) error("SET cannot have both, indexes and conditions", 0);
        want(W_TO, "TO is missing"); want(W_TRUE, "TRUE is missing");
        for (k = 0; k < nlist; k += 2) {
            o = list[k];
            if (list[k + 1]->kind == K_STR && (o->type == F_NED || o->type == F_ANED)) o->type = F_ALNUM;    /* as VALUE does it */
            move(o, list[k + 1]);
        }
        return;
    }
    if (!nlist) error("SET what?", tbuf);
    if (have(W_TO)) {
        v = numeric(operand());
        if (nlist > 1 && (v->kind == K_ITEM || v->kind == K_FUNC)) once(v);     /* TO N (I) sets I, too, perhaps */
        for (k = 0; k < nlist; k++) move(list[k], v);
        return;
    }
    up = tok == W_UP;
    if (!up && tok != W_DOWN) error("TO, UP or DOWN is missing", tbuf);
    next(); want(W_BY, "BY is missing");
    v = numeric(operand());
    if (nlist > 1 && (v->kind == K_ITEM || v->kind == K_FUNC)) once(v);
    for (k = 0; k < nlist - 1; k++) if (overlap(v, list[k])) break;
    if (k >= nlist - 1) { for (k = 0; k < nlist; k++) addto(list[k], v, 0, !up); return; }
    loadopnd(v);                                                /* it changes itself */
    for (k = 0; k < nlist; k++) {
        if (k < nlist - 1) doop('d');
        loadopnd(list[k]); doop(up ? '+' : 'r'); store(list[k], 0);
    }
}

static int statement(void)
{
    switch (tok) {
    case W_MOVE: moves(); break;
    case W_ADD: addsub(0); break;
    case W_SUBTRACT: addsub(1); break;
    case W_MULTIPLY: multiply(); break;
    case W_DIVIDE: divide(); break;
    case W_COMPUTE: compute(); break;
    case W_IF: ifs(); break;
    case W_EVALUATE: evaluate(); break;
    case W_PERFORM: perform(); break;
    case W_DISPLAY: display(); break;
    case W_ACCEPT: accept1(); break;
    case W_GO: goes(); break;
    case W_EXIT: exits(); break;
    case W_SET: sets(); break;
    case W_CONTINUE: next(); break;
    case W_GOBACK: next(); call("cb_goback", 0, 0); break;
    case W_CALL: callprogram(); break;
    case W_CANCEL: cancel(); break;
    case W_STOP:
        next();
        want(W_RUN, "RUN is missing");
        if (!have(W_RETURNING)) have(W_GIVING);
        if (isoperand()) { loadint(numeric(operand())); call("cb_stop", 1, 0); }
        else call("cb_stoprun", 0, 0);
        break;
    case W_NEXT:
        next(); want(W_SENTENCE, "SENTENCE is missing");
        if (!sentence) sentence = newlabel();
        jump(O_jmp, sentence);
        break;
    case W_OPEN: openfiles(); break;
    case W_CLOSE: closefiles(); break;
    case W_READ: readfile(); break;
    case W_WRITE: writefile(0); break;
    case W_REWRITE: writefile(1); break;
    case W_DELETE: deletefile(); break;
    case W_START: startfile(); break;
    case W_UNLOCK: unlockfile(); break;
    case W_USE: error("USE must be the first sentence of a section in DECLARATIVES", 0);
    case W_STRING: strings(); break;
    case W_UNSTRING: unstring(); break;
    case W_INSPECT: inspect(); break;
    case W_INITIALIZE: initialize(); break;
    case W_SEARCH: search(); break;
    case W_INITIATE: initiates(0); break;
    case W_GENERATE: generate(); break;
    case W_TERMINATE: initiates(1); break;
    case W_SUPPRESS: suppress(); break;
    case W_SORT: sorting(0); break;
    case W_MERGE: sorting(1); break;
    case W_RELEASE: release(); break;
    case W_RETURN: returns(); break;
    case W_ALTER: case W_REPLACE:
        error("this statement is not known yet", tbuf);
    default: return 0;
    }
    return 1;
}

static int depth = 0;
void statements(void)
{
    unsigned mark;
    int frame;

    depth++;
    for (;;) {
        mark = used; frame = localsave();
        if (depth == 1 && ninstr > LONG && !sentence) cut();
        if (!statement()) break;
        used = mark; localend(frame);
    }
    depth--;
}

/* where it begins; and the number of the list of its paragraphs. The end: at PROGRAM of END PROGRAM, or at a program in this one, or T_END */
int procedures(int *table)
{
    static int begun;                   /* 1: USING was there */
    char s[62];
    int k;

    nparas = here = section = inproc = declaring = begin = 0;
    want(W_PROCEDURE, "PROCEDURE DIVISION is missing"); want(W_DIVISION, "DIVISION is missing");
    begun = 0;
    if (setjmp(again)) {
        depth = 0; loops = 0;
        while (tok != '.' && tok != T_END) next();
        if (tok == '.') next();
    }
    if (!begun) {
        begun = 1;
        using(); want('.', "a period is missing");
    }
    if (begun == 1) { begun = 2; if (have(W_DECLARATIVES)) { declaring = 1; want('.', "a period is missing"); } }
    while (tok != T_END && tok != W_IDENTIFICATION && tok != W_ID) {
        used = 0; depth = 0; sentence = 0; loops = 0; waiting = 0;
        localend(0);
        if (tok == W_END) {
            next();
            if (declaring && tok == W_DECLARATIVES) { next(); want('.', "a period is missing"); endsection(); usebegins(); declaring = 0; continue; }
            if (tok != W_PROGRAM) error("this cannot be here", "END");
            break;
        }
        if (tok == T_NAME || tok == T_NUM) {
            strcpy(s, tbuf);
            next();
            if (tok == W_SECTION) { next(); if (tok == T_NUM) next(); if (tok != '.') error("a period is missing", tbuf); next(); heading(s, 1);
                if (declaring && tok == W_USE) { use(section); want('.', "a period is missing"); } }
            else if (tok == '.') { next(); heading(s, 0); }
            else error("this is no statement", s);
            topara = here;
            continue;
        }
        if (!inproc) { k = newpara(); para(k)->flags = DEFINED; startproc(k); topara = k; }
        if (tok == '.') { next(); continue; }
        statements();
        if (tok != '.') { if (tok == T_END) error("a period is missing at the end", 0); error("this is no statement, or it cannot be here", tbuf); }
        if (sentence) label(sentence);
        next();
    }
    endsection();
    resolve();
    if (declaring) warn("END DECLARATIVES is missing", 0);
    *table = ++things;
    begindata(*table);
    for (k = 0; k < 3; k++) dataword(0);
    for (k = 1; k <= nparas; k++) { datafunction(para(k)->func); dataword(para(k)->next); dataword(para(k)->last); }
    enddata();
    return begin ? begin : 1;
}
