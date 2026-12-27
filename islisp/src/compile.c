/* The compiler, in two steps. expand makes lists of a form in which macros are gone, variables are found and each node begins with
 * what it is; after that it is known which variables go into closures, and are set. gen makes the machine's codes */
#include "lisp.h"

/* a node: (what . the rest) */
enum { N_CONST, N_LOC, N_GLO, N_SETL, N_SETG, N_IF, N_OR, N_SEQ, N_LET, N_WHILE, N_LAMBDA, N_CALL, N_CALLF, N_OP,
    N_BLOCK, N_LEAVE, N_EXIT, N_TAGS, N_GO, N_CATCH, N_PROTECT, N_DYNLET, N_STEPS, N_LIST };
/* the forms */
enum {
#define F(name, text) F_##name,
#include "texts.h"
    NFORMS };
/* the primitives (by number: run.c) that have codes; a jump first tests, and T or nil is made of it if it is wanted */
byte codes[] = { O_CAR, O_CDR, O_CONS, O_JNEQ, O_JNIL, O_JNIL, O_JNPAIR, O_ADD, O_SUB, O_MUL, O_JNLT, O_JNGT, O_JNLE, O_JNGE, O_JNNE, O_DIV, O_MOD, O_SETCAR, O_SETCDR, O_ELT, O_AREF, O_SETELT, O_SETAREF };

#define NAMED 15
static val named[NAMED];                /* symbols that we need */
enum { Y_REST, Y_LAMBDA, Y_UNQUOTE, Y_SPLICE, Y_SETFUN, Y_SETMACRO, Y_SETGLOBAL, Y_LIST, Y_APPEND, Y_MEMBER, Y_SETCONST, Y_HANDLER, Y_IGNORE, Y_VECTOR, Y_CONS };
static char *names[] = { "&rest", "lambda", "unquote", "unquote-splicing", "%setfun", "%setmacro", "%setglobal", "%list", "%append", "member", "%setconst", "%handler", "%ignore", "%vector", "%cons" };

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

/* the dynamic variables: (name . a symbol that has the value); the constants */
static val dynamics = NIL, constants = NIL;

/* a block, or tagbody: a list of
 * its mark's variable, if an exit from elsewhere needs one: from another function, or from inside of something with a mark; the fence and
 * function where it is; then gen's: the stack's depth, is it at the function's end, the jumps to its end */
enum { B_VAR, B_MARKED, B_FENCE, B_FN, B_DEPTH, B_TAIL, B_JUMPS };
/* now.fence is another number inside of each form that has a mark. A tag: (its tagbody, its number, its place or nil, jumps to there) */
enum { T_BODY, T_NUMBER, T_AT, T_JUMPS };
static int fences = 0;

static val rest(val l, int n) { while (n--) l = CDR(l); return l; }
#define PART(l, n) CAR(rest(l, n))
#define SETPART(l, n, v) store(rest(l, n), 0, v)

static val newblock1(val fn)
{
    return cons(variable(NIL, fn), cons(NIL, cons(NUM(now.fence), cons(fn, list3(NIL, NIL, NIL)))));
}

static val formerror;                   /* the form that is being looked at */
static void bad(int what) { error(what, formerror); }
static int length(val l)                /* -1: it is not a list, or ends with a dot */
{
    int n = count(l);

    return rest(l, n) == NIL ? n : -1;
}

static void naming(val s, int any)      /* may that be the name of something new? any: of a function or so, that nil and t can be, too */
{
    val w;
    char c = 0;

    if (ISSYM(s) && (any || (s != NIL && s != T))) {
        w = fetch(s, S_NAME);
        if (fetch(w, O_MORE) != NUM(0)) getbig(fetch(w, O_BLOCK) >> 8, fetch(w, O_PLACE), &c, 1);
        if (c != ':' && c != '&') return;
    }
    bad(E_VARNAME);
}
/* variable v by the name s in front of the names there are; none of those before `old` may be the same */
static val named1(val s, val v, val env, val old)
{
    val l;

    naming(s, 0);
    for (l = env; l != old; l = CDR(l)) if (CAR(CAR(l)) == s) bad(E_TWICE);
    return cons(cons(s, v), env);
}

static val part(val l) { if (!ISPAIR(l)) bad(E_MISSING); return CAR(l); }

static val expand(val x, val env, val fn), withfile(val x, int k);

static val reversed(val l) { val r = NIL; for (; ISPAIR(l); l = CDR(l)) r = cons(CAR(l), r); return r; }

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

/* hidden: nil, or a variable more, the last. If it is not wanted (now.next) it is not there */
static val lambda(val params, val forms1, val env, val fn, val hidden)
{
    val f, vars = NIL, last = NIL, p, x, v, old = env;
    int n = 0, rest = 0;

    f = cons(NIL, cons(NIL, cons(fn, cons(NIL, NUM(0)))));
    for (p = params; p != NIL; p = CDR(p)) {
        x = part(p);
        if (x == named[Y_REST] || x == intern(":rest", 5)) {
            if (length(CDR(p)) != 1) bad(E_REST);
            rest = REST; continue;
        }
        v = variable(NIL, f);
        env = named1(x, v, env, old);
        x = cons(v, NIL);
        if (last == NIL) vars = x; else store(last, 1, x);
        last = x;
        n++;
    }
    if (n > 50) bad(E_VARS);
    p = last;
    if (hidden != NIL) {
        v = variable(NIL, f);
        env = cons(cons(hidden, v), env);
        x = cons(v, NIL);
        if (last == NIL) vars = x; else store(last, 1, x);
    }
    store(f, 0, vars);
    x = body(forms1, env, f);
    if (hidden != NIL) {
        if (now.next) { n++; rest = 0; }
        else if (p == NIL) store(f, 0, NIL);
        else store(p, 1, NIL);
    }
    store(CDDR(CDR(f)), 0, x);
    store(CDDR(CDR(f)), 1, NUM(n | rest));
    return node(N_LAMBDA, f);
}

static val let(val x, val env, val fn, int star)
{
    val l, vars = NIL, last = NIL, new = env, b, v, e;

    for (l = part(CDR(x)); l != NIL; l = CDR(l)) {
        b = part(l);
        if (length(b) != 2) bad(E_BINDING);
        e = expand(CADR(b), star ? new : env, fn);
        v = variable(NIL, fn);
        new = named1(CAR(b), v, new, star ? new : env);
        e = cons(cons(v, e), NIL);
        if (last == NIL) vars = e; else store(last, 1, e);
        last = e;
    }
    return node(N_LET, cons(vars, body(CDDR(x), new, fn)));
}

