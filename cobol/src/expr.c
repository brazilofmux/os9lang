/* Operands, arithmetic expressions, conditions */
#include "cob.h"

struct node *node(int op, struct node *l, struct node *r)
{
    struct node *n = (struct node *)temp(sizeof(struct node));

    n->op = op; n->l = l; n->r = r;
    return n;
}

struct node *leaf(struct opnd *o)
{
    struct node *n = node(N_OPND, 0, 0);

    n->o = o;
    return n;
}

/* ---- operands */
struct opnd *itemopnd(int k)
{
    struct opnd *o = (struct opnd *)temp(sizeof(struct opnd));
    struct item *i = item(k);

    o->kind = K_ITEM; o->item = k;
    o->type = i->type; o->flags = i->flags; o->digits = i->digits; o->scale = i->scale; o->size = i->size; o->at = i->at; o->base = i->base;
    if (i->odo && item(i->odo)->occurs) { o->dyn = D_UPTO; o->most = i->size; }
    return o;
}

struct opnd *number(long v)
{
    struct opnd *o = (struct opnd *)temp(sizeof(struct opnd));

    o->kind = K_NUM; o->type = F_DISP;
    if (v < 0) { o->neg = 1; v = -v; o->flags = SIGNED; }
    o->text = (char *)temp(12);
    sprintf(o->text, "%ld", v);
    o->size = o->digits = strlen(o->text);
    return o;
}

/* tbuf is the text of a number */
static struct opnd *literal(void)
{
    struct opnd *o = (struct opnd *)temp(sizeof(struct opnd));
    char *p, *q;

    o->kind = K_NUM; o->type = F_DISP;
    q = o->text = (char *)temp(tlen + 2);
    for (p = tbuf; *p == '0' && isdigit(p[1] & 255); p++) *q++ = '0';
    if (!strchr(p, '.')) o->zeros = q - o->text;
    o->text = q;
    for (; *p; p++) if (*p == '.') o->scale = strlen(p + 1); else *q++ = *p;
    if (q - o->text > 18) error("a number can have 18 digits", tbuf);
    o->size = o->digits = q - o->text;
    next();
    return o;
}

int figure(int t)
{
    if (t == T_NAME && symbols) return symbolic();
    switch (t) {
    case W_ZERO: case W_ZEROS: case W_ZEROES: return '0';
    case W_SPACE: case W_SPACES: return ' ';
    case W_QUOTE: case W_QUOTES: return '"';
    case W_HIGH_VALUE: case W_HIGH_VALUES: return highest;
    case W_LOW_VALUE: case W_LOW_VALUES: return lowest;
    }
    return 0;
}

int allok = 0;

/* (from:length) of o: o becomes that */
static void part(struct opnd *o)
{
    struct node *n, *m = 0;
    long from = 0, len = 0;

    if (o->type > F_DISP) error("only what is text, or digits, has parts", 0);
    next();
    n = arithmetic(1);
    want(':', "a : is missing");
    if (tok != ')') m = arithmetic(1);
    want(')', "a ) is missing");
    o->type = F_ALNUM; o->flags = o->digits = o->scale = 0; o->desc = 0;
    o->most = o->size; o->dyn = 0;
    if (n->op == N_OPND && n->o->kind == K_NUM) {
        from = atol(n->o->text);
        if (n->o->scale || n->o->neg || from < 1 || from > o->size) error("this part is not in the field", 0);
        o->at += (unsigned)from - 1; o->most -= (unsigned)from - 1;
    } else o->ofs = n;
    if (m && m->op == N_OPND && m->o->kind == K_NUM) {
        len = atol(m->o->text);
        if (m->o->scale || m->o->neg || len < 1 || len > o->most) error("this part is not in the field", 0);
        o->size = (unsigned)len;
    } else {
        if (!m && !o->ofs) { o->size = o->most; return; }
        o->size = o->most; o->len = m; o->dyn = D_PART;
    }
}

void partof(struct opnd *o)
{
    next();
    o->ofs = arithmetic(1);
    want(':', "a : is missing");
    if (tok != ')') o->len = arithmetic(1);
    want(')', "a ) is missing");
}

static int whole1(struct opnd *o) { return o->type >= F_DISP && o->type <= F_PACK && o->scale <= 0; }

