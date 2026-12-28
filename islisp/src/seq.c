/* Characters, strings, vectors, arrays and the functions of sequences.
 * A character is a value itself: that of a place inside of one of the first symbols, where no symbol begins.
 * T_STR: the characters in a block, how many in O_MORE. T_VEC: words in a block, how many in O_MORE, up to VECMAX of them.
 * T_ARRAY: O_MORE is (dimensions . elements): all that is no vector, and vectors that are longer. The elements are a T_VEC, or, if the small
 * thing is 1, a T_VEC of T_VECs, each with PART of them */
#include "lisp.h"

#define VECMAX 4094
#define STRMAX 8188
#define PART 2044
#define BLK(v) (fetch(v, O_BLOCK) >> 8)
#define AT(v) fetch(v, O_PLACE)
#define CHUNK 64

static val character(val v) { if (!ISCHAR(v)) error(E_CHAR, v); return v; }
static val str(val v) { if (!ISTYPE(v, T_STR)) error(E_STRING, v); return v; }
static int strlength(val v) { return INT(fetch(v, O_MORE)); }
static val list(val v) { if (v != NIL && !ISPAIR(v)) error(E_LIST, v); return v; }

/* a number that says how many, or which one; what is larger than all that there can be is 60,000 */
static unsigned natural(val v)
{
    if (!integral(v)) error(E_INTEGER, v);
    if (ISNUM(v)) { if (INT(v) < 0) error(E_NEGATIVE, v); return INT(v); }
    if (arith(O_JNLT, v, NUM(0)) == T) error(E_NEGATIVE, v);
    return arith(O_JNLT, v, integer(60000L)) == T ? (unsigned)longof(v) : 60000u;
}

/* ------------------------------------------------------------------ vectors and arrays */
val rawvector(unsigned n) { return bigobject(T_VEC, 0, NUM((int)n), 2 * n); }

static val filled(unsigned n, val x)    /* n of x */
{
    byte buf[CHUNK];
    val v = rawvector(n);
    unsigned k, m, p = AT(v);
    int b = BLK(v);

    for (k = 0; k < CHUNK; k += 2) { buf[k] = x >> 8; buf[k + 1] = x & 255; }
    for (n *= 2; n; n -= m, p += m) { m = n > CHUNK ? CHUNK : n; putbig(b, p, buf, m); }
    return v;
}

static int ndims(val v) { return count(CAR(fetch(v, O_MORE))); }
static unsigned size(val v)             /* of an array: all of its elements */
{
    unsigned n = 1;

    for (v = CAR(fetch(v, O_MORE)); v != NIL; v = CDR(v)) n *= natural(CAR(v));
    return n;
}

val element(val v, unsigned k)          /* of any kind of these; k is right */
{
    byte c;

    if (TYPE(v) == T_STR) { getbig(BLK(v), AT(v) + k, &c, 1); return CHARACTER(c); }
    if (TYPE(v) == T_ARRAY) {
        if (fetch(v, O_WHAT) & 1) { v = element(CDR(fetch(v, O_MORE)), k / PART); k %= PART; }
        else v = CDR(fetch(v, O_MORE));
    }
    return getval(BLK(v), AT(v) + 2 * k);
}
static void setelement(val v, unsigned k, val x)
{
    byte c;

    if (TYPE(v) == T_STR) { c = CODEOF(character(x)); putbig(BLK(v), AT(v) + k, &c, 1); return; }
    if (TYPE(v) == T_ARRAY) {
        if (fetch(v, O_WHAT) & 1) { v = element(CDR(fetch(v, O_MORE)), k / PART); k %= PART; }
        else v = CDR(fetch(v, O_MORE));
    }
    putval(BLK(v), AT(v) + 2 * k, x);
}

/* an array with these dimensions, a list that nobody else has, full of x */
val array(val dims, val x)
{
    val l, v, w;
    unsigned long n = 1;
    unsigned k, left, one;

    for (l = dims; l != NIL; l = CDR(l)) { one = natural(CAR(l)); if (one >= 60000u) error(E_ROOM, UNBOUND); n *= one; if (n > 60000L) n = 60000L; }
    if (n >= 60000L) error(E_ROOM, UNBOUND);
    if (n <= VECMAX) {
        v = filled((unsigned)n, x);
        return dims != NIL && CDR(dims) == NIL ? v : object(T_ARRAY, 0, cons(dims, v));
    }
    left = (unsigned)n;
    v = filled((left + PART - 1) / PART, NIL);
    for (k = 0; left; k++, left -= one) {
        one = left > PART ? PART : left;
        w = filled(one, x);
        putval(BLK(v), AT(v) + 2 * k, w);
    }
    return object(T_ARRAY, 1, cons(dims, v));
}