/* `x: a form that makes it: (%append (%list a b ...) spliced ... tail), flat, as C's stack is small */
#define SOME 20                         /* the most in one %list */
static val quote1(val x) { return list2(intern("quote", 5), x); }

static val quasi(val x, int depth)
{
    val a, all = NIL, some = NIL, quasiquote = intern("quasiquote", 10);     /* both backwards */
    int k, n = 0, fresh = 0;

    DEEP()
    if (ISTYPE(x, T_VEC)) {             /* as the list of its elements */
        for (a = NIL, k = INT(fetch(x, O_MORE)); k--; ) a = cons(element(x, k), a);
        return list2(named[Y_VECTOR], quasi(a, depth));
    }
    for (; ISPAIR(x); x = CDR(x)) {
        a = CAR(x);
        if (a == named[Y_UNQUOTE] || a == quasiquote) break;            /* here, or as the tail: (a . ,b) is (a unquote b) */
        fresh = 1;
        if (count(all) > 40) all = cons(cons(named[Y_APPEND], reversed(all)), NIL);     /* a call has 50 arguments at most */
        if (ISPAIR(a) && CAR(a) == named[Y_SPLICE] && depth == 1) {
            if (n) all = cons(cons(named[Y_LIST], reversed(some)), all);
            some = NIL; n = fresh = 0;
            all = cons(part(CDR(a)), all);
            continue;
        }
        if (ISPAIR(a) && CAR(a) == named[Y_SPLICE]) a = list3(named[Y_CONS], quote1(CAR(a)), quasi(CDR(a), depth - 1));
        else a = quasi(a, depth);
        if (n == SOME) { all = cons(cons(named[Y_LIST], reversed(some)), all); some = NIL; n = 0; }
        some = cons(a, some); n++;
    }
    if (n) all = cons(cons(named[Y_LIST], reversed(some)), all);
    if (!ISPAIR(x)) a = quote1(x);
    else if (CAR(x) == quasiquote) a = list3(named[Y_CONS], quote1(CAR(x)), quasi(CDR(x), depth + 1));
    else if (depth == 1) a = part(CDR(x));
    else a = list3(named[Y_CONS], quote1(CAR(x)), quasi(CDR(x), depth - 1));
    if (all == NIL) return a;
    if (x == NIL && fresh) { if (CDR(all) == NIL) return CAR(all); }
    else all = cons(a, all);
    return cons(named[Y_APPEND], reversed(all));
}

static val quoted(val v) { return node(N_CONST, v); }
static val callof(int who, val a, val b) { return node(N_CALL, cons(named[who], list2(a, b))); }

static val local(val b, val fn)         /* can one get to the end of b with a jump? If not, the variable with what it is known by */
{
    if (PART(b, B_FN) == fn && PART(b, B_FENCE) == NUM(now.fence)) return NIL;
    SETPART(b, B_MARKED, T);
    return node(N_LOC, inside(PART(b, B_VAR), fn));
}

static val fenced(val l, val env, val fn)       /* forms inside of a mark */
{
    int f = now.fence;
    val x;

    now.fence = ++fences & 8191;
    x = body(l, env, fn);
    now.fence = f;
    return x;
}

/* the symbol that has the value of the dynamic variable s */
val dynamic(val s)
{
    val v = assq(s, dynamics);

    if (v != NIL) return CDR(v);
    naming(s, 1);
    v = symbol();
    store(v, S_NAME, fetch(s, S_NAME));
    dynamics = cons(cons(s, v), dynamics);
    return v;
}

static val setting(val s, val x, val env, val fn)       /* setq */
{
    val a;

    if (!ISSYM(s) || s == NIL || s == T) bad(E_VARNAME);
    a = assq(s, env);
    if (a != NIL) {
        a = inside(CDR(a), fn);
        flag(a, ASSIGNED);
        return node(N_SETL, cons(a, x));
    }
    if (assq(s, constants) != NIL) bad(E_SETCONST);
    return node(N_SETG, cons(s, x));
}

static val global(int who, val x, val env, val fn)      /* defglobal and such: x is (name form) */
{
    return callof(who, quoted(CAR(x)), expand(CADR(x), env, fn));
}

static val blockform(val x, val env, val fn)
{
    val b, l, was = now.blocks;

    if (!ISSYM(CADR(x))) bad(E_BLOCKNAME);
    b = newblock1(fn);
    now.blocks = cons(cons(CADR(x), b), was);
    l = body(CDDR(x), env, fn);
    now.blocks = was;
    return node(N_BLOCK, cons(b, l));
}

static val tagbody(val x, val env, val fn)
{
    val b = newblock1(fn), l, was = now.tags, first = NIL, last = NIL, v;
    int n = 0;

    for (l = CDR(x); l != NIL; l = CDR(l)) if (!ISPAIR(part(l))) {
        if (!ISSYM(CAR(l))) continue;   /* (a form, if a useless one) */
        now.tags = cons(cons(CAR(l), cons(b, list3(NUM(n), NIL, NIL))), now.tags);
        n++;
    }
    /* what is there: a tag (nil . it) or a node */
    for (l = CDR(x); l != NIL; l = CDR(l)) {
        if (!ISSYM(CAR(l))) v = expand(CAR(l), env, fn);
        else v = cons(NIL, CDR(assq(CAR(l), now.tags)));
        v = cons(v, NIL);
        if (last == NIL) first = v; else store(last, 1, v);
        last = v;
    }
    now.tags = was;
    return node(N_TAGS, cons(b, first));
}

static val functions(val x, val env, val fn, int labels)
{
    val l, vars = NIL, was = now.funs, new = was, sets = NIL, b, v, f;

    for (l = part(CDR(x)); l != NIL; l = CDR(l)) {
        b = part(l);
        if (length(b) < 2) bad(E_FORMFUN);
        v = variable(NIL, fn);
        new = named1(CAR(b), v, new, was);
        if (labels) { f = quoted(NIL); sets = cons(cons(v, b), sets); }
        else f = lambda(CADR(b), CDDR(b), env, fn, NIL);
        vars = cons(cons(v, f), vars);
    }
    now.funs = new;
    v = body(CDDR(x), env, fn);
    v = cons(v, NIL);
    for (l = sets; l != NIL; l = CDR(l)) {
        b = CAR(l);
        flag(CAR(b), ASSIGNED);
        f = lambda(CADR(CDR(b)), CDDR(CDR(b)), env, fn, NIL);
        v = cons(node(N_SETL, cons(CAR(b), f)), v);
    }
    now.funs = was;
    return node(N_LET, cons(reversed(vars), node(N_SEQ, v)));
}

