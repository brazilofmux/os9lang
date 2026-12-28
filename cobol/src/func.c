/* FUNCTION, and LENGTH OF. What each becomes is a function of ../lib/func.c: cbf_ and its name */
#include "cob.h"
#include <time.h>

/* n: numbers on the runtime's stack, and so is what comes of them. s: as many as there are, kept in a list. m: these can be texts, too, and
 * the result is one of them; o: its place. t: a text, the result is a number. a: a text from a text. c: a text from an int. d: a text from nothing */
static struct { char *name; char kind; uchar least, most; } functions[] = {
    { "ABS", 'n', 1, 1 }, { "ACOS", 'n', 1, 1 }, { "ANNUITY", 'n', 2, 2 }, { "ASIN", 'n', 1, 1 }, { "ATAN", 'n', 1, 1 }, { "CHAR", 'c', 1, 1 },
    { "COS", 'n', 1, 1 }, { "CURRENT-DATE", 'd', 0, 0 }, { "DATE-OF-INTEGER", 'n', 1, 1 }, { "DAY-OF-INTEGER", 'n', 1, 1 }, { "E", 'n', 0, 0 },
    { "EXP", 'n', 1, 1 }, { "EXP10", 'n', 1, 1 }, { "FACTORIAL", 'n', 1, 1 }, { "FRACTION-PART", 'n', 1, 1 }, { "INTEGER", 'n', 1, 1 },
    { "INTEGER-OF-DATE", 'n', 1, 1 }, { "INTEGER-OF-DAY", 'n', 1, 1 }, { "INTEGER-PART", 'n', 1, 1 }, { "LENGTH", 'l', 1, 1 }, { "LOG", 'n', 1, 1 },
    { "LOG10", 'n', 1, 1 }, { "LOWER-CASE", 'a', 1, 1 }, { "MAX", 'm', 1, 60 }, { "MEAN", 's', 1, 60 }, { "MEDIAN", 's', 1, 60 }, { "MIDRANGE", 's', 1, 60 },
    { "MIN", 'm', 1, 60 }, { "MOD", 'n', 2, 2 }, { "NUMVAL", 't', 1, 1 }, { "NUMVAL-C", 't', 1, 2 }, { "ORD", 't', 1, 1 }, { "ORD-MAX", 'o', 1, 60 },
    { "ORD-MIN", 'o', 1, 60 }, { "PI", 'n', 0, 0 }, { "PRESENT-VALUE", 's', 2, 60 }, { "RANDOM", 'r', 0, 1 }, { "RANGE", 's', 1, 60 }, { "REM", 'n', 2, 2 },
    { "REVERSE", 'a', 1, 1 }, { "SIGN", 'n', 1, 1 }, { "SIN", 'n', 1, 1 }, { "SQRT", 'n', 1, 1 }, { "STANDARD-DEVIATION", 's', 1, 60 }, { "SUM", 's', 1, 60 },
    { "TAN", 'n', 1, 1 }, { "TRIM", 'a', 1, 1 }, { "UPPER-CASE", 'a', 1, 1 }, { "VARIANCE", 's', 1, 60 }, { "WHEN-COMPILED", 'w', 0, 0 }, { 0, 0, 0, 0 } };

static struct opnd *text(char *s)
{
    struct opnd *o = (struct opnd *)temp(sizeof(struct opnd));

    o->kind = K_STR; o->type = F_ALNUM; o->size = strlen(s);
    o->text = strcpy((char *)temp(o->size + 1), s);
    return o;
}

struct opnd *function(void)
{
    struct opnd *o = (struct opnd *)temp(sizeof(struct opnd));
    struct node *arg[60];
    int k, kind, n = 0, old = allok, of = tok != W_FUNCTION;

    if (!of) next();
    for (k = 0; functions[k].name && strcmp(functions[k].name, tbuf); k++) ;
    if (!functions[k].name) error("this function is not known", tbuf);
    kind = functions[k].kind;
    next();
    allok = kind == 's' || kind == 'm' || kind == 'o';
    if (of) { have(W_OF); arg[n++] = leaf(operand()); }
    else if (tok == '(' && functions[k].most) {
        next();
        while (tok != ')') {
            if (n == 60) error("a function can have 60 arguments", 0);
            arg[n++] = arithmetic(3);
            if (kind == 'a' && n == 1 && strcmp(functions[k].name, "TRIM") == 0) {
                if (tok == W_LEADING) { next(); o->how = 1; } else if (tok == W_TRAILING) { next(); o->how = 2; }
            }
        }
        next();
    }
    allok = old;
    if (n < functions[k].least || n > functions[k].most) error("the number of this function's arguments is wrong", functions[k].name);
    if (kind == 'w') {
        char s[30];
        time_t now = time(0);

        strftime(s, 30, "%Y%m%d%H%M%S0000000", localtime(&now));
        o = text(s);
        if (tok == '(') {                       /* a part that is known now */
            partof(o);
            n = o->ofs->op == N_OPND && o->ofs->o->kind == K_NUM ? atoi(o->ofs->o->text) : 0;
            k = !o->len ? 22 - n : o->len->op == N_OPND && o->len->o->kind == K_NUM ? atoi(o->len->o->text) : 0;
            if (n < 1 || k < 1 || n + k > 22) error("this part is not in the field", 0);
            o->text += n - 1; o->size = k; o->ofs = o->len = 0;
        }
        return o;
    }
    if (kind == 'l' && arg[0]->op == N_OPND && !arg[0]->o->dyn) return number((long)arg[0]->o->size);
    o->kind = K_FUNC; o->fn = k; o->nargs = n; o->dyn = D_FUNC;
    if (n) o->args = (struct node **)temp(n * sizeof(struct node *));
    for (n = 0; n < o->nargs; n++) {
        o->args[n] = arg[n];
        if (kind == 't' || kind == 'a' || kind == 'l' || ((kind == 'm' || kind == 'o') && !isnumeric(arg[0]))) {
            if (arg[n]->op != N_OPND) error("this function needs a text", functions[k].name);
            if (n && kind != 't' && isnumeric(arg[n])) error("all arguments must be numbers, or none", 0);
        } else if (!isnumeric(arg[n])) error("this function needs a number", functions[k].name);
    }
    if (kind == 'a' || kind == 'c' || kind == 'd' || (kind == 'm' && !isnumeric(arg[0]))) o->type = F_ALNUM;
    else { o->type = F_DISP; o->flags = SIGNED; o->digits = 18; }
    o->size = 18;                       /* (nobody asks for it) */
    if (o->type == F_ALNUM && tok == '(' && !comma) partof(o);
    return o;
}

