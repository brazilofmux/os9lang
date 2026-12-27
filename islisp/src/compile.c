/* The compiler, in two steps. expand makes lists of a form in which macros are gone, variables are found and each node begins with
 * what it is; after that it is known which variables go into closures, and are set. gen makes the machine's codes */
#include "lisp.h"

/* a node: (what . the rest) */
enum { N_CONST, N_LOC, N_GLO, N_SETL, N_SETG, N_IF, N_OR, N_SEQ, N_LET, N_WHILE, N_LAMBDA, N_CALL, N_CALLF, N_OP };
/* the forms */
enum { F_QUOTE, F_IF, F_LET, F_LETS, F_SETQ, F_LAMBDA, F_FUNCTION, F_DEFUN, F_DEFGLOBAL, F_DEFMACRO, F_WHILE, F_PROGN, F_AND, F_OR, F_COND, F_QUASI };
static char *forms[] = { "quote", "if", "let", "let*", "setq", "lambda", "function", "defun", "defglobal", "defmacro", "while", "progn", "and", "or",
    "cond", "quasiquote", 0 };
/* the primitives (by number: run.c) that have codes; a jump first tests, and T or nil is made of it if it is wanted */
static byte codes[] = { O_CAR, O_CDR, O_CONS, O_JNEQ, O_JNIL, O_JNIL, O_JNPAIR, O_ADD, O_SUB, O_MUL, O_JNLT, O_JNGT, O_JNLE, O_JNGE, O_JNNE, O_DIV, O_MOD, O_SETCAR, O_SETCDR };
enum { P_CAR, P_CDR, P_CONS, P_EQ, P_NULL, P_NOT, P_CONSP, P_ADD, P_SUB, P_MUL, P_LT, P_GT, P_LE, P_GE, P_NE, P_DIV, P_MOD, P_SETCAR, P_SETCDR, P_FUNCALL };

#define NAMED 9
static val named[NAMED];                /* symbols that we need */
enum { Y_REST, Y_LAMBDA, Y_UNQUOTE, Y_SPLICE, Y_SETFUN, Y_SETMACRO, Y_SETGLOBAL, Y_LIST, Y_APPEND };
static char *names[] = { "&rest", "lambda", "unquote", "unquote-splicing", "%setfun", "%setmacro", "%setglobal", "cons", "append" };

static val list2(val a, val b) { return cons(a, cons(b, NIL)); }
static val list3(val a, val b, val c) { return cons(a, list2(b, c)); }
static val node(int what, val rest) { return cons(NUM(what), rest); }
#define CADR(v) CAR(CDR(v))
#define CDDR(v) CDR(CDR(v))

/* a variable: (flags slot root . function): root is the one that this one, in a closure, has its value from, or nil */
enum { ASSIGNED = 1, CAPTURED = 2 };
#define SLOT(v) CADR(v)
#define SETSLOT(v, n) store(CDR(v), 0, NUM(n))
static val variable(val root, val fn) { return cons(NUM(0), cons(NUM(0), cons(root, fn))); }
static val rootof(val v) { val r = CAR(CDDR(v)); return r == NIL ? v : r; }
static void flag(val v, int f) { v = rootof(v); store(v, 0, CAR(v) | f << 1); }
static int isboxed(val v) { return (INT(CAR(rootof(v))) & 3) == 3; }
/* a function: (its variables' list, what it takes along: ((outer . inner) ...), the function around it, its body's nodes . number, + REST) */
#define F_VARS(f) CAR(f)
#define F_TAKES(f) CADR(f)
#define F_AROUND(f) CAR(CDDR(f))
#define F_BODY(f) CADR(CDDR(f))
#define F_COUNT(f) INT(CDDR(CDDR(f)))