/* case and case-using: key and the function are in variables */
static val cases(val l, val key, val pred, val env, val fn)
{
    val c, k, test = NIL, v;
    int n;

    if (l == NIL) return quoted(NIL);
    c = part(l);
    k = part(c);
    if (k == T ? CDR(l) != NIL : length(k) < 0) bad(E_KEYS);
    if (k == T) return body(CDR(c), env, fn);
    v = node(N_LOC, key);
    n = length(k);
    for (c = k; c != NIL; c = CDR(c)) if (!ISNUM(CAR(c)) && numeric(CAR(c))) n = 9;     /* (eq is not enough) */
    if (pred == NIL && n > 2) test = node(N_CALL, cons(named[Y_MEMBER], list2(v, quoted(k))));
    else for (k = reversed(k); k != NIL; k = CDR(k)) {
        c = quoted(CAR(k));
        c = pred == NIL ? node(N_OP, cons(NUM(P_EQ), list2(v, c))) : node(N_CALLF, list3(node(N_LOC, pred), v, c));
        test = test == NIL ? c : node(N_OR, cons(c, test));
    }
    if (test == NIL) test = quoted(NIL);
    v = body(CDR(CAR(l)), env, fn);
    return node(N_IF, cons(test, cons(v, cases(CDR(l), key, pred, env, fn))));
}

static val forform(val x, val env, val fn)
{
    val l, vars = NIL, steps = NIL, new = env, b, v, end;

    for (l = CADR(x); l != NIL; l = CDR(l)) {
        b = part(l);
        if (length(b) < 2 || length(b) > 3) bad(E_BINDINGS);
        v = variable(NIL, fn);
        new = named1(CAR(b), v, new, env);
        vars = cons(cons(v, expand(CADR(b), env, fn)), vars);
    }
    for (l = CADR(x); l != NIL; l = CDR(l)) if (length(CAR(l)) == 3) {
        v = CDR(assq(CAR(CAR(l)), new));
        flag(v, ASSIGNED);
        steps = cons(cons(v, expand(PART(CAR(l), 2), new, fn)), steps);
    }
    end = part(CDDR(x));
    v = body(CDR(CDDR(x)), new, fn);
    if (steps != NIL) v = node(N_SEQ, list2(v, node(N_STEPS, reversed(steps))));
    b = expand(part(end), new, fn);
    v = node(N_WHILE, cons(node(N_OP, list2(NUM(P_NULL), b)), v));
    v = node(N_SEQ, list2(v, body(CDR(end), new, fn)));
    return node(N_LET, cons(reversed(vars), v));
}

static val macro(val x)                 /* what a macro makes of form x */
{
    int n = 0;
    val l;

    for (l = CDR(x); l != NIL; l = CDR(l), n++) push(part(l));
    return apply(fetch(fetch(CAR(x), S_FUN), O_MORE), n);
}

static val setter(val s, int prim)      /* the name of the function for (setf (s x)): set-s if s is built in, or else (setf s) */
{
    val w = fetch(s, S_NAME);
    char buf[LINE];
    int n = INT(fetch(w, O_MORE)), k = prim ? 4 : 6;

    if (n > LINE - 10) bad(E_PLACE);
    strcpy(buf, prim ? "set-" : "(setf ");
    getbig(fetch(w, O_BLOCK) >> 8, fetch(w, O_PLACE), buf + k, n);
    n += k;
    if (!prim) buf[n++] = ')';
    return intern(buf, n);
}

static val setf(val x, val env, val fn)
{
    val p = CADR(x), a, l;

    if (!ISPAIR(p)) return setting(p, expand(CAR(CDDR(x)), env, fn), env, fn);
    a = CAR(p);
    if (!ISSYM(a)) bad(E_PLACE);
    if (assq(a, now.funs) == NIL && fetch(a, S_WHAT) >> 8 == T_MACRO) return expand(list3(CAR(x), macro(p), CAR(CDDR(x))), env, fn);
    if (fetch(a, S_WHAT) == (T_SPECIAL << 8 | F_DYNAMIC) && length(p) == 2) return expand(list3(intern("set-dynamic", 11), CAR(CDDR(x)), part(CDR(p))), env, fn);
    l = cons(CAR(CDDR(x)), CDR(p));
    return expand(cons(setter(a, fetch(a, S_WHAT) >> 8 == T_PRIM), l), env, fn);
}

static val aclass(val s)
{
    val c = classnamed(s);

    if (c == NIL) error(E_NOCLASS, s);
    return c;
}

/* ------------------------------------------------------------------ defclass, defgeneric, defmethod: calls of %defclass and so on (objects.c) */
static void newname(val s)
{
    naming(s, 1);
    if (fetch(s, S_WHAT) >> 8 == T_SPECIAL) bad(E_SPECIAL);
}
static val funcname(val s)              /* of a generic function: s or (setf s) */
{
    if (ISPAIR(s) && length(s) == 2 && ISSYM(CAR(s)) && fetch(CAR(s), S_WHAT) == (T_SPECIAL << 8 | F_SETF)) { newname(CADR(s)); return setter(CADR(s), 0); }
    newname(s);
    return s;
}
static int keyword(val s, int from, int n) { return spelled(s, TX_LISP + from, n); }
static int isconstant(val x) { return ISPAIR(x) ? CAR(x) == intern("quote", 5) && length(x) == 2 : !ISSYM(x) || x == NIL || x == T; }

static val defclass(val x, val env, val fn)
{
    val first, last, l, s, a, v, names = NIL, initarg, init, funs, abstract = UNBOUND;
    int k;

    newname(CADR(x));
    l = CDDR(x);
    if (length(CAR(l)) < 0 || length(CADR(l)) < 0) bad(E_FORM);
    for (s = CDDR(l); s != NIL; s = CDR(s)) {
        a = part(s);
        if (length(a) != 2) bad(E_OPTION);
        v = CADR(a);
        switch (keyword(CAR(a), L_KMETACLASS, 2)) {
        case 0: a = classnamed(v); if (a == NIL || theclass(a) != C_STDCLASS) bad(E_OPTION); break;
        case 1: if ((v != NIL && v != T) || (abstract != UNBOUND && abstract != v)) bad(E_OPTION); abstract = v; break;
        default: bad(E_OPTION);
        }
    }
    last = cons(quoted(abstract == T ? T : NIL), NIL);
    first = cons(quoted(CADR(x)), cons(quoted(CAR(l)), last));
    for (l = CADR(l); l != NIL; l = CDR(l)) {
        formerror = x;
        s = CAR(l);
        if (!ISPAIR(s)) s = cons(s, NIL);
        naming(CAR(s), 0);
        for (a = names; a != NIL; a = CDR(a)) if (CAR(a) == CAR(s)) bad(E_TWICE);
        names = cons(CAR(s), names);
        initarg = init = funs = NIL;
        for (a = CDR(s); a != NIL; a = CDDR(a)) {
            formerror = x;
            if (length(a) < 2) bad(E_OPTION);
            v = CADR(a);
            switch (k = keyword(CAR(a), L_KREADER, 6)) {
            case 0: case 1: case 2: newname(v); funs = cons(cons(NUM(k), v), funs); break;
            case 3: newname(v); funs = cons(cons(NUM(0), v), cons(cons(NUM(1), setter(v, 0)), funs)); break;
            case 4: naming(v, 1); if (initarg != NIL) bad(E_TWICE); initarg = cons(v, NIL); break;
            case 5:
                if (init != NIL) bad(E_TWICE);
                if (isconstant(v)) init = quoted(cons(ISPAIR(v) ? CADR(v) : v, NIL));
                else init = lambda(NIL, cons(v, NIL), env, fn, NIL);
                break;
            default: bad(E_OPTION);
            }
        }
        v = cons(init == NIL ? quoted(NIL) : init, NIL);
        store(last, 1, cons(quoted(cons(CAR(s), cons(initarg, funs))), v));
        last = v;
    }
    return node(N_CALL, cons(intern("%defclass", 9), first));
}

