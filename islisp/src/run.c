/* Running: what the machine leaves to C, and the functions that are written in C */
#include "lisp.h"
#include <setjmp.h>

val *stack;
extern jmp_buf top;

/* ------------------------------------------------------------------ leaving */
struct level *level = 0;
byte idle = 0, quiet = 0;
struct scope now;
#define TOP ((val)1)                    /* where an exit goes that ends everything */

/* The exit to mark `to` with value v; or it goes on. On the way variables get back their values, and what unwind-protect has is done: that
 * ends with a GOON, which calls this again */
static void leave(val to, val v)
{
    val *m;

    g.mode = M_GO; quiet = idle = 0;
    for (;;) {
        m = g.marks;
        if (!m) { level = 0; longjmp(top, 1); }
        if (FROMU(m) == to) break;
        g.marks = TOU(m[0]);
        if (m[1] == M_BIND) store(m[4], S_VALUE, m[2]);
        if (m[1] == M_PROTECT) break;
    }
    while (level->u < m) level = level->old;    /* these calls of Lisp are left, too */
    while (g.u != TOU(m[3])) { g.blk = g.u[0] >> 8; g.base = g.u[1]; g.u = TOU(g.u[3]); }
    g.pc = g.base + m[4];
    g.sp = m;
    if (FROMU(m) != to) { g.sp += MARK; *--g.sp = v; *--g.sp = to; }
    g.acc = v;
    longjmp(level->b, 1);
}

/* the exit begins: marks on the way are no places to go to any more */
static void quit(val *to, val v)
{
    val *m;

    for (m = g.marks; m && m != to; m = TOU(m[0])) if (m[1] == M_EXIT) m[1] = M_DEAD;
    leave(to ? FROMU(to) : TOP, v);
}

static void leaving(int catch, val tag, val v)
{
    val *m;

    for (m = g.marks; m; m = TOU(m[0])) if (m[1] == M_EXIT && m[2] == tag) quit(m, v);
    if (catch) error("nothing catches", tag);
    error("the block or tagbody was left before", UNBOUND);
}

void error(char *what, val v)
{
    fflush(stdout);
    printf("error: %s", what);
    if (v != UNBOUND) { printf(": "); print(v, stdout, 1); }
    printf("\n");
    quit(0, NIL);
}

void push(val v)
{
    if (g.sp < g.limit - 80) error("the stack is full", UNBOUND);
    *--g.sp = v;
}

/* a op b, when they are not two small integers with a small result */
static val arith(int op, val a, val b)
{
    long x, y, r = 0;

    if (!ISNUM(a)) error("not a number", a);
    if (!ISNUM(b)) error("not a number", b);
    x = INT(a); y = INT(b);
    switch (op) {
    case O_ADD: r = x + y; break;
    case O_SUB: r = x - y; break;
    case O_MUL: r = x * y; break;
    case O_DIV: case O_MOD:
        if (!y) error("division by zero", UNBOUND);
        r = x / y; x = x % y;
        if (x && (x < 0) != (y < 0)) { r--; x += y; }   /* down, not to 0 */
        if (op == O_MOD) r = x;
        break;
    case O_JNLT: return x < y ? T : NIL;
    case O_JNGT: return x > y ? T : NIL;
    case O_JNLE: return x <= y ? T : NIL;
    case O_JNGE: return x >= y ? T : NIL;
    case O_JNNE: return x == y ? T : NIL;
    }
    if (!FITS(r)) error("integers beyond 16383 are not there yet", UNBOUND);
    return NUM((int)r);
}

static byte again;                      /* a primitive wants g.acc called, with g.n arguments */

/* the one that g.place says, with g.n arguments. 1: now g.acc is to be called */
static int primitive(void)
{
    int n = g.n;
    struct prim *p = &prims[g.place];
    val v;

    if (n < p->min || (n > p->max && p->max != 255)) error("a wrong number of arguments for", intern(p->name, strlen(p->name)));
    again = 0;
    g.mode = M_GO;
    v = p->f(n);
    if (again) return 1;
    g.sp += n;
    g.acc = v;
    return 0;
}

