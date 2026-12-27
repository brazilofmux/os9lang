/* Classes, instances and generic functions.
 * A class is a small integer, if it is one of texts.h, or its object (T_CLASS), whose O_MORE is (slots precedence-list . name); a slot is
 * (name initargs . initform), and the last is nil, (value), or a function. The small thing: 1, + 2 if it is abstract.
 * An instance (T_INST) has (class . values), in the order of the slots. A condition's first three are those of run.c: in a class below one of them
 * these slots have numbers for names.
 * A generic function (T_GENERIC): the small thing is how many arguments, + REST; O_MORE is (cache depth combination name . methods). depth: so
 * many arguments decide. In the cache: ((methods to call) . the classes of these arguments). A method: (function next qualifier . classes), where next
 * is nil, or, if it wants to know its next method, how many arguments it has; then it gets one more: ((methods to call after it) . all arguments).
 * Methods to call begin with those :around; then, if there are any :before or :after, (nil befores . afters); then the primary ones.
 * T_SLOT is the function of a method that defclass makes: what it does, and the slot's name */
#include "lisp.h"

#define CADR(v) CAR(CDR(v))
#define CDDR(v) CDR(CDR(v))
#define USER(k) ((unsigned)(k) >= CLASSES)
#define VALUE(k) (USER(k) ? (val)(k) : NUM(k))
#define NUMBER(v) (ISNUM(v) ? INT(v) : (int)(v))
#define SLOTSOF(c) CAR(fetch(c, O_MORE))
#define PRECEDENCE(c) CADR(fetch(c, O_MORE))
#define NAMEOF(c) CDDR(fetch(c, O_MORE))
#define CACHE(f) CAR(fetch(f, O_MORE))
enum { READER, WRITER, BOUNDP, ACCESSOR };
enum { PRIMARY, BEFORE, AFTER, AROUND };

static val initializing, reporting;     /* the two generic functions that we call */

static val reversed(val l) { val r = NIL; for (; l != NIL; l = CDR(l)) r = cons(CAR(l), r); return r; }
static val append1(val l, val x)        /* x at the end of l, that is changed */
{
    val v = cons(x, NIL), p;

    if (l == NIL) return v;
    for (p = l; CDR(p) != NIL; p = CDR(p)) ;
    store(p, 1, v);
    return l;
}
static int among(val x, val l) { for (; l != NIL; l = CDR(l)) if (CAR(l) == x) return 1; return 0; }

/* ------------------------------------------------------------------ classes */
static int above(int k, int from)       /* the next in the precedence list of the built-in class `from` */
{
    char buf[TEXT];

    return from == C_NULL && k == C_SYMBOL ? C_LIST : text(TX_CLASS + k, buf) >> 8;
}
static int rank(val c, val s)           /* where s is in the precedence list of c; -1: it is not there */
{
    int n = 0, k, from;
    val l;

    if (c == s) return 0;
    if (!ISNUM(c)) {
        for (l = PRECEDENCE(c); l != NIL; l = CDR(l), n++) if (CAR(l) == s) return n;
        return -1;
    }
    if (!ISNUM(s)) return -1;
    for (k = from = INT(c); k != C_OBJECT; ) { k = above(k, from); n++; if (NUM(k) == s) return n; }
    return -1;
}
int below(int a, int b) { return rank(VALUE(a), VALUE(b)) >= 0; }       /* is class a class b, or below it? */
int builtinof(int k)                    /* the built-in class that k is, or is made from */
{
    val l;

    if (!USER(k)) return k;
    for (l = PRECEDENCE(k); !ISNUM(CAR(l)); l = CDR(l)) ;
    return INT(CAR(l));
}
val classname(val c) { return NAMEOF(c); }
val classvalue(int k) { return VALUE(k); }
int classnumber(val v) { return NUMBER(v); }
int issystem(val f) { return CAR(CDDR(fetch(f, O_MORE))) == NUM(0); }