static void subscript(struct sub *s, int k, int more)
{
    struct node *n, *l;
    long v;

    s->stride = item(k)->size; s->max = item(k)->occurs;
    if (tok == W_ALL) {
        if (!allok) error("ALL cannot be here", 0);
        next();
        s->loc = 1;                             /* (func.c puts the variable there) */
        return;
    }
    if (tok != T_NUM && tok != T_NAME && tok != '(' && tok != '+' && tok != '-' && tok != W_FUNCTION) error("a subscript is missing", tbuf);
    n = arithmetic(more ? 3 : 1);           /* (T (I +1) is one if there is only one, else two) */
    l = n->op == N_ADD || n->op == N_SUB ? n->l : n;
    if (n->op == N_OPND && n->o->kind == K_NUM) {
        if (n->o->scale) error("a subscript must be a whole number", 0);
        v = atol(n->o->text);
        if (n->o->neg || v < 1 || v > s->max) error("this table has no such element", 0);
        s->add = (int)v;
        return;
    }
    if (l->op == N_OPND && l->o->kind == K_ITEM && !l->o->nsub && (n == l || (n->r->op == N_OPND && n->r->o->kind == K_NUM && small(n->r->o) && !n->r->o->neg))) {
        if (!whole1(l->o)) error("a subscript must be a whole number", 0);
        s->item = l->o->item;
        if (n != l) { s->add = atoi(n->r->o->text); if (n->op == N_SUB) s->add = -s->add; }
        return;
    }
    if (n->op == N_OPND && !whole1(n->o)) error("a subscript must be a whole number", 0);
    s->n = n;
}

void subscripts(struct opnd *o, int k)
{
    int up[DIMS + 1], n = 0, j;

    for (; k; k = item(k)->parent) if (item(k)->occurs) {
        if (n == DIMS) error("a table can have seven dimensions", 0);
        up[n++] = k;
    }
    o->nsub = n;
    if (n) {
        if (tok != '(') { char t[256]; fetch(item(o->item)->name, t); error("a subscript is missing", t); }
        next();
        for (j = 0; j < n; j++) subscript(o->sub + j, up[n - 1 - j], j < n - 1);
        if (tok == ':') error("a subscript is missing before this part", 0);
        want(')', "a ) is missing");
    }
    if (tok == '(' && !comma) part(o);
}

/* item k, whose name was just read */
struct opnd *named(int k)
{
    struct opnd *o;

    if (item(k)->type >= F_COND) error(item(k)->type == F_COND ? "a condition cannot be here" : item(k)->type == F_REPORT ? "a report cannot be here" : "a screen cannot be here", 0);
    o = itemopnd(k);
    subscripts(o, k);
    return o;
}

struct opnd *operand(void)
{
    struct opnd *o;
    int k, neg;

    switch (tok) {
    case T_NAME:
        if (symbols && symbolic()) break;
        if (strcmp(tbuf, "LENGTH") == 0 && !isitem()) return function();      /* LENGTH OF */
        return named(finditem());
    case '+': case '-':
        neg = tok == '-';
        next();
        if (tok != T_NUM) error("a number is missing", tbuf);
        o = literal();
        o->neg = neg; o->flags |= SIGNED;
        return o;
    case T_NUM: return literal();
    case T_STR:
        o = (struct opnd *)temp(sizeof(struct opnd));
        o->kind = K_STR; o->type = F_ALNUM; o->size = tlen;
        o->text = (char *)temp(tlen + 1);
        memcpy(o->text, tbuf, tlen);
        if (!tlen) { o->size = 1; *o->text = ' '; }
        next();
        return o;
    case W_ALL:
        next();
        if (figure(tok)) return operand();
        if (tok != T_STR) error("a literal is missing", tbuf);
        o = operand();
        o->kind = K_ALL;
        return o;
    case W_FUNCTION: return function();
    }
    k = figure(tok);
    if (!k) error("a field or a literal is missing", tok == T_END ? "" : tbuf);
    o = (struct opnd *)temp(sizeof(struct opnd));
    o->kind = K_FIG; o->fig = k; o->size = 1;
    o->type = k == '0' ? F_DISP : F_ALNUM;
    if (k == '0') { o->digits = 1; }
    o->text = (char *)temp(2); o->text[0] = k;
    next();
    return o;
}

struct opnd *receiver(void)
{
    struct opnd *o;

    if (tok != T_NAME) error("the name of a field is missing", tok == T_END ? "" : tbuf);
    o = operand();
    if (o->kind == K_FUNC) error("a function cannot be changed", 0);
    if (o->dyn == D_UPTO) {             /* all of it, if it says itself how long it is */
        int k = item(item(o->item)->odo)->odo, up;

        for (up = k; up; up = item(up)->parent) if (up == o->item) o->dyn = 0;
    }
    return o;
}