/* call g.acc with the g.n arguments on the stack: here, or make the machine ready for it */
static void call(void)
{
    val f = g.acc, w;
    int n = g.n, want;

    for (;;) {
        if (ISSYM(f)) {
            w = fetch(f, S_FUN);
            if (w == UNBOUND) error("there is no function", f);
            f = w;
        }
        if (!ISOBJ(f)) error("not a function", f);
        w = fetch(f, O_WHAT);
        want = w & 127;
        switch (w >> 8) {
        case T_PRIM:
            g.place = fetch(f, O_PLACE); g.n = n;
            if (!primitive()) return;
            f = g.acc; n = g.n;
            continue;
        case T_CODE: case T_CLO:
            if (w & REST) {
                if (n < want - 1) error("too few arguments for", f);
                g.acc = f;
                quiet = 1; g.more = NIL;
                for (; n >= want; n--) { g.more = cons(*g.sp, g.more); g.sp++; }
                quiet = 0;
                *--g.sp = g.more;
            }
            else if (n != want) error("a wrong number of arguments for", f);
            g.more = w >> 8 == T_CLO ? CDR(fetch(f, O_MORE)) : NIL;
            g.nblk = fetch(f, O_BLOCK) >> 8;
            g.place = fetch(f, O_PLACE);
            g.mode = M_ENTER;
            return;
        default: error("not a function", f);
        }
    }
}

/* the machine runs until the function returns that C called */
static val run(void)
{
    val v;
    int op;

    for (;;) switch (machine()) {
    case R_STOP: g.mode = M_GO; return g.acc;
    case R_CALL: call(); break;
    case R_PRIM: if (primitive()) call(); break;
    case R_ARITH:
        op = g.mode; g.mode = op < O_ADDK ? M_TEST : M_GO;
        g.acc = arith(op, *g.sp, g.acc); g.sp++;
        break;
    case R_PAIR: error("not a pair", g.acc);
    case R_CONS: quiet = 1; g.acc = cons(*g.sp, g.acc); quiet = 0; g.sp++; g.mode = M_GO; break;
    case R_BOX: quiet = 1; g.acc = cons(g.acc, NIL); quiet = 0; g.mode = M_GO; break;
    case R_UNBOUND: error("there is no variable", g.acc);
    case R_STACK: error("the stack is full", UNBOUND);
    case R_BREAK: g.stop = 0; error("Break", UNBOUND);
    case R_EXIT: v = *g.sp++; leaving(g.n, v, g.acc); break;
    case R_GOON: leave(g.place, g.acc); break;
    case R_CLO:
        quiet = 1; g.more = NIL;        /* (the list is there, for the collector) */
        for (op = g.n; op; op--) { g.more = cons(*g.sp, g.more); g.sp++; }
        g.more = cons(g.acc, g.more);
        op = fetch(g.acc, O_WHAT) & 255;
        v = object(T_CLO, op, g.more);
        quiet = 0;
        store(v, O_BLOCK, fetch(g.acc, O_BLOCK)); store(v, O_PLACE, fetch(g.acc, O_PLACE));
        g.acc = v; g.mode = M_GO;
        break;
    }
}