static val classargument(val s)         /* the class with this name, as a value of it is kept */
{
    val c = classnamed(s);

    if (c == NIL) error(E_NOCLASS, s);
    return VALUE(theclass(c));
}

/* the slot's description joins l: what is said nearer to the class comes later, and counts */
static val merged(val l, val d)
{
    val p, old, a, new;

    for (p = l; p != NIL && CAR(CAR(p)) != CAR(d); p = CDR(p)) ;
    if (p == NIL) return append1(l, d);
    if (ISNUM(CAR(d))) return l;
    old = CDR(CAR(p)); d = CDR(d);
    a = CAR(old);
    for (new = CAR(d); new != NIL; new = CDR(new)) if (!among(CAR(new), a)) a = cons(CAR(new), a);
    store(p, 0, cons(CAR(CAR(p)), cons(a, CDR(d) != NIL ? CDR(d) : CDR(old))));
    return l;
}

static val generic(val s, int arity, val comb)
{
    val f = object(T_GENERIC, arity, cons(NIL, cons(NUM(0), cons(comb, cons(s, NIL)))));

    setfun(s, f);
    return f;
}
static val thegeneric(val s)            /* the generic function with this name, or UNBOUND */
{
    val f = fetch(s, S_FUN);

    if (f == UNBOUND) return f;
    if (ISTYPE(f, T_PRIM)) error(E_BUILTIN, s);
    if (!ISTYPE(f, T_GENERIC)) error(E_NOTGENERIC, s);
    return f;
}
static void addmethod(val f, int qualifier, val next, val classes, val fun)
{
    val more = fetch(f, O_MORE), l, a, b, m, comb = CDDR(more);
    int n, d;

    if (qualifier && CAR(comb) == NIL) error(E_QUALIFIER, UNBOUND);
    m = cons(fun, cons(next, cons(NUM(qualifier), classes)));
    for (l = CDDR(comb); l != NIL; l = CDR(l)) {
        a = CDDR(CAR(l));
        if (CAR(a) != NUM(qualifier)) continue;
        for (a = CDR(a), b = classes; a != NIL && CAR(a) == CAR(b); a = CDR(a), b = CDR(b)) ;
        if (a != NIL) continue;
        if (ISTYPE(CAR(CAR(l)), T_PRIM)) error(E_BUILTIN, CADR(comb));
        store(l, 0, m);                 /* the same again: the new one is meant */
        break;
    }
    if (l == NIL) store(CDR(comb), 1, cons(m, CDDR(comb)));
    for (n = d = 0; classes != NIL; classes = CDR(classes)) { n++; if (CAR(classes) != NUM(C_OBJECT)) d = n; }
    if (d > INT(CADR(more))) store(CDR(more), 0, NUM(d));
    store(more, 0, NIL);
}