static val inside(val v, val fn)        /* variable v, as function fn sees it */
{
    val o, l, x;

    if (CDR(CDDR(v)) == fn) return v;
    o = inside(v, F_AROUND(fn));
    l = assq(o, F_TAKES(fn));
    if (l != NIL) return CDR(l);
    flag(v, CAPTURED);
    x = variable(rootof(v), fn);
    l = cons(cons(o, x), NIL);
    if (F_TAKES(fn) == NIL) store(CDR(fn), 0, l);
    else { for (o = F_TAKES(fn); CDR(o) != NIL; o = CDR(o)) ; store(o, 1, l); }
    return x;
}

static val formerror;                   /* the form that is being looked at */
static void bad(char *what) { error(what, formerror); }
static val part(val l) { if (!ISPAIR(l)) bad("something is missing in"); return CAR(l); }

static val expand(val x, val env, val fn);

static val body(val l, val env, val fn) /* some forms */
{
    val first = NIL, last = NIL, x;

    if (l != NIL && ISPAIR(l) && CDR(l) == NIL) return expand(CAR(l), env, fn);
    for (; l != NIL; l = CDR(l)) {
        x = cons(expand(part(l), env, fn), NIL);
        if (last == NIL) first = x; else store(last, 1, x);
        last = x;
    }
    if (first == NIL) return node(N_CONST, NIL);
    return node(N_SEQ, first);
}

static val args(val l, val env, val fn)
{
    val first = NIL, last = NIL, x;

    for (; l != NIL; l = CDR(l)) {
        x = cons(expand(part(l), env, fn), NIL);
        if (last == NIL) first = x; else store(last, 1, x);
        last = x;
    }
    return first;
}

static val lambda(val params, val forms1, val env, val fn)
{
    val f, vars = NIL, last = NIL, p, x, v;
    int n = 0, rest = 0;

    f = cons(NIL, cons(NIL, cons(fn, cons(NIL, NUM(0)))));
    for (p = params; p != NIL; p = CDR(p)) {
        x = part(p);
        if (x == named[Y_REST] || x == intern(":rest", 5)) {
            if (count(CDR(p)) != 1) bad("one variable must come after &rest in");
            rest = REST; continue;
        }
        if (!ISSYM(x) || x == NIL || x == T) bad("not a variable's name in");
        v = variable(NIL, f);
        env = cons(cons(x, v), env);
        x = cons(v, NIL);
        if (last == NIL) vars = x; else store(last, 1, x);
        last = x;
        n++;
    }
    if (n > 50) bad("too many variables in");
    store(f, 0, vars);
    x = body(forms1, env, f);
    store(CDDR(CDR(f)), 0, x);
    store(CDDR(CDR(f)), 1, NUM(n | rest));
    return node(N_LAMBDA, f);
}

static val let(val x, val env, val fn, int star)
{
    val l, vars = NIL, last = NIL, new = env, b, v, e;

    for (l = part(CDR(x)); l != NIL; l = CDR(l)) {
        b = part(l);
        if (!ISPAIR(b) || !ISSYM(CAR(b)) || count(b) != 2) bad("not a variable and a form in");
        e = expand(CADR(b), star ? new : env, fn);
        v = variable(NIL, fn);
        new = cons(cons(CAR(b), v), new);
        e = cons(cons(v, e), NIL);
        if (last == NIL) vars = e; else store(last, 1, e);
        last = e;
    }
    return node(N_LET, cons(vars, body(CDDR(x), new, fn)));
}

/* `x: a form that makes it */
static val quasi(val x, int depth)
{
    val a;

    if (!ISPAIR(x)) return list2(intern("quote", 5), x);
    if (CAR(x) == named[Y_UNQUOTE]) {
        if (depth == 1) return part(CDR(x));
        return list3(named[Y_LIST], list2(intern("quote", 5), CAR(x)), quasi(CDR(x), depth - 1));
    }
    a = CAR(x);
    if (a == intern("quasiquote", 10)) return list3(named[Y_LIST], list2(intern("quote", 5), a), quasi(CDR(x), depth + 1));
    if (ISPAIR(a) && CAR(a) == named[Y_SPLICE] && depth == 1) return list3(named[Y_APPEND], part(CDR(a)), quasi(CDR(x), depth));
    if (ISPAIR(a) && CAR(a) == named[Y_SPLICE]) a = list3(named[Y_LIST], list2(intern("quote", 5), CAR(a)), quasi(CDR(a), depth - 1));
    else a = quasi(a, depth);
    return list3(named[Y_LIST], a, quasi(CDR(x), depth));
}