/* l: (qualifier ... arguments form ...), for the generic function s */
static val method(val s, val l, val env, val fn)
{
    val params = NIL, last = NIL, classes = NIL, plast = NIL, was = now.funs, hidden, p, x, f, v, whole = formerror;
    int k = 0, n = 0, next = now.next;

    for (; ISPAIR(l) && !ISPAIR(CAR(l)) && CAR(l) != NIL; l = CDR(l)) {
        if (k || (k = keyword(CAR(l), L_KBEFORE, 3) + 1) == 0) bad(E_OPTION);
    }
    for (p = part(l); p != NIL; p = CDR(p)) {
        x = part(p); v = NUM(C_OBJECT);
        if (ISPAIR(x)) { if (n & REST || length(x) != 2) bad(E_VARNAME); v = CADR(x); x = CAR(x); }
        if (x == named[Y_REST] || x == intern(":rest", 5)) n |= REST;
        else if (!(n & REST)) {
            n++;
            v = cons(v, NIL);
            if (last == NIL) classes = v; else store(last, 1, v);
            last = v;
        }
        v = cons(x, NIL);
        if (plast == NIL) params = v; else store(plast, 1, v);
        plast = v;
    }
    hidden = symbol();
    now.funs = cons(cons(intern("next-method-p", 13), cons(T, cons(intern("%nextp", 6), hidden))), was);
    now.funs = cons(cons(intern("call-next-method", 16), cons(T, cons(intern("%callnext", 9), hidden))), now.funs);
    now.next = 0;
    f = lambda(params, CDR(l), env, fn, hidden);
    v = cons(NUM(k), cons(NUM(n), cons(now.next ? NUM(n) : NIL, classes)));
    now.next = next; now.funs = was; formerror = whole;
    return node(N_CALL, cons(intern("%defmethod", 10), cons(quoted(s), list2(quoted(v), f))));
}

static val defgeneric(val x, val env, val fn)
{
    val s = funcname(CADR(x)), l, o, v, comb = UNBOUND, class = NIL, forms = cons(quoted(CADR(x)), NIL), f;
    int k;

    f = CDR(lambda(CAR(CDDR(x)), NIL, env, fn, NIL));
    for (l = reversed(CDR(CDDR(x))); l != NIL; l = CDR(l)) {
        o = CAR(l);
        formerror = x;
        if (!ISPAIR(o)) bad(E_OPTION);
        k = keyword(CAR(o), L_KMETHOD, 3);
        if (k == 0) { forms = cons(method(s, CDR(o), env, fn), forms); continue; }
        if (k < 0 || length(o) != 2) bad(E_OPTION);
        v = CADR(o);
        if (k == 1) {
            if (comb != UNBOUND || (v != NIL && keyword(v, L_KSTANDARD, 2) < 0)) bad(E_OPTION);
            comb = TRUTH(v != NIL);
        } else {
            if (class != NIL) bad(E_OPTION);
            class = classnamed(v);
            if (class == NIL || theclass(class) != C_STDGENERIC) bad(E_OPTION);
        }
    }
    k = F_COUNT(f); if (k & REST) k--;  /* (without the rest) */
    v = list3(quoted(s), quoted(NUM(k)), quoted(comb == NIL ? NIL : T));
    return node(N_SEQ, cons(node(N_CALL, cons(intern("%defgeneric", 11), v)), forms));
}