/* C calls Lisp, with n arguments on the stack. What ran is there, too, as a frame, and the new frame has block 0: the way back is to here */
val apply(val f, int n)
{
    struct level l;
    val v, *u;
    int k;

    for (k = 0; k < FRAME; k++) push(NIL);
    for (k = 0; k < n; k++) g.sp[k] = g.sp[k + FRAME];
    u = g.sp + n;
    u[3] = FROMU(g.u); u[2] = g.pc; u[1] = g.base; u[0] = (val)g.blk << 8;
    g.u = u; g.blk = 0;
    l.old = level; l.u = u; l.then = now; l.in = in;
#ifdef OS9
    l.from = idle ? 0 : (char *)&f;
#else
    l.from = idle ? 0 : (char *)&l;     /* (registers that those who call need are in here) */
#endif
    idle = 0;
    level = &l;
    if (setjmp(l.b)) {                  /* an exit came to here */
        now = l.then;
        while (in != l.in) { fclose(in->f); in = in->old; }
        v = run();
    } else {
        g.acc = f; g.n = n;
        call();
        v = g.mode == M_ENTER ? run() : g.acc;
    }
    level = l.old;
    g.mode = M_GO;
    u = l.u;
    g.blk = u[0] >> 8; g.base = u[1]; g.pc = u[2]; g.u = TOU(u[3]);
    g.sp = u + FRAME;
    return v;
}