static val quoted(val v) { return node(N_CONST, v); }
static val callof(int who, val a, val b) { return node(N_CALL, cons(named[who], list2(a, b))); }

static val special(int k, val x, val env, val fn)
{
    val a, b;
    int n = count(x);

    switch (k) {
    case F_QUOTE: if (n != 2) break; return quoted(CADR(x));
    case F_IF:
        if (n != 3 && n != 4) break;
        a = CDDR(x);
        b = expand(CADR(x), env, fn);
        a = cons(expand(CAR(a), env, fn), expand(n == 4 ? CADR(a) : NIL, env, fn));
        return node(N_IF, cons(b, a));
    case F_LET: case F_LETS: return let(x, env, fn, k == F_LETS);
    case F_SETQ:
        if (n != 3 || !ISSYM(CADR(x))) break;
        b = expand(CAR(CDDR(x)), env, fn);
        a = assq(CADR(x), env);
        if (a != NIL) {
            a = inside(CDR(a), fn);
            flag(a, ASSIGNED);
            return node(N_SETL, cons(a, b));
        }
        return node(N_SETG, cons(CADR(x), b));
    case F_LAMBDA: if (n < 2) break; return lambda(CADR(x), CDDR(x), env, fn);
    case F_FUNCTION:
        if (n != 2) break;
        a = CADR(x);
        if (ISPAIR(a) && CAR(a) == named[Y_LAMBDA]) return expand(a, env, fn);
        if (!ISSYM(a)) break;
        if (fetch(a, S_FUN) != UNBOUND && TYPE(fetch(a, S_FUN)) == T_PRIM) return quoted(fetch(a, S_FUN));
        return node(N_CALL, cons(intern("%function", 9), cons(quoted(a), NIL)));
    case F_DEFUN: case F_DEFMACRO:
        if (n < 3 || !ISSYM(CADR(x))) break;
        a = CDDR(x);
        a = lambda(CAR(a), CDR(a), env, fn);
        return callof(k == F_DEFUN ? Y_SETFUN : Y_SETMACRO, quoted(CADR(x)), a);
    case F_DEFGLOBAL:
        if (n != 3 || !ISSYM(CADR(x))) break;
        return callof(Y_SETGLOBAL, quoted(CADR(x)), expand(CAR(CDDR(x)), env, fn));
    case F_WHILE: if (n < 2) break; a = expand(CADR(x), env, fn); return node(N_WHILE, cons(a, body(CDDR(x), env, fn)));
    case F_PROGN: return body(CDR(x), env, fn);
    case F_AND:
        if (n == 1) return quoted(T);
        if (n == 2) return expand(CADR(x), env, fn);
        a = expand(CADR(x), env, fn);
        return node(N_IF, cons(a, cons(special(k, CDR(x), env, fn), quoted(NIL))));
    case F_OR:
        if (n == 1) return quoted(NIL);
        if (n == 2) return expand(CADR(x), env, fn);
        a = expand(CADR(x), env, fn);
        return node(N_OR, cons(a, special(k, CDR(x), env, fn)));
    case F_COND:
        if (n == 1) return quoted(NIL);
        a = part(CADR(x));
        b = CDR(CADR(x));
        a = expand(a, env, fn);
        if (b == NIL) return node(N_OR, cons(a, special(k, CDR(x), env, fn)));
        if (CAR(a) == NUM(N_CONST) && CDR(a) == T) return body(b, env, fn);
        b = body(b, env, fn);
        return node(N_IF, cons(a, cons(b, special(k, CDR(x), env, fn))));
    case F_QUASI: if (n != 2) break; return expand(quasi(CADR(x), 1), env, fn);
    }
    bad("this form is not right");
    return NIL;
}