struct opnd *astext(struct opnd *o)
{
    struct opnd *t;

    if (!o->zeros) return o;
    t = (struct opnd *)temp(sizeof(struct opnd));
    *t = *o;
    t->text -= o->zeros; t->size += o->zeros; t->digits += o->zeros; t->zeros = 0; t->desc = 0;
    return t;
}

static int constant(struct opnd *o) { return o->kind != K_ITEM && o->kind != K_FUNC; }

/* is this MOVE one that the standard has? */
void checkmove(struct opnd *to, struct opnd *from)
{
    if (NUMBER(from) && from->kind != K_FIG && to->type >= F_ALPHA && to->type <= F_ANED) {
        if (to->type == F_ALPHA) error("a number cannot be moved to a field of letters", 0);
        if (from->scale > 0) error("a number with decimals cannot be moved to a text", 0);
    }
    if (NUMBER(to) && from->type == F_ALPHA) error("letters cannot be moved to a number", 0);
}

/* ---- expressions and conditions; a condition can be in the parentheses of either */
static struct node *subject;            /* of the relation before: it can be left out */
static int subrel;
static struct node *either(void);
static int inargs = 0;                  /* see arithmetic */
static int orequal = 0;                 /* OR was read already */

int isnumeric(struct node *n)
{
    return n->op != N_OPND || NUMBER(n->o) || (n->o->kind == K_FIG && n->o->fig == '0');
}

/* what valueof kept */
struct opnd *kept(unsigned h)
{
    char s[256], *p, *q;
    int len = fetch(h, s);
    struct opnd *c = (struct opnd *)temp(sizeof(struct opnd));

    p = q = c->text = (char *)temp(len + 1);
    c->size = len - 1;
    c->type = F_ALNUM;
    memcpy(p, s + 1, len);
    if (*s == 'S') c->kind = K_STR;
    else if (*s == 'A') c->kind = K_ALL;
    else if (*s == 'F') { c->kind = K_FIG; c->fig = s[1] ? s[1] : 0; c->size = 1; if (s[1] == '0') { c->type = F_DISP; c->digits = 1; } }
    else {
        c->kind = K_NUM; c->type = F_DISP;
        if (*p == '-') { c->neg = 1; c->flags = SIGNED; p++; }
        for (; *p; p++) if (*p == '.') c->scale = strlen(p + 1); else *q++ = *p;
        *q = 0;
        c->size = c->digits = q - c->text;
    }
    return c;
}

struct node *condname(int k, struct opnd *o)
{
    uchar v[256];
    int n = fetch(item(k)->value, (char *)v), j, m;
    struct node *all = 0, *a, *x[2];

    for (j = 0; j < n; j += 4) {
        for (m = 0; m < 2; m++) {
            unsigned h = v[j + 2 * m] << 8 | v[j + 2 * m + 1];

            x[m] = h ? leaf(kept(h)) : 0;
        }
        if (x[1]) a = node(N_AND, relation(leaf(o), R_GE, x[0]), relation(leaf(o), R_LE, x[1]));
        else a = relation(leaf(o), R_EQ, x[0]);
        all = all ? node(N_OR, all, a) : a;
    }
    return all;
}

static struct node *primary(void)
{
    struct node *n;
    int k;

    if (tok == '(') {
        struct node *s = subject;
        int r = subrel;

        next();
        subject = 0;
        n = either();
        want(')', "a ) is missing");
        subject = s; subrel = r;
        return n;
    }
    if (tok == '-' || tok == '+') {
        k = tok;
        next();
        if (tok == T_NUM) { struct opnd *o = operand(); if (k == '-') { o->neg = 1; o->flags |= SIGNED; } return leaf(o); }
        n = primary();
        if (n->op >= N_COND || !isnumeric(n)) error("a number is missing", 0);
        return k == '-' ? node(N_NEG, n, 0) : n;
    }
    if (tok == T_NAME && !(symbols && symbolic())) {
        if (strcmp(tbuf, "LENGTH") == 0 && !isitem()) return leaf(function());
        k = finditem();
        if (item(k)->type == F_COND) {
            struct opnd *o = itemopnd(item(k)->parent);

            subscripts(o, item(k)->parent);
            if (o->ofs || o->len || o->type != item(item(k)->parent)->type) error("a condition has no parts", 0);
            return condname(k, o);
        }
        return leaf(named(k));
    }
    return leaf(operand());
}