static val special(int k, val x, val env, val fn)
{
    val a, b;
    int n = length(x);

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
        if (n != 3) break;
        b = expand(CAR(CDDR(x)), env, fn);
        return setting(CADR(x), b, env, fn);
    case F_LAMBDA: if (n < 2) break; return lambda(CADR(x), CDDR(x), env, fn, NIL);
    case F_FUNCTION:
        if (n != 2) break;
        a = CADR(x);
        if (ISPAIR(a) && CAR(a) == named[Y_LAMBDA]) return expand(a, env, fn);
        if (!ISSYM(a)) break;
        b = assq(a, now.funs);
        if (b != NIL && CAR(CDR(b)) == T) {
            b = CDDR(b); now.next = 1;
            return expand(list3(named[Y_LAMBDA], NIL, list2(CAR(b), CDR(b))), env, fn);
        }
        if (b != NIL) return node(N_LOC, inside(CDR(b), fn));
        if (fetch(a, S_FUN) != UNBOUND && TYPE(fetch(a, S_FUN)) == T_PRIM) return quoted(fetch(a, S_FUN));
        return node(N_CALL, cons(intern("%function", 9), cons(quoted(a), NIL)));
    case F_DEFUN: case F_DEFMACRO:
        if (n < 3 || !ISSYM(CADR(x))) break;
        if (fetch(CADR(x), S_WHAT) >> 8 == T_SPECIAL) bad(E_SPECIAL);
        naming(CADR(x), 1);
        a = CDDR(x);
        a = lambda(CAR(a), CDR(a), env, fn, NIL);
        return callof(k == F_DEFUN ? Y_SETFUN : Y_SETMACRO, quoted(CADR(x)), a);
    case F_DEFGLOBAL:
        if (n != 3 || !ISSYM(CADR(x))) break;
        if (CADR(x) == NIL || CADR(x) == T || assq(CADR(x), constants) != NIL) bad(E_CONSTANT);
        naming(CADR(x), 0);
        return global(Y_SETGLOBAL, CDR(x), env, fn);
    case F_DEFCONST:
        if (n != 3 || !ISSYM(CADR(x))) break;
        naming(CADR(x), 0);
        return global(Y_SETCONST, CDR(x), env, fn);
    case F_DEFDYN:
        if (n != 3) break;
        naming(CADR(x), 1);
        b = callof(Y_SETGLOBAL, quoted(dynamic(CADR(x))), expand(CAR(CDDR(x)), env, fn));
        return node(N_SEQ, list2(b, quoted(CADR(x))));
    case F_DYNAMIC: if (n != 2) break; return node(N_GLO, dynamic(CADR(x)));
    case F_SETDYN: if (n != 3) break; b = expand(CADR(x), env, fn); return node(N_SETG, cons(dynamic(CAR(CDDR(x))), b));
    case F_DYNLET:
        if (n < 2) break;
        b = NIL;
        for (a = CADR(x); a != NIL; a = CDR(a)) {
            if (length(part(a)) != 2) bad(E_BINDING);
            b = cons(cons(dynamic(CAR(CAR(a))), expand(CADR(CAR(a)), env, fn)), b);
        }
        return node(N_DYNLET, cons(reversed(b), fenced(CDDR(x), env, fn)));
    case F_BLOCK: if (n < 2) break; return blockform(x, env, fn);
    case F_RETURN:
        if (n != 3) break;
        a = assq(CADR(x), now.blocks);
        if (a == NIL) bad(E_NOBLOCK);
        a = CDR(a);
        b = local(a, fn);
        x = expand(CAR(CDDR(x)), env, fn);
        if (b == NIL) return node(N_LEAVE, cons(a, x));
        return node(N_EXIT, cons(NUM(0), cons(b, x)));
    case F_TAGBODY: return tagbody(x, env, fn);
    case F_GO:
        if (n != 2) break;
        a = assq(CADR(x), now.tags);
        if (a == NIL) bad(E_NOTAG);
        a = CDR(a);
        b = local(PART(a, T_BODY), fn);
        if (b == NIL) return node(N_GO, a);
        return node(N_EXIT, cons(NUM(0), cons(b, quoted(PART(a, T_NUMBER)))));
    case F_CATCH: if (n < 2) break; a = expand(CADR(x), env, fn); return node(N_CATCH, cons(a, fenced(CDDR(x), env, fn)));
    case F_THROW:
        if (n != 3) break;
        a = expand(CADR(x), env, fn);
        return node(N_EXIT, cons(NUM(1), cons(a, expand(CAR(CDDR(x)), env, fn))));
    case F_PROTECT:
        if (n < 2) break;
        a = fenced(cons(CADR(x), NIL), env, fn);
        return node(N_PROTECT, cons(a, fenced(CDDR(x), env, fn)));
    case F_CLASS:
        if (n != 2) break;
        a = classnamed(CADR(x));        /* (it can come later) */
        return a != NIL ? quoted(a) : node(N_CALL, cons(intern("%class", 6), cons(quoted(CADR(x)), NIL)));
    case F_DEFCLASS: if (n < 4) break; return defclass(x, env, fn);
    case F_DEFGENERIC: if (n < 3) break; return defgeneric(x, env, fn);
    case F_DEFMETHOD:
        if (n < 3) break;
        a = funcname(CADR(x));
        return node(N_SEQ, list2(method(a, CDDR(x), env, fn), quoted(CADR(x))));
    case F_HANDLER:
        if (n < 2) break;
        a = cons(cons(handlers, node(N_CALL, list2(named[Y_HANDLER], expand(CADR(x), env, fn)))), NIL);
        return node(N_DYNLET, cons(a, fenced(CDDR(x), env, fn)));
    case F_IGNORE:                      /* a catch; what it is known by is among the handlers */
        b = variable(NIL, fn);
        a = cons(cons(handlers, node(N_LOC, b)), NIL);
        a = node(N_DYNLET, cons(a, fenced(CDR(x), env, fn)));
        a = node(N_CATCH, cons(node(N_LOC, b), a));
        return node(N_LET, cons(cons(cons(b, node(N_CALL, cons(named[Y_IGNORE], NIL))), NIL), a));
    case F_STDIN: case F_STDOUT: case F_STDERR:
        if (n < 2) break;
        a = list3(intern("%standard", 9), quoted(NUM(k - F_STDIN)), expand(CADR(x), env, fn));
        a = cons(cons(standard[k - F_STDIN], node(N_CALL, a)), NIL);
        return node(N_DYNLET, cons(a, fenced(CDDR(x), env, fn)));
    case F_WITHIN: case F_WITHOUT: case F_WITHIO: if (n < 2) break; return expand(withfile(x, k - F_WITHIN), env, fn);
    case F_SETF: if (n != 3) break; return setf(x, env, fn);
    case F_FLET: case F_LABELS: if (n < 2) break; return functions(x, env, fn, k == F_LABELS);
    case F_CASE: case F_CASEUSING:
        if (n < 2 + (k == F_CASEUSING)) break;
        a = NIL;
        x = CDR(x);
        if (k == F_CASEUSING) { a = cons(variable(NIL, fn), expand(CAR(x), env, fn)); x = CDR(x); }
        b = cons(variable(NIL, fn), expand(CAR(x), env, fn));
        x = cases(CDR(x), CAR(b), a == NIL ? NIL : CAR(a), env, fn);
        b = cons(b, NIL);
        return node(N_LET, cons(a == NIL ? b : cons(a, b), x));
    case F_FOR: if (n < 3) break; return forform(x, env, fn);
    case F_THE: if (n != 3) break; aclass(CADR(x)); return expand(CAR(CDDR(x)), env, fn);
    case F_ASSURE:
        if (n != 3) break;
        a = aclass(CADR(x));
        return node(N_CALL, cons(intern("%assure", 7), list2(expand(CAR(CDDR(x)), env, fn), quoted(a))));
    case F_CONVERT:
        if (n != 3) break;
        a = aclass(CAR(CDDR(x)));
        return node(N_CALL, cons(intern("%convert", 8), list2(expand(CADR(x), env, fn), quoted(a))));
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
    bad(E_FORM);
    return NIL;
}

/* (+ a b c ...): two and two; but if there is more to do for the third or a later one, all are evaluated first */
static val sum(int k, val l, val fn)
{
    val v, x, vars = NIL;

    for (v = CDDR(l); v != NIL && INT(CAR(CAR(v))) <= N_GLO; v = CDR(v)) ;
    if (v != NIL) for (v = l; v != NIL; v = CDR(v)) if (CAR(CAR(v)) != NUM(N_CONST)) {
        x = variable(NIL, fn);
        vars = cons(cons(x, CAR(v)), vars);
        store(v, 0, node(N_LOC, x));
    }
    x = CAR(l);
    for (v = CDR(l); v != NIL; v = CDR(v)) x = node(N_OP, cons(NUM(k), list2(x, CAR(v))));
    return vars == NIL ? x : node(N_LET, cons(reversed(vars), x));
}