static val expand(val x, val env, val fn)
{
    val a, w;
    int n, k;

    DEEP()
    if (ISSYM(x)) {
        if (x == NIL || x == T) return quoted(x);
        a = assq(x, env);
        if (a != NIL) return node(N_LOC, inside(CDR(a), fn));
        return node(N_GLO, x);
    }
    if (!ISPAIR(x)) return quoted(x);
    formerror = x;
    a = CAR(x);
    if (ISPAIR(a) && CAR(a) == named[Y_LAMBDA]) { w = expand(a, env, fn); return node(N_CALLF, cons(w, args(CDR(x), env, fn))); }
    if (!ISSYM(a)) bad("not a function's name begins");
    w = fetch(a, S_WHAT);
    if (w >> 8 == T_SPECIAL) return special(w & 255, x, env, fn);
    if (w >> 8 == T_MACRO) {
        for (n = 0, w = CDR(x); w != NIL; w = CDR(w), n++) push(part(w));
        return expand(apply(fetch(fetch(a, S_FUN), O_MORE), n), env, fn);
    }
    if (w >> 8 == T_PRIM) {
        k = fetch(a, S_PLACE); n = count(CDR(x));
        if (k == P_FUNCALL && n) { w = args(CDR(x), env, fn); return node(N_CALLF, w); }
        if ((k == P_ADD || k == P_MUL) && n > 2) {      /* two and two */
            a = list3(a, CADR(x), CAR(CDDR(x)));
            return expand(cons(CAR(x), cons(a, CDR(CDDR(x)))), env, fn);
        }
        if (k < sizeof codes && n == prims[k].min + (k >= P_ADD && k <= P_MUL ? k == P_SUB ? 1 : 2 : 0)) return node(N_OP, cons(NUM(k), args(CDR(x), env, fn)));
    }
    return node(N_CALL, cons(a, args(CDR(x), env, fn)));
}

/* ------------------------------------------------------------------ codes */
#define CODES 2000
#define CONSTS 150
static byte *code;
static int here = 0;                    /* functions within functions: each begins where the one around it is */
static val *consts;
static int firstconst = 0, nconsts = 0;
static int depth, full;                 /* words on the stack beside the frame; is D one that is needed? */
static byte waits;                      /* a PUSH that may become a part of the next code */

static void put(int b)
{
    if (here == CODES) bad("too large");
    code[here++] = b;
}
static void put2(int w) { put(w >> 8 & 255); put(w & 255); }
static void settle(void) { if (waits) { waits = 0; put(O_PUSH * 2); } }
static void op(int k)                   /* (the codes are even numbers: places in a table) */
{
    if (waits && k <= O_GLO) { waits = 0; k++; }
    settle();
    put(k * 2);
}
static void bring(int k)                 /* before something new comes to D */
{
    if (full) { waits = 1; depth++; full = 0; }
    op(k);
    full = 1;
}
static void slot(val v)
{
    int n = INT(SLOT(v)) * 2;

    if (n < -128 || n > 127) bad("too many variables in");
    put(n & 255);
}
static void constant(val v)
{
    int k;

    for (k = firstconst; k < nconsts && consts[k] != v; k++) ;
    if (k == nconsts) {
        if (k == CONSTS || k - firstconst == 126) bad("too large");
        consts[nconsts++] = v;
    }
    put((k - firstconst + 1) * 2);
}
static int hop(int k) { op(k); put2(0); return here - 2; }
static void land(int at) { int n; settle(); n = here - at; code[at] = n >> 8; code[at + 1] = n & 255; }

static void gen(val x);
static void genfunction(val f, val name);

static void genconst(val v)
{
    if (v == NIL) bring(O_NILC);
    else if (ISNUM(v)) { bring(O_NUMB); put2(v); }
    else { bring(O_CON); constant(v); }
}

