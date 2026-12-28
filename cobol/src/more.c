/* STRING, UNSTRING, INSPECT, INITIALIZE, CORRESPONDING, SEARCH. The first three talk to ../lib/string.c in several calls */
#include "cob.h"

/* on the stack is a flag. ON word (a reserved one, or that name) statements, NOT ON word statements */
void onphrase(int t, char *name)
{
    int no, done;

    if (tok != W_ON && tok != t && !(name && is(name)) && !notphrase(t, name, 0)) { op0(O_drop); return; }
    no = newlabel(); done = newlabel();
    jump(O_jf, no);
    if (tok != W_NOT) {
        have(W_ON);
        if (tok != t && !(name && is(name))) error("this phrase is not known", tbuf);
        next(); statements();
    }
    jump(O_jmp, done);
    label(no);
    if (notphrase(t, name, 0)) { next(); have(W_ON); next(); statements(); }
    label(done);
}

/* an int is on the stack: into that field, or added to it */
static void setint(struct opnd *o, char *f) { both(o); call(f, 3, 0); }

static struct opnd *counter(void)
{
    struct opnd *o = receiver();

    if (!NUMBER(o) || o->scale > 0) error("this must be a whole number", 0);
    return o;
}

static struct opnd *chars(struct opnd *o)
{
    if (o->type > F_DISP) error("this must be text, or USAGE DISPLAY", 0);
    return astext(o);
}

#define MANY 60
void strings(void)
{
    struct opnd *from[MANY], *by[MANY], *d, *into, *p = 0;
    int n = 0, first = 0, k;

    next();
    while (isoperand()) {
        if (n == MANY) error("there are too many fields", 0);
        from[n] = operand(); if (NUMBER(from[n]) && from[n]->scale > 0) error("a number with decimals has no place in STRING", 0);
        from[n] = chars(from[n]); n++;
        if (tok == W_DELIMITED) {
            next(); have(W_BY);
            if (have(W_SIZE)) d = 0; else d = chars(operand());
            while (first < n) by[first++] = d;
        }
    }
    if (!n || first < n) error("DELIMITED is missing", tbuf);
    want(W_INTO, "INTO is missing");
    into = receiver();
    if (have(W_WITH) || tok == W_POINTER) { want(W_POINTER, "POINTER is missing"); p = counter(); }
    if (p) { once(p); loadint(p); } else op1(O_con, 1);
    sized(into); call("cb_string", 3, 0);
    for (k = 0; k < n; k++) {
        if (by[k]) sized(by[k]); else { op1(O_con, 0); op1(O_con, 0); }
        sized(from[k]); call("cb_strfrom", 4, 0);
    }
    if (p) { opg(O_ldg, extvar("cb_at1"), 0); setint(p, "cb_setint"); }
    opg(O_ldg, extvar("cb_over"), 0);
    onphrase(W_OVERFLOW, 0);
    have(W_END_STRING);
}

void unstring(void)
{
    struct opnd *from, *by[MANY], *into[MANY], *delim[MANY], *count[MANY], *p = 0, *t = 0;
    uchar all[MANY];
    int nby = 0, n = 0, k, end = newlabel();

    next();
    from = chars(operand());
    if (tok == W_DELIMITED) {
        next(); have(W_BY);
        do {
            if (nby == MANY) error("there are too many fields", 0);
            all[nby] = have(W_ALL);
            by[nby++] = chars(operand());
        } while (have(W_OR));
    }
    want(W_INTO, "INTO is missing");
    while (tok == T_NAME) {
        if (n == MANY) error("there are too many fields", 0);
        into[n] = receiver(); delim[n] = count[n] = 0;
        if (tok == W_DELIMITER) { next(); have(W_IN); delim[n] = receiver(); }
        if (tok == W_COUNT) { next(); have(W_IN); count[n] = counter(); }
        if ((delim[n] || count[n]) && !nby) error("this needs DELIMITED", 0);
        n++;
    }
    if (!n) error("the name of a field is missing", tbuf);
    if (have(W_WITH) || tok == W_POINTER) { want(W_POINTER, "POINTER is missing"); p = counter(); }
    if (have(W_TALLYING)) { have(W_IN); t = counter(); }
    if (t) once(t);                             /* these two are found once, before anything changes; */
    if (p) { once(p); loadint(p); } else op1(O_con, 1);
    sized(from); call("cb_unstring", 3, 0);
    for (k = 0; k < nby; k++) { sized(by[k]); op1(O_con, all[k]); call("cb_undelim", 3, 0); }
    for (k = 0; k < n; k++) {
        if (delim[k]) once(delim[k]);           /* and the others before their field is filled */
        if (count[k]) once(count[k]);
        both(into[k]); call("cb_uninto", 2, 1); jump(O_jf, end);
        if (delim[k]) { both(delim[k]); call("cb_undelin", 2, 0); }
        if (count[k]) { call("cb_uncount", 0, 1); setint(count[k], "cb_setint"); }
        if (t) { op1(O_con, 1); setint(t, "cb_addint"); }
    }
    label(end);
    if (p) { opg(O_ldg, extvar("cb_at1"), 0); setint(p, "cb_setint"); }
    call("cb_unend", 0, 1);
    onphrase(W_OVERFLOW, 0);
    have(W_END_UNSTRING);
}