/* what v is: 0: none of these; 1: a string, 2: a vector, 3: another array */
int arraykind(val v)
{
    if (!ISOBJ(v)) return 0;
    switch (TYPE(v)) {
    case T_STR: return 1;
    case T_VEC: return 2;
    case T_ARRAY: return ndims(v) == 1 ? 2 : 3;
    }
    return 0;
}
unsigned vectorlength(val v) { return TYPE(v) == T_ARRAY ? size(v) : (unsigned)INT(fetch(v, O_MORE)); }

val vectorof(val l)                     /* of a list's elements */
{
    unsigned n = count(l), k;
    val v = n > VECMAX ? array(cons(integer(n), NIL), NIL) : filled(n, NIL);

    for (k = 0; k < n; k++, l = CDR(l)) setelement(v, k, CAR(l));
    return v;
}

/* a literal of an array: x are its parts, n how many dimensions; they go to v, from number at on. The result: where the next one goes */
static unsigned parts(val v, val x, val dims, unsigned at)
{
    unsigned n;

    if (dims == NIL) { setelement(v, at, x); return at + 1; }
    for (n = natural(CAR(dims)); n; n--, x = CDR(x)) {
        if (!ISPAIR(x)) error(E_SHAPE, UNBOUND);
        at = parts(v, CAR(x), CDR(dims), at);
    }
    if (x != NIL) error(E_SHAPE, UNBOUND);
    return at;
}
val arrayof(int n, val x)
{
    val dims = NIL, l = x, last = NIL, v;

    for (; n > 0; n--) {
        if (l != NIL && !ISPAIR(l)) error(E_SHAPE, UNBOUND);
        v = cons(integer(count(l)), NIL);
        if (last == NIL) dims = v; else store(last, 1, v);
        last = v;
        if (l != NIL) l = CAR(l);
    }
    v = array(dims, NIL);
    parts(v, x, dims, 0);
    return v;
}

static val p_arr(val v) { if (!arraykind(v)) error(E_ARRAY, v); return v; }
val p_basicarrayp(int n) { return TRUTH(arraykind(ARG(0))); }
val p_generalarrayp(int n) { return TRUTH(arraykind(ARG(0)) == 3); }
val p_basicvectorp(int n) { n = arraykind(ARG(0)); return TRUTH(n == 1 || n == 2); }
val p_generalvectorp(int n) { return TRUTH(arraykind(ARG(0)) == 2); }
val p_createarray(int n)
{
    val l, dims = NIL, last = NIL, v;

    for (l = list(ARG(0)); l != NIL; l = list(CDR(l))) {
        natural(CAR(l));                /* (it says what is wrong with it) */
        v = cons(CAR(l), NIL);
        if (last == NIL) dims = v; else store(last, 1, v);
        last = v;
    }
    return array(dims, n > 1 ? ARG(1) : NIL);
}
val p_createvector(int n) { natural(ARG(0)); return array(cons(ARG(0), NIL), n > 1 ? ARG(1) : NIL); }
val p_vector(int n)
{
    val v = rawvector(n);
    int k;

    for (k = 0; k < n; k++) putval(BLK(v), AT(v) + 2 * k, ARG(k));
    return v;
}
val p_tovector(int n) { return vectorof(ARG(0)); }     /* for a vector with a comma in it */
/* the array is argument k, and the others after it say which element: its number */
static unsigned which(int n, int k)
{
    val v = p_arr(ARG(k)), l;
    unsigned at = 0, d, i;
    int a = k + 1;

    if (TYPE(v) != T_ARRAY) {
        if (n != a + 1) error(E_INDICES, v);
        at = natural(ARG(a));
        if (at >= vectorlength(v)) error(E_RANGE, ARG(a));
        return at;
    }
    if (ndims(v) != n - a) error(E_INDICES, v);
    for (l = CAR(fetch(v, O_MORE)); l != NIL; l = CDR(l), a++) {
        d = natural(CAR(l)); i = natural(ARG(a));
        if (i >= d) error(E_RANGE, ARG(a));
        at = at * d + i;
    }
    return at;
}
/* the usual case, all at once: a small array and small numbers. 0: it is something else */
#ifdef OS9
struct spot { int b; unsigned p; };
#define spotof(v, at, n, s) (ISOBJ(v) && lm(L_SPOT, v, at, n, s))
#else
struct spot { int b; unsigned p; };
#define spotof(v, at, n, s) 0
#endif
static void general(val v) { if (arraykind(v) < 2) error(E_GENERAL, v); }
val p_aref(int n)
{
    struct spot s;

    if (spotof(ARG(0), &ARG(1), n - 1, &s)) return getval(s.b, s.p);
    return element(ARG(0), which(n, 0));
}
val p_garef(int n) { general(ARG(0)); return p_aref(n); }
val p_setaref(int n)
{
    struct spot s;

    if (spotof(ARG(1), &ARG(2), n - 2, &s)) putval(s.b, s.p, ARG(0));
    else setelement(ARG(1), which(n, 1), ARG(0));
    return ARG(0);
}
val p_setgaref(int n) { general(ARG(1)); return p_setaref(n); }
val p_dimensions(int n)
{
    val v = p_arr(ARG(0)), l, r = NIL;

    if (TYPE(v) != T_ARRAY) return cons(integer(vectorlength(v)), NIL);
    for (l = CAR(fetch(v, O_MORE)); l != NIL; l = CDR(l)) r = cons(CAR(l), r);
    for (l = r, r = NIL; l != NIL; l = CDR(l)) r = cons(CAR(l), r);
    return r;
}