static void drop(int n) { for (; n > 60; n -= 60) { op(O_DROP); put(120); depth -= 60; } if (n) { op(O_DROP); put(2 * n); depth -= n; } }

/* the test x, and a jump if it is not so. Nothing is left in D */
static int test(val x)
{
    int k, at;
    val a;

    if (CAR(x) == NUM(N_OP) && (k = INT(CADR(x))) != P_CAR && k != P_CDR && k != P_CONS && !(k >= P_ADD && k <= P_MUL) && k < P_DIV) {
        a = CDDR(x);
        gen(CAR(a));
        if (CDR(a) != NIL) { gen(CADR(a)); depth--; }
        at = hop(k == P_NULL || k == P_NOT ? O_JTRUE : codes[k]);
    }
    else { gen(x); at = hop(O_JNIL); }
    full = 0;
    return at;
}

static void gencall(val x, int skip)
{
    int n = count(x);

    if (n > 50) bad("too many arguments in");
    for (; x != NIL; x = CDR(x)) gen(CAR(x));
    depth -= n - (skip ? 0 : 1);
}

static void gen(val x)
{
    int what = INT(CAR(x)), a, b, n, d;
    val v, l;

    DEEP()
    x = CDR(x);
    switch (what) {
    case N_CONST: genconst(x); break;
    case N_LOC: bring(isboxed(x) ? O_LBOX : O_LOC); slot(x); break;
    case N_GLO: bring(O_GLO); constant(x); break;
    case N_SETL: gen(CDR(x)); op(isboxed(CAR(x)) ? O_SETBOX : O_SETLOC); slot(CAR(x)); break;
    case N_SETG: gen(CDR(x)); op(O_SETGLO); constant(CAR(x)); break;
    case N_IF:
        a = test(CAR(x)); d = depth;
        gen(CADR(x)); b = hop(O_JUMP);
        land(a); depth = d; full = 0;
        gen(CDDR(x)); land(b);
        break;
    case N_OR: gen(CAR(x)); a = hop(O_JTRUE); full = 0; gen(CDR(x)); land(a); break;
    case N_SEQ:
        for (; x != NIL; x = CDR(x)) {
            if (CDR(x) != NIL && CAR(CAR(x)) == NUM(N_CONST)) continue;
            if (CDR(x) != NIL && full) { waits = 1; depth++; full = 0; settle(); }
            gen(CAR(x));
            if (CDR(x) != NIL) full = 0;
        }
        break;
    case N_LET:
        n = 0;
        for (l = CAR(x); l != NIL; l = CDR(l), n++) {
            gen(CDR(CAR(l)));
            if (isboxed(CAR(CAR(l)))) op(O_MKBOX);
            settle(); op(O_PUSH); depth++; full = 0;
            SETSLOT(CAR(CAR(l)), -depth);
        }
        gen(CDR(x));
        drop(n);
        break;
    case N_WHILE:
        if (full) { waits = 1; depth++; full = 0; }
        settle(); a = here;
        b = test(CAR(x));
        gen(CDR(x)); full = 0;
        op(O_LOOP); put2(a - here);
        land(b); bring(O_NILC);
        break;
    case N_LAMBDA: genfunction(x, NIL); break;
    case N_CALL:
        v = CAR(x); x = CDR(x);
        if (x == NIL) { bring(O_CALL0); constant(v); break; }    /* (a PUSH that waits comes before it) */
        n = count(x); gencall(x, 0);
        op(O_CALL); constant(v); put(n);
        break;
    case N_CALLF:
        n = count(x) - 1; gencall(x, 0);
        op(O_CALLF); put(n);
        depth++; drop(1);
        break;
    case N_OP:
        what = INT(CAR(x)); x = CDR(x);
        a = codes[what];
        if (a == O_ADD || a == O_SUB) {
            v = CADR(x);
            if (CAR(v) == NUM(N_CONST) && ISNUM(CDR(v)) && CDR(v) != NUM(-16384)) {
                gen(CAR(x)); op(O_ADDK); n = 2 * INT(CDR(v)); put2(a == O_ADD ? n : -n);
                break;
            }
        }
        if (a >= O_ADD) {
            gen(CAR(x));
            if (CDR(x) != NIL) { gen(CADR(x)); depth--; }
            op(a);
            break;
        }
        a = test(node(N_OP, cons(NUM(what), x))); d = depth;
        genconst(T); b = hop(O_JUMP);
        land(a); depth = d; full = 0; genconst(NIL); land(b);
        break;
    }
}