/* ---- INSPECT. Kinds: 0 CHARACTERS, 1 ALL, 2 LEADING, 3 FIRST */
/* What is looked for, or put there: of a number with a sign only the digits count. Its length, and what sized() does */
#define HASSIGN(o) ((o)->type == F_DISP && (o)->flags & SIGNED && (o)->kind == K_ITEM)
static struct opnd *plainly(struct opnd *o)
{
    o = chars(o);
    if (o->kind == K_NUM) o->neg = 0;
    return o;
}
static unsigned length(struct opnd *o) { return HASSIGN(o) ? o->digits : o->size; }
static void digits(struct opnd *o)
{
    if (!HASSIGN(o)) { sized(o); return; }
    op1(O_con, o->digits);
    op1(O_lal, local(o->digits)); both(o); call("cb_unsigned", 3, 1);
}

static void regions(void)
{
    int after;

    while (tok == W_BEFORE || tok == W_AFTER) {
        after = tok == W_AFTER;
        next(); have(W_INITIAL);
        digits(plainly(operand())); op1(O_con, after); call("cb_inpart", 3, 0);
    }
}

static int kindword(void)
{
    if (have(W_ALL)) return 1;
    if (have(W_LEADING)) return 2;
    if (have(W_FIRST)) return 3;
    return -1;
}

void inspect(void)
{
    struct opnd *o, *q, *r, *count[MANY];
    int n = 0, k, kind;

    next();
    o = operand();
    if (o->kind != K_ITEM && o->kind != K_FUNC) error("the name of a field is missing", 0);
    chars(o);
    if (tok != W_TALLYING && tok != W_REPLACING && tok != W_CONVERTING) error("TALLYING, REPLACING or CONVERTING is missing", tbuf);
    if (have(W_TALLYING)) {
        both(o); call("cb_inspect", 2, 0);
        while (tok == T_NAME) {
            once(r = counter());                /* before anything is counted */
            want(W_FOR, "FOR is missing");
            kind = -1;
            while (tok != T_NAME || kind > 0) {
                if (n == MANY) error("this statement is too long", 0);
                if (have(W_CHARACTERS)) { kind = 0; op1(O_con, 0); op1(O_con, 0); }
                else {
                    if ((k = kindword()) > 0) kind = k;
                    if (kind < 1 || !isoperand()) break;
                    if (tok == T_NAME) {        /* another one of ALL, or the next counter? */
                        q = operand();
                        if (tok == W_FOR) { r = q; if (!NUMBER(r) || r->kind != K_ITEM) error("this must be a number", 0); once(r); next(); kind = -1; continue; }
                    } else q = operand();
                    digits(plainly(q));
                }
                op1(O_con, kind); call("cb_intally", 3, 0);
                regions();
                count[n++] = r;
            }
        }
        if (!n) error("FOR what?", tbuf);
        call("cb_indo", 0, 0);
        for (k = 0; k < n; k++) { op1(O_con, k); call("cb_incount", 1, 1); setint(count[k], "cb_addint"); }
    }
    if (tok == W_REPLACING || tok == W_CONVERTING) {
        if (o->kind != K_ITEM) error("a function cannot be changed", 0);
        both(o); call("cb_inspect", 2, 0);
    }
    if (have(W_CONVERTING)) {
        q = plainly(operand());
        want(W_TO, "TO is missing");
        r = plainly(operand());
        if (r->kind != K_FIG && !q->dyn && !r->dyn && length(q) != length(r)) error("both must have the same length", 0);
        digits(r); digits(q); call("cb_inconv", 4, 0);
        regions();
        call("cb_indo", 0, 0);
    } else if (have(W_REPLACING)) {
        kind = -1;
        for (n = 0; ; n++) {
            if (have(W_CHARACTERS)) { kind = 0; q = 0; }
            else {
                if ((k = kindword()) > 0) kind = k;
                if (kind < 1 || !isoperand()) break;
                q = plainly(operand());
            }
            want(W_BY, "BY is missing");
            r = plainly(operand());
            if (r->kind != K_FIG && !r->dyn && length(r) != (q ? length(q) : 1) && !(q && q->dyn)) error("both must have the same length", 0);
            digits(r);
            if (q) digits(q); else { op1(O_con, 0); op1(O_con, 0); }
            op1(O_con, kind); call("cb_inby", 5, 0);
            regions();
        }
        if (!n) error("REPLACING what?", tbuf);
        call("cb_indo", 0, 0);
    }
}