/* ------------------------------------------------------------------ primitives */
#define TRUTH(x) ((x) ? T : NIL)
static val pair(val v) { if (!ISPAIR(v)) error("not a pair", v); return v; }
static val p_car(int n) { return CAR(pair(ARG(0))); }
static val p_cdr(int n) { return CDR(pair(ARG(0))); }
static val p_cons(int n) { return cons(ARG(0), ARG(1)); }
static val p_eq(int n) { return TRUTH(ARG(0) == ARG(1)); }
static val p_null(int n) { return TRUTH(ARG(0) == NIL); }
static val p_consp(int n) { return TRUTH(ISPAIR(ARG(0))); }
static val fold(int n, int op, val v)
{
    int k;

    if (n) v = ARG(0);
    if (n == 1 && !ISNUM(v)) error("not a number", v);
    for (k = 1; k < n; k++) v = arith(op, v, ARG(k));
    return v;
}
static val p_add(int n) { return fold(n, O_ADD, NUM(0)); }
static val p_sub(int n) { return n == 1 ? arith(O_SUB, NUM(0), ARG(0)) : fold(n, O_SUB, NIL); }
static val p_mul(int n) { return fold(n, O_MUL, NUM(1)); }
static val p_lt(int n) { return arith(O_JNLT, ARG(0), ARG(1)); }
static val p_gt(int n) { return arith(O_JNGT, ARG(0), ARG(1)); }
static val p_le(int n) { return arith(O_JNLE, ARG(0), ARG(1)); }
static val p_ge(int n) { return arith(O_JNGE, ARG(0), ARG(1)); }
static val p_ne(int n) { return arith(O_JNNE, ARG(0), ARG(1)); }
static val p_div(int n) { return arith(O_DIV, ARG(0), ARG(1)); }
static val p_mod(int n) { return arith(O_MOD, ARG(0), ARG(1)); }
static val p_list(int n) { val v = NIL; int k; for (k = n; k; k--) v = cons(ARG(k - 1), v); return v; }
static val p_setcar(int n) { store(pair(ARG(1)), 0, ARG(0)); return ARG(0); }
static val p_setcdr(int n) { store(pair(ARG(1)), 1, ARG(0)); return ARG(0); }
static val p_symbolp(int n) { return TRUTH(ISSYM(ARG(0))); }
static val p_integerp(int n) { return TRUTH(ISNUM(ARG(0))); }
static val p_stringp(int n) { return TRUTH(ISTYPE(ARG(0), T_STR)); }
static val p_functionp(int n) { int t = ISOBJ(ARG(0)) ? TYPE(ARG(0)) : 0; return TRUTH(t == T_CODE || t == T_CLO || t == T_PRIM); }
static val p_length(int n)
{
    val v = ARG(0);
    int k = 0;

    if (ISTYPE(v, T_STR)) return fetch(v, O_MORE);
    k = count(v);
    while (ISPAIR(v)) v = CDR(v);
    if (v != NIL) error("not a sequence", ARG(0));
    if (!FITS(k)) error("integers beyond 16383 are not there yet", UNBOUND);
    return NUM(k);
}
static val p_reverse(int n) { val v, r = NIL; for (v = ARG(0); v != NIL; v = CDR(v)) r = cons(CAR(pair(v)), r); return r; }
static val p_nreverse(int n) { val v = ARG(0), r = NIL, x; while (v != NIL) { x = CDR(pair(v)); store(v, 1, r); r = v; v = x; } return r; }
static val p_append(int n)
{
    val r, v, first = NIL, last = NIL, x;
    int k;

    if (!n) return NIL;
    for (k = 0; k < n - 1; k++) for (v = ARG(k); v != NIL; v = CDR(v)) {
        x = cons(CAR(pair(v)), NIL);
        if (last == NIL) first = x; else store(last, 1, x);
        last = x;
    }
    r = ARG(n - 1);
    if (last == NIL) return r;
    store(last, 1, r);
    return first;
}
static val p_funcall(int n)             /* its arguments come where they are to be */
{
    g.acc = ARG(0); g.n = n - 1;
    for (n--; n > 0; n--) g.sp[n] = g.sp[n - 1];
    g.sp++;
    again = 1;
    return NIL;
}
static val p_apply(int n)
{
    val f = ARG(0), l = g.sp[0];
    int k;

    for (k = n - 1; k > 1; k--) g.sp[k] = g.sp[k - 1];
    g.sp += 2;
    n -= 2;
    g.acc = f; g.more = l;              /* (they are not on the stack now) */
    for (; l != NIL; l = CDR(l), n++) { if (n > 120) error("too many arguments", UNBOUND); push(CAR(pair(l))); }
    g.n = n;
    again = 1;
    return NIL;
}
static val p_print(int n) { print(ARG(0), stdout, 1); putchar('\n'); return ARG(0); }
static val p_princ(int n) { print(ARG(0), stdout, 0); return ARG(0); }
static val p_eval(int n) { return eval(ARG(0)); }
static val p_gc(int n) { quiet = 1; gc(1); quiet = 0; return NUM(gcs); }
static val p_always(int n) { always = INT(ARG(0)); return NIL; }
static void builtin(val s) { if (fetch(s, S_FUN) != UNBOUND && ISTYPE(fetch(s, S_FUN), T_PRIM)) error("this function is built in", s); }
static val p_setfun(int n)
{
    builtin(ARG(0));
    if (TYPE(ARG(1)) == T_CODE && fetch(ARG(1), O_MORE) == NIL) store(ARG(1), O_MORE, ARG(0));   /* its name */
    setfun(ARG(0), ARG(1));
    return ARG(0);
}
static val p_function(int n)
{
    val f = fetch(ARG(0), S_FUN);

    if (!ISOBJ(f) || TYPE(f) == T_MACRO) error("there is no function", ARG(0));
    return f;
}
static val p_setmacro(int n) { builtin(ARG(0)); setfun(ARG(0), object(T_MACRO, 0, ARG(1))); return ARG(0); }
/* properties: a list of (name . value) */
static val theproperty(val s, val name)
{
    if (!ISSYM(s)) error("not a symbol", s);
    if (!ISSYM(name)) error("not a symbol", name);
    return assq(name, fetch(s, S_PLIST));
}
static val p_property(int n)
{
    val v = theproperty(ARG(0), ARG(1));

    return v != NIL ? CDR(v) : n > 2 ? ARG(2) : NIL;
}
static val p_setproperty(int n)
{
    val v = theproperty(ARG(1), ARG(2));

    if (v != NIL) store(v, 1, ARG(0));
    else store(ARG(1), S_PLIST, cons(cons(ARG(2), ARG(0)), fetch(ARG(1), S_PLIST)));
    return ARG(0);
}
static val p_remproperty(int n)
{
    val v = theproperty(ARG(0), ARG(1)), l, last = NIL;

    if (v == NIL) return NIL;
    for (l = fetch(ARG(0), S_PLIST); CAR(l) != v; l = CDR(l)) last = l;
    if (last == NIL) store(ARG(0), S_PLIST, CDR(l)); else store(last, 1, CDR(l));
    return CDR(v);
}
static val p_member(int n)
{
    val l;

    for (l = ARG(1); l != NIL && CAR(pair(l)) != ARG(0); l = CDR(l)) ;
    return l;
}
static val p_setglobal(int n) { store(ARG(0), S_VALUE, ARG(1)); return ARG(0); }
void constantly(val s);
static val p_setconst(int n) { store(ARG(0), S_VALUE, ARG(1)); constantly(ARG(0)); return ARG(0); }
static val p_load(int n)
{
    char name[64];
    val v = ARG(0);
    FILE *f;

    if (!ISTYPE(v, T_STR) || INT(fetch(v, O_MORE)) > 63) error("not a file's name", v);
    getbig(fetch(v, O_BLOCK) >> 8, fetch(v, O_PLACE), name, INT(fetch(v, O_MORE)));
    name[INT(fetch(v, O_MORE))] = 0;
    f = fopen(name, "r");
    if (!f) error("cannot open", v);
    load(f, 0);
    fclose(f);
    return T;
}
static val p_exit(int n) { exit(n ? INT(ARG(0)) : 0); return NIL; }
static val p_gensym(int n) { return symbol(); }