static struct node *arith(int op, struct node *l, struct node *r)
{
    if (l->op >= N_COND || r->op >= N_COND || !isnumeric(l) || !isnumeric(r)) error("arithmetic needs numbers", 0);
    return node(op, l, r);
}

static struct node *powers(void)
{
    struct node *n = primary();

    while (tok == T_POWER) { next(); n = arith(N_POW, n, primary()); }
    return n;
}

static struct node *product(void)
{
    struct node *n = powers();
    int t;

    while (tok == '*' || tok == '/') { t = tok; next(); n = arith(t == '*' ? N_MUL : N_DIV, n, powers()); }
    return n;
}

static struct node *sum(void)
{
    struct node *n = product();
    int t;

    while ((tok == '+' || tok == '-') && !(comma & inargs)) { t = tok; next(); n = arith(t == '+' ? N_ADD : N_SUB, n, product()); }
    return n;
}

/* In parentheses, where others can follow. stop: 1: a comma ends it; 2: so does a sign that stands at what follows: A -1 are two */
struct node *arithmetic(int stop)
{
    struct node *s = subject, *n;
    int r = subrel, q = orequal, in = inargs;

    subject = 0; orequal = 0; inargs = stop;
    n = sum();
    if (n->op >= N_COND) error("a value is missing", 0);
    subject = s; subrel = r; orequal = q; inargs = in;
    return n;
}

struct node *relation(struct node *l, int rel, struct node *r)
{
    struct node *n = node(N_REL, l, r);

    n->rel = rel;
    return n;
}

/* an operator of a relation, or -1 */
static int relop(void)
{
    int r;

    switch (tok) {
    case '=': next(); return R_EQ;
    case T_NE: next(); return R_NE;
    case T_GE: next(); return R_GE;
    case T_LE: next(); return R_LE;
    case W_EQUAL: case W_EQUALS: next(); have(W_TO); return R_EQ;
    case '>': case '<': r = tok == '>' ? R_GT : R_LT; next(); break;
    case W_GREATER: case W_LESS: r = tok == W_GREATER ? R_GT : R_LT; next(); have(W_THAN); break;
    default: return -1;
    }
    return r;
}

static int isrelop(void)
{
    return tok == '=' || tok == T_NE || tok == T_GE || tok == T_LE || tok == '>' || tok == '<' || tok == W_EQUAL || tok == W_EQUALS || tok == W_GREATER || tok == W_LESS;
}

static uchar opposite[] = { R_NE, R_EQ, R_GE, R_GT, R_LE, R_LT };

/* GREATER THAN OR EQUAL TO: after OR there is EQUAL then, which can begin nothing else but a relation without its subject */
static int fullrelop(int word)
{
    int r = relop();

    if (word && (r == R_GT || r == R_LT) && tok == W_OR) {
        next();
        if (tok == W_EQUAL) { next(); have(W_TO); return r == R_GT ? R_GE : R_LE; }
        orequal = 1;
    }
    return r;
}

static struct node *comparison(void)
{
    struct node *l, *n;
    int neg = 0, r, what, k;

    if (subject && isrelop()) { l = subject; goto relate; }
    l = sum();
    if (l->op >= N_COND) return l;
    if (tok == W_IS) next();
    if (tok == W_NOT) { neg = 1; next(); }
    if (isrelop()) {
relate:
        r = fullrelop(tok == W_GREATER || tok == W_LESS);
        if (neg) r = opposite[r];
        subject = l; subrel = r;
        n = sum();
        if (n->op >= N_COND) error("a field is missing", 0);
        return relation(l, r, n);
    }
    what = -1;
    switch (tok) {
    case W_NUMERIC: what = 0; break;
    case W_ALPHABETIC: what = 1; break;
    case W_ALPHABETIC_LOWER: what = 2; break;
    case W_ALPHABETIC_UPPER: what = 3; break;
    case T_NAME: if (!symbols || !(k = classnamed())) break;
        next();
        if (l->op != N_OPND || constant(l->o) || l->o->type > F_DISP) error("a text is missing before this", 0);
        n = node(N_CLASS, l, 0); n->rel = 4; n->data = k;
        return neg ? node(N_NOT, n, 0) : n;
    case W_POSITIVE: what = 10 + R_GT; break;
    case W_NEGATIVE: what = 10 + R_LT; break;
    case W_ZERO: case W_ZEROS: case W_ZEROES: what = 10 + R_EQ; break;
    }
    if (what >= 0) {
        next();
        if (what < 10) {
            if (l->op != N_OPND || constant(l->o)) error("a field is missing before this", 0);
            n = node(N_CLASS, l, 0);
        } else {
            if (!isnumeric(l)) error("only a number has a sign", 0);
            n = node(N_SIGN, l, 0);
            what -= 10;
        }
        n->rel = what;
        return neg ? node(N_NOT, n, 0) : n;
    }
    if (neg) error("a relation is missing after NOT", tbuf);
    if (subject) return relation(subject, subrel, l);
    return l;
}