/* ---- items of a group: a place in it that has the group's subscripts */
static struct opnd *child(struct opnd *o, int k)
{
    struct opnd *c = itemopnd(k);

    c->nsub = o->nsub;
    memcpy((char *)c->sub, (char *)o->sub, sizeof o->sub);
    c->dyn = 0;
    return c;
}

/* the next item of group k behind item j (k: the first), that is none of those that only describe it again: their place is not behind it */
static int nextin(int k, int j)
{
    int before = j;

    for (j++; j <= nitems; j++) {
        struct item *i = item(j);

        if (i->flags & INDEX && i->parent == 0) continue;
        if (!i->parent) return 0;
        if (i->parent == k && i->type < F_COND && i->level != 66 && (before == k || i->at > item(before)->at)) return j;
    }
    return 0;
}

/* ---- INITIALIZE */
static struct opnd *values[5];          /* REPLACING: for text of letters, any text, edited text, edited numbers, numbers */
static int replacing;
static struct opnd *pending;            /* bytes that all get the character pendc */
static int pendc;

static void flushfill(void)
{
    if (!pending) return;
    op1(O_con, pendc); sized(pending); call("cb_fill", 3, 0);
    pending = 0;
}

static void fillwith(struct opnd *o, unsigned size, int c)
{
    if (pending && pendc == c && pending->at + pending->size == o->at && pending->nsub == o->nsub) { pending->size += size; return; }
    flushfill();
    pending = (struct opnd *)temp(sizeof(struct opnd));
    *pending = *o;
    pending->type = F_ALNUM; pending->size = size; pending->desc = 0; pendc = c;
}

/* the character that all bytes of item k get, -1: there is none */
static int uniform(int k)
{
    struct item *i = item(k);
    int j, c = -1, d;

    if (replacing) return -1;
    if (i->type != F_GROUP) {
        if (!i->name) return -1;
        if (i->type <= F_ANED) return i->type == F_ANED ? -1 : ' ';
        if (i->type == F_DISP) return i->flags & SEPARATE ? -1 : '0';
        return i->type == F_COMP || i->type == F_COMP5 ? 0 : -1;
    }
    for (j = nextin(k, k); j; j = nextin(k, j)) {
        d = uniform(j);
        if (d < 0 || (c >= 0 && c != d)) return -1;
        c = d;
    }
    return c;
}