/* (compile.c knows the first ones by their numbers) */
struct prim prims[] = {
    { "car", 1, 1, p_car }, { "cdr", 1, 1, p_cdr }, { "cons", 2, 2, p_cons }, { "eq", 2, 2, p_eq }, { "null", 1, 1, p_null },
    { "not", 1, 1, p_null }, { "consp", 1, 1, p_consp }, { "+", 0, 255, p_add }, { "-", 1, 255, p_sub }, { "*", 0, 255, p_mul },
    { "<", 2, 2, p_lt }, { ">", 2, 2, p_gt }, { "<=", 2, 2, p_le }, { ">=", 2, 2, p_ge }, { "=", 2, 2, p_ne }, { "div", 2, 2, p_div }, { "mod", 2, 2, p_mod }, { "set-car", 2, 2, p_setcar }, { "set-cdr", 2, 2, p_setcdr }, { "funcall", 1, 255, p_funcall },
    { "%setfun", 2, 2, p_setfun }, { "%setmacro", 2, 2, p_setmacro }, { "%setglobal", 2, 2, p_setglobal }, { "%setconst", 2, 2, p_setconst },
    { "apply", 2, 255, p_apply }, { "list", 0, 255, p_list },
    { "symbolp", 1, 1, p_symbolp }, { "integerp", 1, 1, p_integerp },
    { "stringp", 1, 1, p_stringp }, { "functionp", 1, 1, p_functionp }, { "eql", 2, 2, p_eq }, { "length", 1, 1, p_length },
    { "reverse", 1, 1, p_reverse }, { "nreverse", 1, 1, p_nreverse }, { "append", 0, 255, p_append }, { "print", 1, 1, p_print },
    { "princ", 1, 1, p_princ }, { "eval", 1, 1, p_eval }, { "gc", 0, 0, p_gc }, { "%always", 1, 1, p_always }, { "load", 1, 1, p_load },
    { "exit", 0, 1, p_exit }, { "%function", 1, 1, p_function }, { "property", 2, 3, p_property }, { "set-property", 3, 3, p_setproperty },
    { "remove-property", 2, 2, p_remproperty }, { "member", 2, 2, p_member }, { "gensym", 0, 0, p_gensym }, { 0, 0, 0, 0 } };

void initprims(void)
{
    int k;
    val f;

    for (k = 0; prims[k].name; k++) {
        f = object(T_PRIM, 0, NIL);
        store(f, O_PLACE, k);
        setfun(intern(prims[k].name, strlen(prims[k].name)), f);
    }
}
