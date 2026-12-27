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
    int n;

    g.mode = M_GO; quiet = idle = 0;
    for (;;) {
        m = g.marks;
        if (!m) { level = 0; g.limit = stack + LIMIT; longjmp(top, 1); }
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
    else if (m[1] == M_SIGNAL) { g.marks = TOU(m[0]); n = INT(m[MARK]); g.sp += MARK + 1 + n; }     /* as if the function returned */
    if (g.sp > stack + LIMIT + 200) g.limit = stack + LIMIT;
    g.acc = v;
    longjmp(level->b, 1);
}

/* the exit begins: marks on the way are no places to go to any more */
static void quit(val *to, val v)
{
    val *m;

    for (m = g.marks; m && m != to; m = TOU(m[0])) if (m[1] == M_EXIT || m[1] == M_SIGNAL) m[1] = M_DEAD;
    leave(to ? FROMU(to) : TOP, v);
}

static void leaving(int catch, val tag, val v)
{
    val *m;

    for (m = g.marks; m; m = TOU(m[0])) if (m[1] == M_EXIT && m[2] == tag) quit(m, v);
    if (catch) error(E_NOCATCH, tag);
    error(E_LEFT, UNBOUND);
}

/* ------------------------------------------------------------------ conditions */
val handlers;
static val spare;                       /* for when there is no room for a condition: it is there from the beginning */
static val classes = NIL, objects = NIL;        /* (name . class) and (class . its object) of those that were asked for; the class is NUM(its number) */

/* is class a class b, or below it? */
static int below(int a, int b)
{
    char buf[TEXT];

    for (;;) {
        if (a == b) return 1;
        if (a == C_OBJECT) return 0;
        if (a == C_NULL && below(C_LIST, b)) return 1;  /* (the only one with two above it) */
        a = text(TX_CLASS + a, buf) >> 8;
    }
}

static val condition(int k, int e, val a, val b)
{
    return object(T_INST, e, cons(NUM(k), cons(a, cons(b, cons(NIL, NIL)))));
}

/* is it one? Then its list */
static val parts(val c)
{
    val l;

    if (ISTYPE(c, T_INST)) { l = fetch(c, O_MORE); if (below(INT(CAR(l)), C_SERIOUS)) return CDR(l); }
    error(E_CONDITION, c);
    return NIL;
}

/* The active handler is called with c, while the one before it is active. 0: there is none; else it has returned, and g.acc is what it gave. What
 * ignore-errors is known by is (nil . the handlers around it) */
static int signaled(val c)
{
    val h = fetch(handlers, S_VALUE), v, *m;

    for (; h != NIL && CAR(h) == NIL; h = CDR(h))
        if (below(INT(CAR(fetch(c, O_MORE))), C_ERROR))         /* (its mark can be dead: this is a cleanup, on the way out of there) */
            for (m = g.marks; m; m = TOU(m[0])) if (m[1] == M_EXIT && m[2] == h) quit(m, NIL);
    if (h == NIL) return 0;
    push(handlers); push(NIL); push(fetch(handlers, S_VALUE)); push(M_BIND); push(FROMU(g.marks));
    g.marks = g.sp;
    store(handlers, S_VALUE, CDR(h));
    push(c);
    v = apply(CAR(h), 1);
    store(handlers, S_VALUE, g.sp[2]);
    g.marks = TOU(*g.sp);
    g.sp += MARK;
    g.acc = v;
    return 1;
}

/* the end of an error that no handler took */
static void unhandled(val c, int returned)
{
    fflush(stdout);
    printf("error: "); report(c, stdout);
    if (returned) printf("; and its handler returned");
    printf("\n");
    quit(0, NIL);
}

/* error e of texts.h. a: what is wrong; b: UNBOUND, or what else its class has */
void raise(int e, val a, val b)
{
    char buf[TEXT];
    int t = text(e, buf), k = t >> 8, was = now.urgent, hopeless = 0;
    val c, l;

    quiet = idle = 0;
    if (k == C_OBJECT) { fflush(stdout); printf("error: %s\n", buf); quit(0, NIL); }     /* Break: no handler can stop it */
    if (b == UNBOUND) b = NUM(t & 255);
    if (k == C_STORAGE) {
        c = spare;
        store(c, O_WHAT, T_INST << 8 | e);
        l = CDR(fetch(c, O_MORE));
        store(l, 0, a); l = CDR(l); store(l, 0, b); store(CDR(l), 0, NIL);
        /* a handler needs some of what there is no more */
        if (e == E_STACK) { hopeless = g.limit == stack + LOWEST; g.limit = stack + LOWEST; }
#ifdef OS9
        if (e == E_DEEP) hopeless = (unsigned)&hopeless < *(unsigned *)5 + 550;
#endif
    } else {
        now.urgent = 1;
        c = condition(k, e, a, b);
        now.urgent = was;
    }
    unhandled(c, hopeless ? 0 : signaled(c));
}