/* ------------------------------------------------------------------ characters and strings */
static int chars(int n) { return CODEOF(character(ARG(0))) - CODEOF(character(ARG(1))); }
val p_characterp(int n) { return TRUTH(ISCHAR(ARG(0))); }
val p_chareq(int n) { return TRUTH(chars(n) == 0); }
val p_charne(int n) { return TRUTH(chars(n) != 0); }
val p_charlt(int n) { return TRUTH(chars(n) < 0); }
val p_chargt(int n) { return TRUTH(chars(n) > 0); }
val p_charle(int n) { return TRUTH(chars(n) <= 0); }
val p_charge(int n) { return TRUTH(chars(n) >= 0); }

static int compared(val a, val b)       /* two strings: less than 0, 0, more */
{
    byte p[CHUNK], q[CHUNK];
    int m = strlength(a), n = strlength(b), k, at, i;

    for (at = 0; at < m && at < n; at += k) {
        k = m < n ? m - at : n - at;
        if (k > CHUNK) k = CHUNK;
        getbig(BLK(a), AT(a) + at, p, k); getbig(BLK(b), AT(b) + at, q, k);
        for (i = 0; i < k; i++) if (p[i] != q[i]) return p[i] - q[i];
    }
    return m - n;
}
static int strings(int n) { return compared(str(ARG(0)), str(ARG(1))); }
val p_streq(int n) { return TRUTH(strings(n) == 0); }
val p_strne(int n) { return TRUTH(strings(n) != 0); }
val p_strlt(int n) { return TRUTH(strings(n) < 0); }
val p_strgt(int n) { return TRUTH(strings(n) > 0); }
val p_strle(int n) { return TRUTH(strings(n) <= 0); }
val p_strge(int n) { return TRUTH(strings(n) >= 0); }