static void init1(struct opnd *o, int k)
{
    struct item *i = item(k);
    struct opnd *c;
    int j, u, n, again;

    if (i->type != F_GROUP) {
        if (!i->name) return;
        n = i->type >= F_DISP ? 4 : i->type - F_ALPHA;
        if (replacing && !values[n]) return;
        if ((u = uniform(k)) >= 0) { fillwith(o, o->size, u); return; }
        flushfill();
        if (values[n]) c = values[n];
        else {
            c = (struct opnd *)temp(sizeof(struct opnd));
            c->kind = K_FIG; c->fig = n >= 3 ? '0' : ' '; c->type = n >= 3 ? F_DISP : F_ALNUM; c->digits = n >= 3; c->size = 1;
            c->text = (char *)temp(2); *c->text = c->fig;
        }
        move(o, c);
        return;
    }
    for (j = nextin(k, k); j; j = nextin(k, j)) {
        unsigned mark = used;

        c = child(o, j);
        n = item(j)->occurs;
        if (n) {
            struct sub *s = c->sub + c->nsub;

            if (c->nsub == DIMS) error("a table can have seven dimensions", 0);
            c->nsub++;
            s->stride = item(j)->size; s->max = n; s->n = 0; s->item = 0; s->loc = 0; s->add = 1;
            if ((u = uniform(j)) >= 0) { fillwith(c, item(j)->size * n, u); continue; }
            flushfill();
            s->loc = local(2); s->add = 0;
            op1(O_con, 1); op1(O_stl, s->loc);
            again = newlabel();
            label(again);
            init1(c, j);
            flushfill();
            op2(O_incl, s->loc, 1);
            op1(O_ldl, s->loc); op1(O_con, n); op0(O_le); jump(O_jt, again);
        } else {
            if ((u = uniform(j)) >= 0) { fillwith(c, c->size, u); continue; }
            init1(c, j);
        }
        if (!pending) used = mark;
    }
}

void initialize(void)
{
    struct opnd *o[MANY];
    int n = 0, k, c;

    next();
    while (tok == T_NAME) { if (n == MANY) error("there are too many fields", 0); o[n++] = receiver(); }
    if (!n) error("INITIALIZE what?", tbuf);
    memset((char *)values, 0, sizeof values);
    replacing = 0;
    if (have(W_REPLACING)) {
        replacing = 1;
        for (;;) {
            if (have(W_ALPHABETIC)) c = 0;
            else if (is("ALPHANUMERIC")) { next(); c = 1; }
            else if (is("ALPHANUMERIC-EDITED")) { next(); c = 2; }
            else if (is("NUMERIC-EDITED")) { next(); c = 3; }
            else if (have(W_NUMERIC)) c = 4;
            else break;
            have(W_DATA); want(W_BY, "BY is missing");
            values[c] = operand();
        }
    }
    pending = 0;
    for (k = 0; k < n; k++) {
        if (o[k]->type == F_ALNUM || o[k]->type == F_GROUP) if (o[k]->type != item(o[k]->item)->type) {        /* a part */
            if (!replacing) { op1(O_con, ' '); sized(o[k]); call("cb_fill", 3, 0); }
            continue;
        }
        if (!item(o[k]->item)->name) continue;
        init1(o[k], o[k]->item);
        flushfill();
    }
}

/* ---- MOVE, ADD, SUBTRACT CORRESPONDING. op: 0, or '+', '-' */
static int corr1(struct opnd *a, struct opnd *b, int op, int how)
{
    int j, m, n = 0;
    char s[256], t[256];

    for (j = nextin(a->item, a->item); j; j = nextin(a->item, j)) {
        if (!item(j)->name || item(j)->occurs || item(j)->flags & INDEX) continue;
        fetch(item(j)->name, s);
        for (m = nextin(b->item, b->item); m; m = nextin(b->item, m)) {
            struct opnd *x, *y;
            unsigned mark = used;

            if (!item(m)->name || item(m)->hash != item(j)->hash || item(m)->occurs || item(m)->flags & INDEX) continue;
            fetch(item(m)->name, t);
            if (strcmp(s, t)) continue;
            x = child(a, j); y = child(b, m);
            if (x->type == F_GROUP && y->type == F_GROUP) n += corr1(x, y, op, how);
            else if (op) { if (NUMBER(x) && NUMBER(y)) { addto(y, x, how, op == '-'); n++; } }
            else {
                if ((NUMBER(x) && (y->type == F_ALPHA || (x->scale > 0 && (y->type == F_ALNUM || y->type == F_ANED)))) || (NUMBER(y) && x->type == F_ALPHA)) error("these fields do not go together", s);
                move(y, x); n++;
            }
            used = mark;
            break;
        }
    }
    return n;
}

void corresponding(struct opnd *a, struct opnd *b, int op, int how)
{
    if (a->kind != K_ITEM || a->type != F_GROUP || b->type != F_GROUP) error("CORRESPONDING needs two groups", 0);
    corr1(a, b, op, how);
}

/* ---- SEARCH */
struct node *upto1(int t)        /* how many elements there are */
{
    return leaf(item(t)->odo ? itemopnd(item(t)->odo) : number((long)item(t)->occurs));
}