void push(val v)
{
    if (g.sp < g.limit - 80) error(E_STACK, UNBOUND);
    *--g.sp = v;
}

/* the function that is primitive k */
static val function(int k)
{
    char buf[TEXT];

    text(TX_PRIM + k, buf);
    return fetch(intern(buf, strlen(buf)), S_FUN);
}

/* an error in a op b: its condition has the function, and the two */
static void wrong(int e, int op, val a, val b)
{
    int k;

    for (k = 0; codes[k] != op; k++) ;
    a = cons(a, cons(b, NIL));
    raise(e, function(k), a);
}

/* a op b, when they are not two small integers with a small result */
static val arith(int op, val a, val b)
{
    long x, y, r = 0;

    if (!ISNUM(a)) error(E_NUMBER, a);
    if (!ISNUM(b)) error(E_NUMBER, b);
    x = INT(a); y = INT(b);
    switch (op) {
    case O_ADD: r = x + y; break;
    case O_SUB: r = x - y; break;
    case O_MUL: r = x * y; break;
    case O_DIV: case O_MOD:
        if (!y) wrong(E_DIVISION, op, a, b);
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
    if (!FITS(r)) wrong(E_LARGE, op, a, b);
    return NUM((int)r);
}

static byte again;                      /* a primitive wants g.acc called, with g.n arguments */

/* the one that g.place says, with g.n arguments. 1: now g.acc is to be called */
static int primitive(void)
{
    int n = g.n;
    struct prim *p = &prims[g.place];
    val v;

    if (n < p->min || (n > p->max && p->max != 255)) error(E_WRONGN, function(g.place));
    again = 0;
    g.mode = M_GO;
    v = p->f(n);
    if (again) { again = 0; return 1; }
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
            if (w == UNBOUND) error(E_NOFUN, f);
            f = w;
        }
        if (!ISOBJ(f)) error(E_FUNCTION, f);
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
                if (n < want - 1) error(E_TOOFEW, f);
                g.acc = f;
                quiet = 1; g.more = NIL;
                for (; n >= want; n--) { g.more = cons(*g.sp, g.more); g.sp++; }
                quiet = 0;
                *--g.sp = g.more;
            }
            else if (n != want) error(E_WRONGN, f);
            g.more = w >> 8 == T_CLO ? CDR(fetch(f, O_MORE)) : NIL;
            g.nblk = fetch(f, O_BLOCK) >> 8;
            g.place = fetch(f, O_PLACE);
            g.mode = M_ENTER;
            return;
        default: error(E_FUNCTION, f);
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
    case R_PAIR: error(E_PAIR, g.acc);
    case R_CONS: quiet = 1; g.acc = cons(*g.sp, g.acc); quiet = 0; g.sp++; g.mode = M_GO; break;
    case R_BOX: quiet = 1; g.acc = cons(g.acc, NIL); quiet = 0; g.mode = M_GO; break;
    case R_UNBOUND: v = original(g.acc); error(v == g.acc ? E_NOVAR : E_NODYN, v);
    case R_STACK: error(E_STACK, UNBOUND);
    case R_BREAK: g.stop = 0; error(E_BREAK, UNBOUND);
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
        v = g.u == l.u && !g.blk ? g.acc : run();       /* (the function that C called can be one of C) */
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
static val pair(val v) { if (!ISPAIR(v)) error(E_PAIR, v); return v; }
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
    if (n == 1 && !ISNUM(v)) error(E_NUMBER, v);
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
    if (v != NIL) error(E_SEQUENCE, ARG(0));
    if (!FITS(k)) error(E_LARGE, UNBOUND);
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
    for (; l != NIL; l = CDR(l), n++) { if (n > 120) error(E_TOOMANY, UNBOUND); if (!ISPAIR(l)) error(E_NOLIST, g.more); push(CAR(l)); }
    g.n = n;
    again = 1;
    return NIL;
}
static val p_print(int n) { print(ARG(0), stdout, 1); putchar('\n'); return ARG(0); }
static val p_princ(int n) { print(ARG(0), stdout, 0); return ARG(0); }
static val p_eval(int n) { return eval(ARG(0)); }
static val p_gc(int n) { quiet = 1; gc(1); quiet = 0; return NUM(gcs); }
static val p_always(int n) { always = INT(ARG(0)); return NIL; }
static void builtin(val s) { if (fetch(s, S_FUN) != UNBOUND && ISTYPE(fetch(s, S_FUN), T_PRIM)) error(E_BUILTIN, s); }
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

    if (!ISOBJ(f) || TYPE(f) == T_MACRO) error(E_NOFUN, ARG(0));
    return f;
}
static val p_setmacro(int n) { builtin(ARG(0)); setfun(ARG(0), object(T_MACRO, 0, ARG(1))); return ARG(0); }
/* properties: a list of (name . value) */
static val theproperty(val s, val name)
{
    if (!ISSYM(s)) error(E_SYMBOL, s);
    if (!ISSYM(name)) error(E_SYMBOL, name);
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

    if (!ISTYPE(v, T_STR) || INT(fetch(v, O_MORE)) > 63) error(E_FILENAME, v);
    getbig(fetch(v, O_BLOCK) >> 8, fetch(v, O_PLACE), name, INT(fetch(v, O_MORE)));
    name[INT(fetch(v, O_MORE))] = 0;
    f = fopen(name, "r");
    if (!f) error(E_OPEN, v);
    load(f, 0);
    fclose(f);
    return T;
}
static val p_exit(int n) { exit(n ? INT(ARG(0)) : 0); return NIL; }
static val p_gensym(int n) { return symbol(); }