static struct node *negation(void)
{
    struct node *n;
    int r;

    if (subject && tok == W_IS) next();
    if (tok != W_NOT) return comparison();
    next();
    if (subject && isrelop()) {                 /* NOT belongs to the operator */
        r = opposite[fullrelop(tok == W_GREATER || tok == W_LESS)];
        subrel = r;
        n = sum();
        return relation(subject, r, n);
    }
    n = negation();
    if (n->op < N_COND) error("a condition is missing after NOT", 0);
    return node(N_NOT, n, 0);
}

static struct node *truth(struct node *n)
{
    if (n->op < N_COND) error("this is no condition", tbuf);
    return n;
}

static struct node *conjunction(void)
{
    struct node *n = negation();

    while (!orequal && tok == W_AND) { truth(n); next(); n = node(N_AND, n, truth(negation())); }
    return n;
}

static struct node *either(void)
{
    struct node *n = conjunction();

    while (tok == W_OR || orequal) {
        truth(n);
        if (orequal) orequal = 0; else next();
        n = node(N_OR, n, truth(conjunction()));
    }
    return n;
}

struct node *expression(void) { subject = 0; orequal = 0; return either(); }
struct node *condition(void) { return truth(expression()); }

/* ---------------------------------------------------------------- code */
int intable(struct node *n, int *neg)
{
    long a, b, r;
    int m = 0;
    struct opnd *o = n->o;

    switch (n->op) {
    case N_OPND:
        if (o->kind == K_FUNC) return 0;
        if (o->kind == K_FIG && o->fig == '0' && o->type == F_DISP) return 1;
        if (!small(o)) return 0;
        if (o->kind == K_NUM) { if (o->neg) *neg = 1; m = atoi(o->text); return m ? m : 1; }
        if (o->type == F_COMP5) { *neg = 1; return 32767; }
        if (o->flags & SIGNED) *neg = 1;
        for (m = 1, a = 0; a < o->digits; a++) m *= 10;
        return m - 1;
    case N_ADD: case N_SUB: case N_MUL:
        a = intable(n->l, neg); b = a ? intable(n->r, neg) : 0;
        if (!b) return 0;
        r = n->op == N_MUL ? a * b : a + b;
        if (n->op == N_SUB) *neg = 1;
        return r <= 32767 ? (int)r : 0;
    case N_NEG: *neg = 1; return intable(n->l, neg);
    }
    return 0;
}

void loadnode(struct node *n)
{
    if (n->op == N_OPND) { if (n->o->kind == K_FIG) op1(O_con, 0); else loadint(n->o); return; }
    loadnode(n->l);
    if (n->op == N_NEG) { op0(O_neg); return; }
    loadnode(n->r);
    op0(n->op == N_ADD ? O_addp : n->op == N_SUB ? O_sub : O_mul);
}

void intof(struct node *n)
{
    int neg = 0, k;
    struct opnd *o;

    if (intable(n, &neg)) { loadnode(n); return; }
    if (n->op == N_OPND) { loadint(n->o); return; }
    k = local(2);
    op1(O_con, 0); op1(O_stl, k);
    load(n);
    o = number(0L); o->type = F_COMP5; o->flags = SIGNED; o->size = 2; o->digits = 5;
    op1(O_con, 2); opb(O_lag, describe(o)); op1(O_lal, k); number1(9, 3, 0);
    op1(O_ldl, k);
}

int waiting = 0;                        /* the numbers on the runtime's stack: ../lib/pow.c has room for 20, and a function needs some */
void load(struct node *n)
{
    static char ops[] = { 0, 1, 2, 4, 5, 0, 6 };

    if (n->op == N_OPND) { if (n->o->kind == K_FUNC) funcvalue(n->o); else { both(n->o); number1(0, 2, 0); } return; }
    load(n->l);
    if (n->r) {
        if (++waiting == 15) { waiting = 0; error("this expression is too deep", 0); }
        load(n->r);
        waiting--;
    }
    if (n->op == N_POW) { call("cb_pow", 0, 0); return; }
    number1(ops[n->op], 0, 0);
}