/* (with-open-..-file (name file [class]) form ...): the stream is in a variable without a name, too, so that it is closed whatever the program does
 * with its own; and what opens and closes it are the functions themselves */
static val form(char *s) { return intern(s, strlen(s)); }
static val called(char *f, val args) { return cons(form("funcall"), cons(list2(form("quote"), fetch(form(f), S_FUN)), args)); }
static val withfile(val x, int k)
{
    static char *open[] = { "open-input-file", "open-output-file", "open-io-file" };
    val s = symbol(), b = CADR(x), l;

    if (length(b) < 2 || length(b) > 3) bad(E_BINDING);
    if (!ISSYM(CAR(b))) error(E_SYMBOL, CAR(b));
    l = list3(form("unwind-protect"), cons(form("progn"), CDDR(x)), called("close", cons(s, NIL)));
    l = list3(form("let"), cons(list2(CAR(b), s), NIL), l);
    return list3(form("let"), cons(list2(s, called(open[k], CDR(b))), NIL), l);
}

static val expand(val x, val env, val fn)
{
    val a, b, w;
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
    if (!ISSYM(a)) bad(E_FORMNAME);
    w = fetch(a, S_WHAT);
    if (now.funs != NIL && w >> 8 != T_SPECIAL && (b = assq(a, now.funs)) != NIL) {
        if (CAR(CDR(b)) == T) { b = CDDR(b); now.next = 1; return expand(cons(CAR(b), cons(CDR(b), CDR(x))), env, fn); }     /* call-next-method */
        b = node(N_LOC, inside(CDR(b), fn));
        return node(N_CALLF, cons(b, args(CDR(x), env, fn)));
    }
    if (w >> 8 == T_SPECIAL) return special(w & 255, x, env, fn);
    if (w >> 8 == T_MACRO) {
        return expand(macro(x), env, fn);
    }
    if (w >> 8 == T_PRIM) {
        k = fetch(a, S_PLACE); n = length(CDR(x));
        if (k == P_FUNCALL && n) { w = args(CDR(x), env, fn); return node(N_CALLF, w); }
        if (k == P_LIST && n < 40) return node(N_LIST, args(CDR(x), env, fn));
        if ((k == P_ADD || k == P_MUL) && n > 2) {      /* two and two */
            return sum(k, args(CDR(x), env, fn), fn);
        }
        if (k < sizeof codes && n == (k >= P_ADD && k <= P_MUL ? 2 : prims[k].min + (k == P_AREF || k == P_SETAREF))) return node(N_OP, cons(NUM(k), args(CDR(x), env, fn)));
    }
    return node(N_CALL, cons(a, args(CDR(x), env, fn)));
}

/* ------------------------------------------------------------------ codes */
#define CONSTS 150
byte *code;
static int here = 0;                    /* functions within functions: each begins where the one around it is */
static val *consts;
static int firstconst = 0, nconsts = 0;
static int depth, full;                 /* words on the stack beside the frame; is D one that is needed? */
static byte waits;                      /* a PUSH that may become a part of the next code */

static void put(int b)
{
    if (here == CODES) bad(E_TOOLARGE);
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

    if (n < -128 || n > 127) bad(E_VARS);
    put(n & 255);
}
static void constant(val v)
{
    int k;

    for (k = firstconst; k < nconsts && consts[k] != v; k++) ;
    if (k == nconsts) {
        if (k == CONSTS || k - firstconst == 126) bad(E_TOOLARGE);
        consts[nconsts++] = v;
    }
    put((k - firstconst + 1) * 2);
}
static int hop(int k) { op(k); put2(0); return here - 2; }
static void land(int at) { int n; settle(); n = here - at; code[at] = n >> 8; code[at + 1] = n & 255; }

static void gen(val x, int tail);       /* tail: then the function returns */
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
        gen(CAR(a), 0);
        if (CDR(a) != NIL) { gen(CADR(a), 0); depth--; }
        at = hop(k == P_NULL || k == P_NOT ? O_JTRUE : codes[k]);
    }
    else { gen(x, 0); at = hop(O_JNIL); }
    full = 0;
    return at;
}

static void clear(void)                 /* nothing in D that is needed */
{
    if (full) { waits = 1; depth++; full = 0; }
    settle();
}

static void gencall(val x, int skip)
{
    int n = length(x);

    if (n > 50) bad(E_ARGS);
    for (; x != NIL; x = CDR(x)) gen(CAR(x), 0);
    depth -= n - (skip ? 0 : 1);
}

static int mine;                        /* bytes of arguments of the function */

static int mark(int kind)               /* what it is known by is in D */
{
    settle(); put(O_MARK * 2); put(kind); put2(0);
    depth += MARK; full = 0;
    return here - 2;
}
static void unmark(int k) { op(k); depth -= MARK; }

static val patch(val l) { val v = l; for (; l != NIL; l = CDR(l)) land(INT(CAR(l))); return v; }

static void known(val b)                /* what the mark of a block or tagbody is known by: a pair, as there is no other */
{
    bring(O_NILC); op(O_MKBOX); settle(); op(O_PUSH); depth++; full = 0;
    SETSLOT(PART(b, B_VAR), -depth);
    bring(O_LOC); slot(PART(b, B_VAR));
}

/* where the marks of the blocks and tagbodies are that we are in: the depths. (Out of what else has a mark no jump goes) */
static val marked = NIL;
#define MARKED(to) (marked != NIL && INT(CAR(marked)) > (to))

/* a jump out of forms; D stays. Then nobody comes here, but all is as if there were a value */
static void away(int to, int k)
{
    int d = depth;
    val was = marked;

    for (; MARKED(to); marked = CDR(marked)) { drop(depth - INT(CAR(marked))); unmark(O_UNMARK); }
    drop(depth - to);
    op(k);
    depth = d; marked = was;
}