/* (%defclass name (above ...) abstract {(slot (initarg) (what . function) ...) initform}*) */
val p_defclass(int n)
{
    val name = ARG(0), v, l, list, sups = NIL, o, d, s, c, a;
    int k, i, w, std = ARG(1) == NIL;
    char buf[TEXT];

    v = classnamed(name);
    if (v != NIL && !USER(theclass(v))) error(E_OLDCLASS, name);
    v = object(T_CLASS, ARG(2) == NIL ? 1 : 3, NIL);
    list = cons(v, NIL);
    for (l = ARG(1); l != NIL; l = CDR(l)) {
        o = classargument(CAR(l));
        if (ISNUM(o) && o != NUM(C_STDOBJECT) && !below(INT(o), C_SERIOUS)) error(E_ABOVE, CAR(l));
        sups = cons(o, sups);
        if (!ISNUM(o)) c = PRECEDENCE(o);
        else for (c = NIL, k = i = INT(o); k != C_OBJECT; k = above(k, i)) c = append1(c, NUM(k));
        for (; c != NIL; c = CDR(c)) {
            if (CAR(c) == NUM(C_STDOBJECT)) { std = 1; continue; }
            if (CAR(c) == NUM(C_OBJECT)) continue;
            if (among(CAR(c), list)) error(E_COMMON, name);
            append1(list, CAR(c));
        }
    }
    if (std) append1(list, NUM(C_STDOBJECT));
    append1(list, NUM(C_OBJECT));
    store(v, O_MORE, cons(NIL, cons(list, name)));
    s = NIL;
    if (among(NUM(C_SERIOUS), list)) {
        for (i = 2; i >= 0; i--) {
            for (a = NIL, k = 0; k < SLOTS && i < 2; k++) {
                w = text(TX_SLOT + k, buf);
                if ((w & 1) == i && below(v, w >> 8)) a = cons(intern(buf, strlen(buf)), a);
            }
            s = cons(cons(NUM(i), cons(a, i == 2 ? cons(NIL, NIL) : NIL)), s);
        }
    }
    for (l = sups; l != NIL; l = CDR(l)) if (!ISNUM(CAR(l))) for (c = SLOTSOF(CAR(l)); c != NIL; c = CDR(c)) s = merged(s, CAR(c));
    for (k = 3; k < n; k += 2) {
        d = ARG(k);
        s = merged(s, cons(CAR(d), cons(CADR(d), ARG(k + 1))));
    }
    store(fetch(v, O_MORE), 0, s);
    for (k = 3; k < n; k += 2) {
        d = ARG(k);
        for (l = CDDR(d); l != NIL; l = CDR(l)) {
            i = INT(CAR(CAR(l)));
            o = CDR(CAR(l));
            c = thegeneric(o);
            if (c == UNBOUND) c = generic(o, i == WRITER ? 2 : 1, T);
            else if ((fetch(c, O_WHAT) & 255) != (i == WRITER ? 2 : 1)) error(E_CONGRUENT, o);
            a = cons(v, NIL);
            if (i == WRITER) a = cons(NUM(C_OBJECT), a);
            addmethod(c, PRIMARY, NIL, a, object(T_SLOT, i, CAR(d)));
        }
    }
    nameclass(name, v);
    return name;
}

/* ------------------------------------------------------------------ instances */
/* (create class name value ...): the values wait until initialize-object */
val p_create(int n)
{
    int k = theclass(ARG(0)), i;
    val c = ARG(0), v, l = NIL, s;

    if (USER(k) ? fetch(c, O_WHAT) & 2 : !below(k, C_SERIOUS)) error(E_CREATE, c);
    if (!(n & 1)) error(E_NOVALUE, ARG(n - 1));
    if (USER(k)) {
        for (s = SLOTSOF(c); s != NIL; s = CDR(s)) l = cons(UNBOUND, l);
        v = object(T_INST, 0, cons(c, l));
    }
    else v = condition(k, 0, UNBOUND, UNBOUND);
    for (l = NIL, i = n - 1; i > 0; i--) l = cons(ARG(i), l);
    g.sp += n;
    push(v); push(l);
    return passon(initializing, 2);
}
static val given(val l, val name)       /* the pair with the value after that name, or nil */
{
    for (; ISPAIR(l) && ISPAIR(CDR(l)); l = CDDR(l)) if (CAR(l) == name) return CDR(l);
    return NIL;
}
/* initialize-object as it is without methods of others */
val p_init(int n)
{
    val v = ARG(0), args = ARG(1), l, s, d, a, x, wait = NIL;
    int k, i, w;
    char buf[TEXT];

    l = fetch(v, O_MORE);
    if (ISNUM(CAR(l))) {
        k = INT(CAR(l));
        for (i = 0; i < SLOTS; i++) {
            w = text(TX_SLOT + i, buf);
            if (!below(k, w >> 8)) continue;
            x = given(args, intern(buf, strlen(buf)));
            if (x != NIL) store(w & 1 ? CDDR(l) : CDR(l), 0, CAR(x));
        }
        return v;
    }
    s = SLOTSOF(CAR(l));
    for (l = CDR(l); s != NIL; s = CDR(s), l = CDR(l)) {
        if (CAR(l) != UNBOUND) continue;
        d = CDR(CAR(s));
        for (x = NIL, a = CAR(d); a != NIL && x == NIL; a = CDR(a)) x = given(args, CAR(a));
        d = CDR(d);
        if (x == NIL && ISPAIR(d)) x = d;
        if (x != NIL) store(l, 0, CAR(x));
        else if (d != NIL) wait = cons(cons(l, d), wait);
    }
    if (wait == NIL) return v;
    wait = reversed(wait);
    g.sp += n;
    push(v); push(wait);
    return passon(inlisp(L_INITS), 2);
}