static struct { struct node *n; int key, l; } eqs[20];
static int neqs;

static void equals(struct node *n, int t)
{
    struct node *s;
    int j, side;

    if (n->op == N_AND) { equals(n->l, t); equals(n->r, t); return; }
    if (n->op != N_REL || n->rel != R_EQ) error("WHEN of SEARCH ALL needs = , and only AND", 0);
    if (neqs == 20) error("this statement is too long", 0);
    for (side = 0; side < 2; side++) {
        for (j = 0; j < ntkeys; j++) if (tkeys[j].table == t && n->l->op == N_OPND && n->l->o->kind == K_ITEM && laterfind(tkeys[j].name) == n->l->o->item) {
            eqs[neqs].n = n; eqs[neqs++].key = j;
            return;
        }
        s = n->l; n->l = n->r; n->r = s;
    }
    error("WHEN of SEARCH ALL needs a key of the table on one side", 0);
}

void search(void)
{
    int t, i, all, atend = newlabel(), test = newlabel(), done = newlabel(), no, lo = 0, hi = 0, k, j;
    struct opnd *x, *v = 0;
    struct node *c;

    next();
    all = have(W_ALL);
    if (tok != T_NAME) error("the name of a table is missing", tbuf);
    t = finditem();
    if (tok == '(') error("the table must be without a subscript here", 0);
    if (!item(t)->occurs || t == nitems || !(item(t + 1)->flags & INDEX)) error("SEARCH needs a table with INDEXED BY", 0);
    i = t + 1;
    if (!all && have(W_VARYING)) {
        v = counter();
        for (k = t + 1; k <= nitems && item(k)->flags & INDEX; k++) if (k == v->item) { i = k; v = 0; break; }
    }
    x = itemopnd(i);
    if (all) { lo = local(2); hi = local(2); op1(O_con, 1); op1(O_stl, lo); intof(upto1(t)); op1(O_stl, hi); }
    else branch(relation(leaf(x), R_LT, leaf(number(1L))), atend, 1);
    jump(O_jmp, test);
    label(atend);
    if (tok == W_AT || tok == W_END) { have(W_AT); want(W_END, "END is missing"); statements(); }
    jump(O_jmp, done);
    if (tok != W_WHEN) error("WHEN is missing", tbuf);
    label(test);
    if (!all) {
        branch(relation(leaf(x), R_GT, upto1(t)), atend, 1);
        while (have(W_WHEN)) {
            unsigned mark = used;

            no = newlabel();
            c = condition();
            branch(c, no, 0);
            statements();
            jump(O_jmp, done);
            label(no);
            used = mark;
        }
        addto(x, number(1L), 0, 0);
        if (v) addto(v, number(1L), 0, 0);
        jump(O_jmp, test);
    } else {
        next();
        op1(O_ldl, lo); op1(O_ldl, hi); op0(O_gt); jump(O_jt, atend);
        op1(O_ldl, lo); op1(O_ldl, hi); op0(O_addp); op1(O_con, 1); op0(O_shr); storeint(x);
        neqs = 0;
        equals(condition(), t);
        for (k = 1; k < neqs; k++) for (j = k; j && eqs[j].key < eqs[j - 1].key; j--) { struct node *s = eqs[j].n; int m = eqs[j].key; eqs[j] = eqs[j - 1]; eqs[j - 1].n = s; eqs[j - 1].key = m; }
        for (k = 0; k < neqs; k++) branch(eqs[k].n, eqs[k].l = newlabel(), 0);
        k = neqs;
        {
            struct { struct node *n; int key, l; } mine[20];
            int m = k;

            memcpy((char *)mine, (char *)eqs, sizeof mine);
            statements();
            jump(O_jmp, done);
            for (k = 0; k < m; k++) {
                label(mine[k].l);
                no = newlabel();
                branch(relation(mine[k].n->l, tkeys[mine[k].key].down ? R_GT : R_LT, mine[k].n->r), no, 1);
                loadint(x); op1(O_adi, -1); op1(O_stl, hi); jump(O_jmp, test);
                label(no);
                loadint(x); op1(O_adi, 1); op1(O_stl, lo); jump(O_jmp, test);
            }
        }
        if (tok == W_WHEN) error("SEARCH ALL has one WHEN", 0);
    }
    label(done);
    have(W_END_SEARCH);
}