static void gentags(val b, val l)
{
    val x, m = PART(b, B_MARKED), t;
    int at = 0, end, k;

    clear();
    if (m != NIL) { known(b); at = mark(M_EXIT); marked = cons(NUM(depth), marked); }
    SETPART(b, B_DEPTH, NUM(depth));
    for (x = l; x != NIL; x = CDR(x)) {
        t = CAR(x);
        if (CAR(t) == NIL) {            /* a tag */
            t = CDR(t);
            settle();
            patch(PART(t, T_JUMPS));
            SETPART(t, T_AT, NUM(here));
        }
        else { gen(t, 0); full = 0; }
    }
    if (m == NIL) { bring(O_NILC); return; }
    end = hop(O_JUMP);
    land(at);                           /* an exit came: the tag's number is in D */
    for (x = l; x != NIL; x = CDR(x)) if (CAR(CAR(x)) == NIL) {
        t = CDR(CAR(x));
        put(O_PUSH * 2); put(O_PUSH * 2); put(O_NUMB * 2); put2(PART(t, T_NUMBER));
        k = hop(O_JNEQ);
        put(O_DROP * 2); put(2);
        put(O_LOOP * 2); put2(INT(PART(t, T_AT)) - here);
        land(k);
        put(O_POP * 2);
    }
    land(end);
    marked = CDR(marked);
    unmark(O_UNMARK); bring(O_NILC); drop(1);
}

static void gen(val x, int tail)
{
    int what = INT(CAR(x)), a, b, n, d;
    val v, l;

    DEEP()
    x = CDR(x);
    switch (what) {
    case N_CONST: genconst(x); break;
    case N_LOC: bring(isboxed(x) ? O_LBOX : O_LOC); slot(x); break;
    case N_GLO: bring(O_GLO); constant(x); break;
    case N_SETL: gen(CDR(x), 0); op(isboxed(CAR(x)) ? O_SETBOX : O_SETLOC); slot(CAR(x)); break;
    case N_SETG: gen(CDR(x), 0); op(O_SETGLO); constant(CAR(x)); break;
    case N_IF:
        a = test(CAR(x)); d = depth;
        gen(CADR(x), tail); b = hop(O_JUMP);
        land(a); depth = d; full = 0;
        gen(CDDR(x), tail); land(b);
        break;
    case N_OR: gen(CAR(x), 0); a = hop(O_JTRUE); full = 0; gen(CDR(x), tail); land(a); break;
    case N_SEQ:
        for (; x != NIL; x = CDR(x)) {
            if (CDR(x) != NIL && CAR(CAR(x)) == NUM(N_CONST)) continue;
            if (CDR(x) != NIL) clear();
            gen(CAR(x), tail && CDR(x) == NIL);
            if (CDR(x) != NIL) full = 0;
        }
        break;
    case N_LET:
        n = 0;
        for (l = CAR(x); l != NIL; l = CDR(l), n++) {
            gen(CDR(CAR(l)), 0);
            if (isboxed(CAR(CAR(l)))) op(O_MKBOX);
            settle(); op(O_PUSH); depth++; full = 0;
            SETSLOT(CAR(CAR(l)), -depth);
        }
        gen(CDR(x), tail);
        drop(n);
        break;
    case N_WHILE:
        clear(); a = here;
        b = test(CAR(x));
        gen(CDR(x), 0); full = 0;
        op(O_LOOP); put2(a - here);
        land(b); bring(O_NILC);
        break;
    case N_LAMBDA: genfunction(x, NIL); break;
    case N_CALL:
        v = CAR(x); x = CDR(x);
        tail = tail && fetch(v, S_WHAT) >> 8 != T_PRIM;
        if (x == NIL) { bring(tail ? O_TCALL0 : O_CALL0); if (tail) put(mine); constant(v); break; }    /* (a PUSH that waits comes before it) */
        n = length(x); gencall(x, 0);
        op(tail ? O_TCALL : O_CALL); if (tail) put(mine); constant(v); put(n);
        break;
    case N_CALLF:
        n = length(x) - 1; gencall(x, 0);
        op(tail ? O_TCALLF : O_CALLF); if (tail) put(mine); put(n);
        depth++; drop(1);
        break;
    case N_OP:
        what = INT(CAR(x)); x = CDR(x);
        a = codes[what];
        if (a == O_ADD || a == O_SUB) {
            v = CADR(x);
            if (CAR(v) == NUM(N_CONST) && ISNUM(CDR(v)) && CDR(v) != NUM(-16384)) {
                gen(CAR(x), 0); op(O_ADDK); n = 2 * INT(CDR(v)); put2(a == O_ADD ? n : -n);
                break;
            }
        }
        if (a >= O_ADD) {
            gen(CAR(x), 0);
            while ((x = CDR(x)) != NIL) { gen(CAR(x), 0); depth--; }
            op(a);
            break;
        }
        a = test(node(N_OP, cons(NUM(what), x))); d = depth;
        genconst(T); b = hop(O_JUMP);
        land(a); depth = d; full = 0; genconst(NIL); land(b);
        break;
    case N_LIST:
        for (n = 0; x != NIL; x = CDR(x), n++) gen(CAR(x), 0);
        genconst(NIL);
        for (; n; n--) { op(O_CONS); depth--; }
        break;
    case N_BLOCK:
        clear();
        v = CAR(x); a = 0; l = PART(v, B_MARKED);
        if (l != NIL) { known(v); a = mark(M_EXIT); marked = cons(NUM(depth), marked); tail = 0; }
        SETPART(v, B_DEPTH, NUM(depth)); SETPART(v, B_TAIL, NUM(tail));
        gen(CDR(x), tail);
        patch(PART(v, B_JUMPS));
        if (l != NIL) { land(a); marked = CDR(marked); unmark(O_UNMARK); drop(1); }
        break;
    case N_LEAVE:
        v = CAR(x);
        clear();
        gen(CDR(x), INT(PART(v, B_TAIL)) && !MARKED(INT(PART(v, B_DEPTH))));
        away(INT(PART(v, B_DEPTH)), O_JUMP); put2(0);
        SETPART(v, B_JUMPS, cons(NUM(here - 2), PART(v, B_JUMPS)));
        break;
    case N_TAGS: gentags(CAR(x), CDR(x)); break;
    case N_GO:
        clear();
        n = INT(PART(PART(x, T_BODY), B_DEPTH));
        if (PART(x, T_AT) != NIL) { away(n, O_LOOP); put2(INT(PART(x, T_AT)) - here); }
        else { away(n, O_JUMP); put2(0); SETPART(x, T_JUMPS, cons(NUM(here - 2), PART(x, T_JUMPS))); }
        full = 1;
        break;
    case N_EXIT:
        gen(CADR(x), 0); gen(CDDR(x), 0);
        op(O_EXIT); put(INT(CAR(x))); depth--;
        break;
    case N_CATCH:
        clear();
        gen(CAR(x), 0); a = mark(M_EXIT);
        gen(CDR(x), 0); land(a); unmark(O_UNMARK);
        break;
    case N_PROTECT:
        clear();
        bring(O_NILC); a = mark(M_PROTECT);
        gen(CAR(x), 0); unmark(O_UNMARK);
        settle(); op(O_PUSH); op(O_NILC); op(O_PUSH); depth += 2; full = 0;
        land(a);
        gen(CDR(x), 0); full = 0;
        op(O_GOON); depth -= 2; full = 1;
        break;
    case N_DYNLET:
        clear();
        n = length(CAR(x));
        if (n == 1) { l = CAR(CAR(x)); gen(CDR(l), 0); op(O_BIND); constant(CAR(l)); depth += MARK; full = 0; }
        else {
            for (l = CAR(x); l != NIL; l = CDR(l)) { gen(CDR(CAR(l)), 0); settle(); op(O_PUSH); depth++; full = 0; }
            for (l = CAR(x), a = depth - n + 1; l != NIL; l = CDR(l), a++) {
                op(O_LOC); if (a > 64) bad(E_VARS); put(-2 * a & 255);
                op(O_BIND); constant(CAR(CAR(l))); depth += MARK;
            }
        }
        gen(CDR(x), 0);
        for (a = n; a; a--) unmark(O_UNBIND);
        if (n > 1) drop(n);
        break;
    case N_STEPS:                       /* all values, then they are assigned */
        clear();
        for (l = x; l != NIL; l = CDR(l)) gen(CDR(CAR(l)), 0);
        for (l = reversed(x); l != NIL; l = CDR(l)) {
            op(isboxed(CAR(CAR(l))) ? O_SETBOX : O_SETLOC); slot(CAR(CAR(l)));
            if (CDR(l) != NIL) { op(O_POP); depth--; }
        }
        break;
    }
}