static uchar swapped[] = { R_EQ, R_NE, R_GT, R_GE, R_LT, R_LE };
static uchar compares[] = { O_eq, O_ne, O_lt, O_le, O_gt, O_ge };

/* text against text, or a figurative constant on the right */
static void comparetext(struct opnd *a, struct opnd *b)
{
    int q = order();

    if (q) opg(O_lag, q, 0);
    if (b->kind == K_FIG) { op1(O_con, b->fig & 255); sized(a); call(q ? "cb_ocmpf" : "cb_cmpf", q ? 4 : 3, 1); return; }
    sized(b); sized(a);
    call(b->kind == K_ALL ? (q ? "cb_ocmpa" : "cb_cmpa") : q ? "cb_ocmpx" : "cb_cmpx", q ? 5 : 4, 1);
}


/* leaves an int, which is to be compared with 0: the result is the operator for it */
static int compare(struct node *l, int rel, struct node *r)
{
    struct opnd *a, *b;
    int neg = 0;

    if (intable(l, &neg) && intable(r, &neg)) {
        loadnode(l); loadnode(r);
        return rel | 16;
    }
    if (l->op == N_OPND && r->op == N_OPND && !(isnumeric(l) && isnumeric(r) && (l->o->kind == K_FUNC || r->o->kind == K_FUNC))) {
        a = l->o; b = r->o;
        if (constant(a) && !constant(b)) { a = b; b = l->o; rel = swapped[rel]; }
        if (b->kind == K_FIG && b->fig == '0' && b->type == F_DISP && NUMBER(a)) { both(a); number1(19, 2, 1); return rel; }
        if (b->kind == K_FIG || b->kind == K_ALL) {
            if (a->kind == K_FIG || a->kind == K_ALL) error("two constants cannot be compared", 0);
            comparetext(a, b);
            return rel;
        }
        if (NUMBER(a) && NUMBER(b)) { both(b); both(a); number1(17, 4, 1); return rel; }
        a = astext(a); b = astext(b);
        if (NUMBER(b)) { struct opnd *c = a; a = b; b = c; rel = swapped[rel]; }
        if (NUMBER(a) && b->type != F_GROUP) {
            if (a->scale > 0) error("a number with decimals cannot be compared with text", 0);
            if (order()) opg(O_lag, order(), 0);
            sized(b); both(a);
            if (order()) call("cb_ocmpt", 5, 1); else call("cb_cmpt", 4, 1);
            return rel;
        }
        comparetext(a, b);
        return rel;
    }
    if (!isnumeric(l) || !isnumeric(r)) error("arithmetic needs numbers", 0);
    load(l); load(r);
    number1(16, 0, 1);
    return rel;
}

void branch(struct node *n, int l, int sense)
{
    int k, r;

    switch (n->op) {
    case N_TRUE: if (sense) jump(O_jmp, l); return;
    case N_FALSE: if (!sense) jump(O_jmp, l); return;
    case N_NOT: branch(n->l, l, !sense); return;
    case N_AND: case N_OR:
        if ((n->op == N_OR) == sense) { branch(n->l, l, sense); branch(n->r, l, sense); return; }
        k = newlabel();
        branch(n->l, k, !sense);
        branch(n->r, l, sense);
        label(k);
        return;
    case N_REL:
        r = compare(n->l, n->rel, n->r);
        if (r & 16) r &= 15; else op1(O_con, 0);
        op0(compares[r]);
        break;
    case N_SIGN: {
        int neg = 0;

        if (intable(n->l, &neg)) loadnode(n->l);
        else if (n->l->op == N_OPND && n->l->o->kind != K_FUNC) { both(n->l->o); number1(19, 2, 1); }
        else { load(n->l); load(leaf(number(0L))); number1(16, 0, 1); }
        op1(O_con, 0); op0(compares[n->rel]);
        break;
    }
    case N_CLASS:
        if (n->rel == 4) { sized(n->l->o); opg(O_lag, n->data, 0); call("cb_inclass", 3, 1); break; }
        op1(O_con, n->rel); both(n->l->o);
        call("cb_class", 3, 1);
        break;
    default: error("this is no condition", 0);
    }
    jump(sense ? O_jt : O_jf, l);
}