/* cbf_name */
static void callit(struct opnd *o, int words, int result)
{
    char s[40], *p;

    strcpy(s, "cbf_"); strcat(s, functions[o->fn].name);
    for (p = s + 4; *p; p++) *p = *p == '-' ? '_' : tolower(*p & 255);
    call(s, words, result);
}

/* one of a list; with ALL as a subscript, all of these */
static void element(struct node *n, int k, int istext)
{
    struct sub *s;
    int again;

    if (n->op == N_OPND && n->o->kind == K_ITEM) for (; k < n->o->nsub; k++) {
        s = n->o->sub + k;
        if (!s->loc) continue;
        s->loc = local(2);
        op1(O_con, 1); op1(O_stl, s->loc);
        again = newlabel();
        label(again);
        element(n, k + 1, istext);
        op2(O_incl, s->loc, 1);
        op1(O_ldl, s->loc); op1(O_con, s->max); op0(O_le); jump(O_jt, again);
        return;
    }
    if (istext) { sized(n->o); call(n->o->kind == K_FUNC ? "cb_textof" : "cb_texts", 2, 0); }
    else { load(n); call("cb_numbers", 0, 0); }
}

/* the arguments; and the function is called, but for the slot of one that gives text */
static void work(struct opnd *o)
{
    int k, kind = functions[o->fn].kind, istext = !isnumeric(leaf(o)), q = 0;

    if (kind == 'm' || kind == 'o' || kind == 't' || kind == 'c') q = order();
    switch (kind) {
    case 'n': for (k = 0; k < o->nargs; k++) { load(o->args[k]); waiting++; } waiting -= o->nargs; callit(o, 0, 0); return;
    case 'r': if (o->nargs) load(o->args[0]); op1(O_con, o->nargs); callit(o, 1, 0); return;
    case 'l': sized(o->args[0]->o); call("cb_length", 2, 0); return;
    case 't':
        if (q && strcmp(functions[o->fn].name, "ORD") == 0) { opg(O_lag, q, 0); sized(o->args[0]->o); call("cb_oord", 3, 0); return; }
        for (k = o->nargs - 1; k >= 0; k--) sized(o->args[k]->o);
        if (functions[o->fn].most == 2 && o->nargs == 1) { call("cbf_numval", 2, 0); return; }
        callit(o, o->nargs * 2, 0);
        return;
    case 'a': if (strcmp(functions[o->fn].name, "TRIM") == 0) { op1(O_con, o->how); sized(o->args[0]->o); callit(o, 4, 1); } else { sized(o->args[0]->o); callit(o, 3, 1); } return;
    case 'c': intof(o->args[0]); callit(o, 2, 1); if (q) { opg(O_lag, q, 0); call("cb_ochar", 2, 1); } return;
    case 'd': callit(o, 1, 1); return;
    }
    call("cb_list", 0, 0);
    if (kind != 's' && !isnumeric(o->args[0])) istext = 1;
    for (k = 0; k < o->nargs; k++) element(o->args[k], 0, istext);
    if (q && istext) { opg(O_lag, q, 0); call("cb_byorder", 1, 0); }
    if (kind == 'm' && istext) { op1(O_con, strcmp(functions[o->fn].name, "MAX") == 0); call("cb_mostof", 2, 1); return; }
    if (kind == 'o' && istext) { op1(O_con, strcmp(functions[o->fn].name, "ORD-MAX") == 0); call("cb_ordof", 1, 0); return; }
    callit(o, 0, 0);
}

void funcvalue(struct opnd *o) { work(o); }

void funcresult(struct opnd *o)
{
    int k;

    if (isnumeric(leaf(o))) { work(o); op1(O_lal, o->slot); call("cb_digits", 1, 1); return; }
    op1(O_lal, o->slot);
    work(o);
    if (!o->ofs) return;
    k = local(2);
    op1(O_stl, k);
    op1(O_lal, o->slot);
    if (o->len) intof(o->len); else op1(O_con, -1);
    intof(o->ofs); op1(O_ldl, o->slot + 2); op1(O_ldl, k);
    call("cb_part", 5, 1);
}