/* conditions and classes */
static val p_error(int n)
{
    val v = NIL;

    if (!ISTYPE(ARG(0), T_STR)) error(E_STRING, ARG(0));
    for (; n > 1; n--) { v = cons(*g.sp, v); g.sp++; }
    v = condition(C_SIMPLE, 0, *g.sp, v);
    unhandled(v, signaled(v));
    return NIL;
}

/* c is signaled; if it can be continued with, there is a mark, for continue-condition. n arguments are on the stack */
static val signal1(val c, val cont, int n)
{
    val l = CDR(CDR(parts(c)));
    char buf[TEXT];
    int r;

    if (cont == T) { text(E_CONTINUE, buf); cont = string(buf, strlen(buf)); }
    store(l, 0, cont);
    if (cont == NIL) unhandled(c, signaled(c));
    push(NUM(n)); push(g.pc - g.base); push(FROMU(g.u)); push(c); push(M_SIGNAL); push(FROMU(g.marks));
    g.marks = g.sp;
    r = signaled(c);
    if (!r) unhandled(c, 0);
    g.marks = TOU(*g.sp);
    g.sp += MARK + 1;
    return g.acc;
}
static val p_signal(int n) { return signal1(ARG(0), ARG(1), n); }
static val p_cerror(int n)
{
    val v = NIL;
    int k;

    for (k = 0; k < 2; k++) if (!ISTYPE(ARG(k), T_STR)) error(E_STRING, ARG(k));
    for (k = n; k > 2; k--) v = cons(ARG(k - 1), v);
    return signal1(condition(C_SIMPLE, 0, ARG(1), v), ARG(0), n);
}
static val p_continue(int n)
{
    val c = ARG(0), *m;

    parts(c);
    for (m = g.marks; m; m = TOU(m[0])) if (m[1] == M_SIGNAL && m[2] == c) quit(m, n > 1 ? ARG(1) : NIL);
    error(E_NOCONT, c);
    return NIL;
}
static val p_continuable(int n) { return CAR(CDR(CDR(parts(ARG(0))))); }
static val p_report(int n) { parts(ARG(0)); report(ARG(0), stdout); return ARG(0); }
static val p_handler(int n)             /* the handlers with one more */
{
    if (!p_functionp(1) || n != 1) error(E_FUNCTION, ARG(0));
    return cons(ARG(0), fetch(handlers, S_VALUE));
}
static val p_ignore(int n) { return cons(NIL, fetch(handlers, S_VALUE)); }