/* a method that defclass made: f with the arguments on the stack */
val slotfunction(val f, int n)
{
    int k = fetch(f, O_WHAT) & 255;
    val l = slotof(*g.sp, fetch(f, O_MORE)), v;

    if (l == NIL) error(E_OFCLASS, *g.sp);
    if (k == WRITER) { store(l, 0, v = ARG(0)); return v; }
    v = CAR(l);
    if (k == BOUNDP) return TRUTH(v != UNBOUND);
    if (v == UNBOUND) error(E_NOSLOT, fetch(f, O_MORE));
    return v;
}

/* ------------------------------------------------------------------ calls */
#define CLASSVALUE(v) (ISTYPE(v, T_INST) ? CAR(fetch(v, O_MORE)) : NUM(classof(v)))

/* does method a come before b, for arguments of these classes? */
static int nearer(val a, val b, val classes)
{
    int i, j;

    for (a = CDR(CDDR(a)), b = CDR(CDDR(b)); classes != NIL; a = CDR(a), b = CDR(b), classes = CDR(classes)) if (CAR(a) != CAR(b)) {
        i = rank(CAR(classes), CAR(a)); j = rank(CAR(classes), CAR(b));
        return i < j;
    }
    return 0;
}

/* the methods to call for the n arguments on the stack */
static val effective(val f, int n)
{
    val more = fetch(f, O_MORE), l, k, e, classes, m, fit = NIL, before = NIL, after = NIL, last;
    int i, want = fetch(f, O_WHAT) & 255;

    if (want & REST ? n < (want & 127) : n != want) error(E_WRONGN, f);
    for (l = CAR(more); l != NIL; l = CDR(l)) {
        e = CAR(l);
        for (i = 0, k = CDR(e); k != NIL && CAR(k) == CLASSVALUE(ARG(i)); k = CDR(k)) i++;
        if (k == NIL) return CAR(e);
    }
    classes = NIL;
    for (i = INT(CADR(more)) - 1; i >= 0; i--) classes = cons(CLASSVALUE(ARG(i)), classes);
    for (l = CDDR(CDDR(more)); l != NIL; l = CDR(l)) {
        m = CAR(l);
        for (k = classes, e = CDR(CDDR(m)); k != NIL && rank(CAR(k), CAR(e)) >= 0; k = CDR(k)) e = CDR(e);
        if (k != NIL) continue;
        for (last = NIL, k = fit; k != NIL && nearer(CAR(k), m, classes) == 0; k = CDR(k)) last = k;   /* the farthest first */
        k = cons(m, k);
        if (last == NIL) fit = k; else store(last, 1, k);
    }
    for (e = NIL, l = fit; l != NIL; l = CDR(l)) {
        m = CAR(l);
        switch (INT(CAR(CDDR(m)))) {
        case PRIMARY: e = cons(m, e); break;
        case BEFORE: before = cons(cons(m, NIL), before); break;
        case AFTER: after = cons(cons(m, NIL), after); break;
        }
    }
    if (e == NIL) error(E_NOMETHOD, f);
    if (before != NIL || after != NIL) e = cons(cons(NIL, cons(before, reversed(after))), e);
    for (l = fit; l != NIL; l = CDR(l)) if (CAR(CDDR(CAR(l))) == NUM(AROUND)) e = cons(CAR(l), e);
    store(more, 0, cons(cons(e, classes), CAR(more)));
    return e;
}