static val newstring(unsigned n) { if (n > STRMAX) error(E_ROOM, UNBOUND); return bigobject(T_STR, 0, NUM((int)n), n); }
val p_createstring(int n)
{
    byte buf[CHUNK];
    unsigned k = natural(ARG(0)), m, p;
    val v;

    memset(buf, n > 1 ? CODEOF(character(ARG(1))) : ' ', CHUNK);
    v = newstring(k);
    for (p = AT(v); k; k -= m, p += m) { m = k > CHUNK ? CHUNK : k; putbig(BLK(v), p, buf, m); }
    return v;
}
/* n characters of a, from `from` on, to place `to` of b */
static void copied(val a, unsigned from, unsigned n, val b, unsigned to)
{
    byte buf[CHUNK];
    unsigned k;

    for (; n; n -= k, from += k, to += k) {
        k = n > CHUNK ? CHUNK : n;
        getbig(BLK(a), AT(a) + from, buf, k); putbig(BLK(b), AT(b) + to, buf, k);
    }
}
val p_stringappend(int n)
{
    unsigned m = 0;
    int k;
    val v;

    for (k = 0; k < n; k++) { m += strlength(str(ARG(k))); if (m > STRMAX) error(E_ROOM, UNBOUND); }
    v = newstring(m);
    for (m = k = 0; k < n; m += strlength(ARG(k)), k++) copied(ARG(k), 0, strlength(ARG(k)), v, m);
    return v;
}
/* where the m characters at s are in v, from `at` on; -1: nowhere */
static int found(byte *s, int m, val v, unsigned at)
{
    byte buf[CHUNK];
    int n = strlength(v), k, i;

    for (; (int)at + m <= n; at += k) {
        k = n - at; if (k > CHUNK) k = CHUNK;
        getbig(BLK(v), AT(v) + at, buf, k);
        if (!m) return at;
        for (i = 0; i < k; i++) if (buf[i] == *s) return at + i;
    }
    return -1;
}
val p_charindex(int n)
{
    byte c = CODEOF(character(ARG(0)));
    unsigned at = n > 2 ? natural(ARG(2)) : 0;
    int k;

    str(ARG(1));
    if (at > strlength(ARG(1))) error(E_RANGE, ARG(2));
    k = found(&c, 1, ARG(1), at);
    return k < 0 ? NIL : NUM(k);
}
val p_stringindex(int n)
{
    byte c, p[CHUNK], q[CHUNK];
    val a = str(ARG(0)), b = str(ARG(1));
    unsigned at = n > 2 ? natural(ARG(2)) : 0;
    int m = strlength(a), l = strlength(b), k, i;

    if (at > l) error(E_RANGE, ARG(2));
    if (!m) return NUM((int)at);
    getbig(BLK(a), AT(a), &c, 1);
    for (;; at++) {
        k = found(&c, 1, b, at);
        if (k < 0 || k + m > l) return NIL;
        at = k;
        for (i = 0; i < m; i += k) {
            k = m - i; if (k > CHUNK) k = CHUNK;
            getbig(BLK(a), AT(a) + i, p, k); getbig(BLK(b), AT(b) + at + i, q, k);
            if (memcmp(p, q, k)) break;
        }
        if (i >= m) return NUM((int)at);
    }
}

/* ------------------------------------------------------------------ sequences */
static int sequence(val v)              /* 0: a list; 1: a string; 2: a vector */
{
    int k = arraykind(v);

    if (k == 3 || (!k && v != NIL && !ISPAIR(v))) error(E_SEQUENCE, v);
    return k;
}
static unsigned lengthof(val v) { return sequence(v) ? vectorlength(v) : count(v); }
val p_length(int n) { return integer(lengthof(ARG(0))); }

/* the pair with element z of a list, or z itself is right */
static val nth(val l, val z, unsigned k)
{
    for (; k && ISPAIR(l); k--) l = CDR(l);
    if (!ISPAIR(l)) error(E_RANGE, z);
    return l;
}
val p_elt(int n)
{
    val v = ARG(0);
    int s = sequence(v);
    unsigned k = natural(ARG(1));

    if (!s) return CAR(nth(v, ARG(1), k));
    if (k >= vectorlength(v)) error(E_RANGE, ARG(1));
    return element(v, k);
}
val p_setelt(int n)
{
    val v = ARG(1);
    int s = sequence(v);
    unsigned k = natural(ARG(2));

    if (!s) { store(nth(v, ARG(2), k), 0, ARG(0)); return ARG(0); }
    if (k >= vectorlength(v)) error(E_RANGE, ARG(2));
    setelement(v, k, ARG(0));
    return ARG(0);
}
val p_subseq(int n)
{
    val v = ARG(0), r = NIL, last = NIL, x;
    int s = sequence(v);
    unsigned a = natural(ARG(1)), b = natural(ARG(2)), l = lengthof(v), k;

    if (b > l) error(E_RANGE, ARG(2));
    if (a > b) error(E_RANGE, ARG(1));
    if (s == 1) { r = newstring(b - a); copied(v, a, b - a, r, 0); return r; }
    if (s) {
        r = array(cons(integer(b - a), NIL), NIL);
        for (k = a; k < b; k++) setelement(r, k - a, element(v, k));
        return r;
    }
    for (k = 0; k < a; k++) v = CDR(v);
    for (; k < b; k++, v = CDR(v)) {
        x = cons(CAR(v), NIL);
        if (last == NIL) r = x; else store(last, 1, x);
        last = x;
    }
    return r;
}