static val classobject(val k)           /* NUM(k) */
{
    val v = assq(k, objects);

    if (v != NIL) return CDR(v);
    v = object(T_CLASS, 0, NIL);
    store(v, O_PLACE, INT(k));
    objects = cons(cons(k, v), objects);
    return v;
}
val classnamed(val s)                   /* its object; or nil */
{
    val v = assq(s, classes), w;
    int k, n;
    char buf[TEXT], name[TEXT];

    if (v == NIL) {
        if (!ISSYM(s) || (w = fetch(s, S_NAME)) == NIL || (n = INT(fetch(w, O_MORE))) >= TEXT) return NIL;
        getbig(fetch(w, O_BLOCK) >> 8, fetch(w, O_PLACE), name, n); name[n] = 0;
        if (*name != '<') return NIL;
        for (k = 0; k < CLASSES && (text(TX_CLASS + k, buf), strcmp(buf, name)); k++) ;
        if (k == CLASSES) return NIL;
        v = cons(s, NUM(k));
        classes = cons(v, classes);
    }
    return classobject(CDR(v));
}
static int classof(val v)
{
    if (ISNUM(v)) return C_INTEGER;
    switch (KIND(v)) {
    case K_PAIR: return C_CONS;
    case K_SYM: return v == NIL ? C_NULL : C_SYMBOL;
    }
    switch (TYPE(v)) {
    case T_STR: return C_STRING;
    case T_CLASS: return C_BUILTIN;
    case T_INST: return INT(CAR(fetch(v, O_MORE)));
    }
    return C_FUNCTION;
}
static int theclass(val v) { if (!ISTYPE(v, T_CLASS)) error(E_CLASS, v); return fetch(v, O_PLACE); }
static val p_classof(int n) { return classobject(NUM(classof(ARG(0)))); }
static val p_instancep(int n) { int k = theclass(ARG(1)); return TRUTH(below(classof(ARG(0)), k)); }
static val p_subclassp(int n) { int a = theclass(ARG(0)), b = theclass(ARG(1)); return TRUTH(a != b && below(a, b)); }
static val p_create(int n)
{
    int k = theclass(ARG(0)), j, i, w;
    char buf[TEXT];
    val v, s;

    if (!below(k, C_SERIOUS)) error(E_CREATE, ARG(0));
    if (!(n & 1)) error(E_NOVALUE, ARG(n - 1));
    v = condition(k, 0, UNBOUND, UNBOUND);
    for (i = 0; i < SLOTS; i++) {
        w = text(TX_SLOT + i, buf);
        if (!below(k, w >> 8)) continue;
        s = intern(buf, strlen(buf));
        for (j = 1; j < n && ARG(j) != s; j += 2) ;
        if (j < n) store(w & 1 ? CDR(CDR(fetch(v, O_MORE))) : CDR(fetch(v, O_MORE)), 0, ARG(j + 1));
    }
    return v;
}
/* the functions that give what a condition has. What an error of ours has second is a number, until somebody asks */
static val p_slot(int n)
{
    static char *kinds[] = { "variable", "dynamic-variable", "function", "class" };
    char buf[TEXT];
    val c = ARG(0), l = NIL, v;
    int w = text(TX_SLOT + g.place - (PRIMS - SLOTS), buf), k = w >> 8;

    if (!ISTYPE(c, T_INST) || !below(INT(CAR(l = fetch(c, O_MORE))), k)) error(E_OFCLASS, c);
    l = CDR(l);
    if (!(w & 1)) { v = CAR(l); return v == UNBOUND ? NIL : v; }
    v = CAR(CDR(l));
    if (v == UNBOUND) return NIL;
    if ((fetch(c, O_WHAT) & 255) == 0 || !ISNUM(v)) return v;
    if (k == C_UNDEFENT) return intern(kinds[INT(v)], strlen(kinds[INT(v)]));
    return k == C_DOMAIN || k == C_PARSE ? classobject(v) : NIL;
}

struct prim prims[] = {
#define P(text, min, max, f) { min, max, f },
#include "texts.h"
    { 0, 0, 0 } };

void initprims(void)
{
    int k;
    val f;
    char buf[TEXT];

    roots(&handlers, 1); roots(&spare, 1); roots(&classes, 1); roots(&objects, 1);
    handlers = symbol(); store(handlers, S_VALUE, NIL);
    spare = condition(C_STORAGE, 0, UNBOUND, UNBOUND);
    for (k = 0; k < PRIMS; k++) {
        f = object(T_PRIM, 0, NIL);
        store(f, O_PLACE, k);
        text(TX_PRIM + k, buf);
        setfun(intern(buf, strlen(buf)), f);
    }
}