/* function f: its code is made, and here the codes that make a value of it */
static void genfunction(val f, val name)
{
    int start, first = firstconst, n = F_COUNT(f) & 127, k, d, w, size, fl;
    val l, v, c, marks1;

    clear();
    start = here; d = depth;
    firstconst = nconsts; full = 0;
    k = 0;
    for (l = F_VARS(f); l != NIL; l = CDR(l), k++) SETSLOT(CAR(l), FRAME + n - 1 - k);
    k = 0;
    for (l = F_TAKES(f); l != NIL; l = CDR(l)) SETSLOT(CDR(CAR(l)), -++k);
    depth = k;
    for (l = F_VARS(f); l != NIL; l = CDR(l)) if (isboxed(CAR(l))) { op(O_LOC); slot(CAR(l)); op(O_MKBOX); op(O_SETLOC); slot(CAR(l)); }
    full = 0;
    fl = mine; mine = 2 * n;
    marks1 = marked; marked = NIL;
    gen(F_BODY(f), 1);
    marked = marks1;
    op(O_RET); put(2 * n);
    w = 2 * (nconsts - firstconst + 1); size = here - start;
    c = bigobject(T_CODE, F_COUNT(f), name, w + size);
    k = fetch(c, O_BLOCK) >> 8; v = fetch(c, O_PLACE);
    putval(k, v, w);
    for (n = firstconst; n < nconsts; n++) putval(k, v + 2 * (n - firstconst + 1), consts[n]);
    putbig(k, v + w, code + start, size);
    here = start; nconsts = firstconst; firstconst = first; depth = d; full = 0; mine = fl;
    if (F_TAKES(f) == NIL) { genconst(c); return; }
    k = 0;
    for (l = F_TAKES(f); l != NIL; l = CDR(l), k++) { bring(O_LOC); slot(CAR(CAR(l))); }
    genconst(c);
    op(O_MKCLO); put(k); depth -= k;
}

val compiled(val form)                  /* its codes: a function without arguments */
{
    val f, x;
    struct scope was;

    was = now;
    now.blocks = now.tags = now.funs = NIL; now.urgent = 1;
    f = CDR(lambda(NIL, cons(form, NIL), NIL, NIL, NIL));
    /* Only what comes now makes code, and it calls no Lisp; so none is being made for others */
    here = 0; firstconst = nconsts = 1;         /* (0: genconst's own) */
    full = 0; depth = 0; waits = 0; marked = NIL;
    genfunction(f, NIL);
    x = consts[firstconst];
    now = was; now.urgent = 0;
    closecorner();
    return x;
}

val eval(val form) { val x = compiled(form); idle = 1; return apply(x, 0); }

/* the value of text n, a form */
val written(int n)
{
    struct input new;
    char buf[SOURCE];
    val v;

    new.old = in; in = &new;
    new.f = 0; new.s = NIL; *new.buf = 0;
    text(n, buf); new.at = buf;
    v = readform();
    in = new.old;
    return eval(v);
}

val load(FILE *f, int prompt)
{
    val v = NIL;
    struct input new;

    new.old = in; in = &new;
    new.f = f; new.s = NIL; new.at = new.buf; *new.buf = 0;
    if (!prompt && iscompiled(f)) {     /* v: the symbols without names. It is on the stack, as nobody looks for it here */
        for (push(NIL); ; ) {
            now.urgent = 1;
            v = nextcompiled(f, g.sp);
            if (v == NIL) { g.sp++; now.urgent = 0; in = new.old; return T; }
            now.urgent = 0; closecorner(); idle = 1;
            apply(v, 0);
        }
    }
    for (;;) {
        if (prompt) { screen(); outs("> "); shown(); }
        now.urgent = 1;
        v = readform();
        if (prompt) typed();
        if (v == eof) { in = new.old; return T; }
        v = eval(v);
        if (prompt) { screen(); print(v, 1); outc('\n'); outend(); }
    }
}

void initcompile(int step)
{
    int k;
    char buf[TEXT];

    if (step == 0) {
    code = room(CODES); consts = room(CONSTS * sizeof(val)); memset(consts, 0, CONSTS * sizeof(val));
    roots(named, NAMED); roots(consts, CONSTS); roots(&formerror, 1); roots(&dynamics, 1); roots(&constants, 1); roots(&marked, 1);
    roots(&now.blocks, 3);
    }
    if (step != 1) return;
    for (k = 0; k < NAMED; k++) named[k] = intern(names[k], strlen(names[k]));
    for (k = 0; k < FORMS; k++) { text(TX_FORM + k, buf); store(intern(buf, strlen(buf)), S_WHAT, T_SPECIAL << 8 | k); }
}
void forget(void) { marked = NIL; here = firstconst = nconsts = depth = full = 0; waits = 0; now.blocks = now.tags = now.funs = NIL; }
void constantly(val s) { constants = cons(cons(s, T), constants); }
val original(val v)
{
    val l;

    for (l = dynamics; l != NIL; l = CDR(l)) if (CDR(CAR(l)) == v) return CAR(CAR(l));
    return v;
}