static void callable(val f)
{
    int t = ISOBJ(f) ? TYPE(f) : 0;

    if (t != T_CODE && t != T_CLO && t != T_PRIM && t != T_GENERIC) error(E_FUNCTION, f);
}
/* The functions that call another one for each element are written in Lisp (texts.h), and are compiled when one is wanted for the first time.
 * So nothing of them is on C's stack while that other one runs, and it can use them, too, as deep as it likes. What is here only
 * looks at the arguments, and gives them to those */
static val are[LISPS];
void initseq(int step) { if (step == 0) roots(are, LISPS); }
val inlisp(int k)
{
    if (are[k] == NIL) are[k] = written(TX_LISP + k);
    return are[k];
}
val p_compilefile(int n)
{
    if (p_streq(n) != NIL) error(E_OPEN, ARG(1));       /* or else the source would be gone */
    return passon(inlisp(L_COMPILE), n);
}
/* the n arguments that are on the stack now are for number k */
static val further(int k, int n) { return passon(inlisp(k), n); }
#define LISTS 1                         /* the function gets what is left of the lists, not their elements */
#define CONSED 2
#define JOINED 4
static val mapped(int n, int how)
{
    int k;
    val l = NIL;

    callable(ARG(0));
    for (k = n - 1; k; k--) list(ARG(k));
    if (n == 2 && !(how & LISTS)) return further(how & CONSED ? L_MAPCAR : how & JOINED ? L_MAPCAN : L_MAPC, 2);
    for (k = n - 1; k; k--) l = cons(ARG(k), l);
    g.more = l;
    k = ARG(0);
    g.sp += n; push(NUM(how)); push(k); push(g.more);
    return further(L_MAP, 3);
}
val p_mapcar(int n) { return mapped(n, CONSED); }
val p_mapc(int n) { return mapped(n, 0); }
val p_mapcan(int n) { return mapped(n, JOINED); }
val p_maplist(int n) { return mapped(n, LISTS | CONSED); }
val p_mapl(int n) { return mapped(n, LISTS); }
val p_mapcon(int n) { return mapped(n, LISTS | JOINED); }
/* (%heads how lists): the next arguments, and the lists go forward. nil: one of them has ended */
val p_heads(int n)
{
    val l, r = NIL, last = NIL, x;

    for (l = ARG(1); l != NIL; l = CDR(l)) if (list(CAR(l)) == NIL) return NIL;
    for (l = ARG(1); l != NIL; l = CDR(l)) {
        x = cons(INT(ARG(0)) & LISTS ? CAR(l) : CAR(CAR(l)), NIL);
        if (last == NIL) r = x; else store(last, 1, x);
        last = x;
        store(l, 0, CDR(CAR(l)));
    }
    return r;
}
val p_mapinto(int n)
{
    val l = NIL, f = ARG(1);
    int k;

    callable(f);
    for (k = n - 1; k > 1; k--) { sequence(ARG(k)); l = cons(ARG(k), l); }
    sequence(ARG(0));
    g.more = l = cons(ARG(0), l);
    g.sp += n; push(CAR(l)); push(f); push(l);
    return further(L_INTO, 3);
}
/* (%step sequences i): (where . the next arguments), and the lists go forward. Where: the pair of a list, or the number, for %put */
val p_step(int n)
{
    val l, r = NIL, last = NIL, v, x;
    unsigned at = natural(ARG(1));

    for (l = ARG(0); l != NIL; l = CDR(l)) {
        v = CAR(l);
        if (arraykind(v) ? at >= vectorlength(v) : !ISPAIR(v)) return NIL;
    }
    for (l = ARG(0); l != NIL; l = CDR(l)) {
        v = CAR(l);
        if (arraykind(v)) x = l == ARG(0) ? ARG(1) : element(v, at);
        else { x = l == ARG(0) ? v : CAR(v); store(l, 0, CDR(v)); }
        x = cons(x, NIL);
        if (last == NIL) r = x; else store(last, 1, x);
        last = x;
    }
    return r;
}
val p_put(int n)
{
    if (ISPAIR(ARG(1))) store(ARG(1), 0, ARG(2));
    else setelement(ARG(0), natural(ARG(1)), ARG(2));
    return NIL;
}