/* g.acc is to be called with g.n arguments: the first of the methods e, for the n arguments on the stack */
static void invoke(val e, int n)
{
    val m = CAR(e), l = NIL, r = NIL;
    int k;

    if (CAR(m) != NIL && CADR(m) == NIL) { g.acc = CAR(m); g.n = n; return; }
    for (k = n - 1; k >= 0; k--) l = cons(ARG(k), l);
    if (CAR(m) == NIL) {
        g.sp += n;
        push(e); push(l);
        g.acc = inlisp(L_COMBINED); g.n = 2;
        return;
    }
    l = cons(CDR(e), l);
    k = INT(CADR(m));
    if (k & REST) {
        for (; n > (k & 127); n--) { r = cons(*g.sp, r); g.sp++; }
        push(r); n++;
    }
    push(l);
    g.acc = CAR(m); g.n = n + 1;
}
void callgeneric(val f, int n) { invoke(effective(f, n), n); }

static val methods(val e, val l, int n) /* instead of the primitive with its n arguments: methods e with the arguments l */
{
    int k = 0;

    g.sp += n;
    for (; l != NIL; l = CDR(l), k++) push(CAR(l));
    invoke(e, k);
    return passon(g.acc, g.n);
}
val p_methods(int n) { return methods(ARG(0), ARG(1), n); }
val p_callnext(int n)
{
    val x = ARG(0);

    if (CAR(x) == NIL) error(E_NONEXT, UNBOUND);
    return methods(CAR(x), CDR(x), n);
}
val p_nextp(int n) { return TRUTH(CAR(ARG(0)) != NIL); }

val p_defgeneric(int n)                 /* (%defgeneric name arguments combination) */
{
    val f = fetch(ARG(0), S_FUN);

    if (f != UNBOUND && (ISTYPE(f, T_PRIM) || (ISTYPE(f, T_GENERIC) && issystem(f)))) error(E_BUILTIN, ARG(0));
    generic(ARG(0), INT(ARG(1)), ARG(2));
    return ARG(0);
}
val p_defmethod(int n)                  /* (%defmethod name (qualifier arguments next . classes' names) function) */
{
    val s = ARG(0), d = ARG(1), f = thegeneric(s), l, classes = NIL;

    if (f == UNBOUND) error(E_NOFUN, s);
    if ((fetch(f, O_WHAT) & 255) != INT(CADR(d))) error(E_CONGRUENT, s);
    for (l = CDR(CDDR(d)); l != NIL; l = CDR(l)) classes = append1(classes, ISNUM(CAR(l)) ? CAR(l) : classargument(CAR(l)));
    if (TYPE(ARG(2)) == T_CODE && fetch(ARG(2), O_MORE) == NIL) store(ARG(2), O_MORE, s);
    addmethod(f, INT(CAR(d)), CAR(CDDR(d)), classes, ARG(2));
    return s;
}
val p_genericp(int n) { return TRUTH(below(classof(ARG(0)), C_GENERIC)); }

/* what a condition of a class that is not built in says */
void reportuser(val c) { push(c); push(p_stdout(0)); apply(reporting, 2); }

static val oursystem(char *name, int k, val f)
{
    val v = generic(intern(name, strlen(name)), 2, NUM(0)), o = cons(NUM(C_OBJECT), NIL);

    addmethod(v, PRIMARY, NIL, cons(NUM(k), o), f);
    return v;
}
void initobjects(int step)
{
    val f;

    if (step == 0) { roots(&initializing, 1); roots(&reporting, 1); }
    if (step != 1) return;
    f = fetch(intern("%init", 5), S_FUN);
    initializing = oursystem("initialize-object", C_STDOBJECT, f);
    addmethod(initializing, PRIMARY, NIL, cons(NUM(C_SERIOUS), cons(NUM(C_OBJECT), NIL)), f);
    reporting = oursystem("report-condition", C_SERIOUS, fetch(intern("%report", 7), S_FUN));
}