/* function f: its code is made, and here the codes that make a value of it */
static void genfunction(val f, val name)
{
    int start, first = firstconst, n = F_COUNT(f) & 127, k, d, fl, w, size;
    val l, v, c;

    if (full) { waits = 1; depth++; full = 0; }
    settle();
    start = here; d = depth; fl = full;
    firstconst = nconsts; full = 0;
    k = 0;
    for (l = F_VARS(f); l != NIL; l = CDR(l), k++) SETSLOT(CAR(l), FRAME + n - 1 - k);
    k = 0;
    for (l = F_TAKES(f); l != NIL; l = CDR(l)) SETSLOT(CDR(CAR(l)), -++k);
    depth = k;
    for (l = F_VARS(f); l != NIL; l = CDR(l)) if (isboxed(CAR(l))) { op(O_LOC); slot(CAR(l)); op(O_MKBOX); op(O_SETLOC); slot(CAR(l)); }
    full = 0;
    gen(F_BODY(f));
    op(O_RET); put(2 * n);
    w = 2 * (nconsts - firstconst + 1); size = here - start;
    c = bigobject(T_CODE, F_COUNT(f), name, w + size);
    k = fetch(c, O_BLOCK) >> 8; v = fetch(c, O_PLACE);
    putval(k, v, w);
    for (n = firstconst; n < nconsts; n++) putval(k, v + 2 * (n - firstconst + 1), consts[n]);
    putbig(k, v + w, code + start, size);
    here = start; nconsts = firstconst; firstconst = first; depth = d; full = fl;
    if (F_TAKES(f) == NIL) { genconst(c); return; }
    k = 0;
    for (l = F_TAKES(f); l != NIL; l = CDR(l), k++) { bring(O_LOC); slot(CAR(CAR(l))); }
    genconst(c);
    op(O_MKCLO); put(k); depth -= k;
}

val eval(val form)
{
    val f, x;
    int h = here, fc = firstconst, nc = nconsts, d = depth, fl = full;

    urgent = 1;
    if (nconsts == 0) nconsts = 1;      /* (0: genconst's own) */
    f = CDR(lambda(NIL, cons(form, NIL), NIL, NIL));
    firstconst = nconsts;
    full = 0; depth = 0; waits = 0;
    genfunction(f, NIL);
    x = consts[firstconst];
    here = h; firstconst = fc; nconsts = nc; depth = d; full = fl; waits = 0;
    urgent = 0;
    return apply(x, 0);
}

val load(FILE *f, int prompt)
{
    val v = NIL;
    struct input new, *old = in;

    in = &new;
    new.f = f; new.at = new.buf; *new.buf = 0;
    for (;;) {
        if (prompt) { printf("> "); fflush(stdout); }
        urgent = 1;
        v = readform();
        if (v == eof) { in = old; return T; }
        v = eval(v);
        if (prompt) { print(v, stdout, 1); putchar('\n'); }
    }
}

void initcompile(void)
{
    int k;

    code = room(CODES); consts = room(CONSTS * sizeof(val)); memset(consts, 0, CONSTS * sizeof(val));
    roots(named, NAMED); roots(consts, CONSTS); roots(&formerror, 1);
    for (k = 0; k < NAMED; k++) named[k] = intern(names[k], strlen(names[k]));
    for (k = 0; forms[k]; k++) store(intern(forms[k], strlen(forms[k])), S_WHAT, T_SPECIAL << 8 | k);
}
void forget(void) { here = firstconst = nconsts = depth = full = 0; waits = 0; }