val p_listp(int n) { return TRUTH(ARG(0) == NIL || ISPAIR(ARG(0))); }
val p_identity(int n) { return ARG(0); }
val p_createlist(int n)
{
    unsigned k = natural(ARG(0));
    val v = NIL, x = n > 1 ? ARG(1) : NIL;

    if (k >= 15 * 2048u) error(E_CELLS, UNBOUND);       /* never; and to fill all first would take long */

    for (; k; k--) v = cons(x, v);
    return v;
}
val p_assoc(int n)
{
    val l, v, x = ARG(0), a;
    int easy = EASY(x);

    for (l = list(ARG(1)); l != NIL; l = list(CDR(l))) {
        v = CAR(l);
        if (!ISPAIR(v)) error(E_PAIR, v);
        a = CAR(v);
        if (LIKE(a, x, easy)) return v;
    }
    return NIL;
}

static int equal(val a, val b)
{
    unsigned k, n;
    int s;

    DEEP()
    for (; ISPAIR(a) && ISPAIR(b); a = CDR(a), b = CDR(b)) if (!equal(CAR(a), CAR(b))) return 0;
    if (eql(a, b)) return 1;
    s = arraykind(a);
    if (!s || arraykind(b) != s) return 0;
    if (s == 1) return compared(a, b) == 0;
    if (s == 3 && !equal(CAR(fetch(a, O_MORE)), CAR(fetch(b, O_MORE)))) return 0;
    n = vectorlength(a);
    if (n != vectorlength(b)) return 0;
    for (k = 0; k < n; k++) if (!equal(element(a, k), element(b, k))) return 0;
    return 1;
}
val p_equal(int n) { return TRUTH(equal(ARG(0), ARG(1))); }

/* ------------------------------------------------------------------ from one class to another */
val p_assure(int n)
{
    int k = theclass(ARG(1));

    if (!below(classof(ARG(0)), k)) raise(E_ASSURE, ARG(0), classvalue(k));
    return ARG(0);
}
val p_convert(int n)
{
    val v = ARG(0), r = NIL;
    int to = theclass(ARG(1)), from = classof(v), k;
    unsigned i;
    char buf[128];

    if (below(from, to)) return v;
    if (from == C_STRING) {
        if (to == C_VECTOR || to == C_LIST) {
            for (i = strlength(v); i; i--) r = cons(element(v, i - 1), r);
            return to == C_LIST ? r : vectorof(r);
        }
        k = strlength(v);
        if (k < 128) {
            getbig(BLK(v), AT(v), buf, k); buf[k] = 0;
            if (to == C_SYMBOL) return intern(buf, k);
        }
        if (to == C_INTEGER || to == C_FLOAT) {
            r = textnumber(v);
            if (r != UNBOUND && integral(r) == (to == C_INTEGER)) return r;
        }
    }
    else if (from == C_CHARACTER) {
        if (to == C_INTEGER) return NUM(CODEOF(v));
        if (to == C_SYMBOL) { buf[0] = CODEOF(v); return intern(buf, 1); }
    }
    else if (from == C_INTEGER || from == C_FLOAT) {
        if (to == C_STRING) return numberstring(v);
        if (to == C_FLOAT) return tofloat(v);
        if (to == C_CHARACTER && ISNUM(v) && INT(v) >= 0 && INT(v) < 256) return CHARACTER(INT(v));
    }
    else if ((from == C_SYMBOL || from == C_NULL) && to == C_STRING) {
        r = fetch(v, S_NAME);
        if (r != NIL) return r;
    }
    else if (from == C_VECTOR && to == C_LIST) {
        for (i = vectorlength(v); i; i--) r = cons(element(v, i - 1), r);
        return r;
    }
    else if (from == C_CONS && to == C_VECTOR) {
        for (r = v; ISPAIR(r); r = CDR(r)) ;
        if (r == NIL) return vectorof(v);
    }
    if (from == C_NULL && to == C_VECTOR) return vectorof(NIL);
    raise(E_CONVERT, v, classvalue(to));
    return NIL;
}
