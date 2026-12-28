/* The printer */
#include "lisp.h"
#include <ctype.h>

static void name(val v, int bars)       /* bars: 0, or what stands around it: that, and a \, have a \ before them */
{
    char buf[128];
    int n = INT(fetch(v, O_MORE)), k, m, from;
    unsigned at;

    for (at = 0; n > 0; n -= m, at += m) {
        m = n > 128 ? 128 : n;
        getbig(fetch(v, O_BLOCK) >> 8, fetch(v, O_PLACE) + at, buf, m);        /* (what is written can move it) */
        for (k = from = 0; k < m && bars; k++) if (buf[k] == bars || buf[k] == '\\') { outn(buf + from, k - from); outc('\\'); from = k; }
        outn(buf + from, m - from);
    }
}

/* must it be between bars to be read again? */
static int odd(val v)
{
    char buf[128];
    int n = INT(fetch(v, O_MORE)), k;

    if (!n || n > 127) return 1;
    getbig(fetch(v, O_BLOCK) >> 8, fetch(v, O_PLACE), buf, n);
    for (k = 0; k < n; k++) if (what[(byte)buf[k]] & 16) return 1;
    return *buf == '#' || lexeme(buf, n) || (n == 1 && *buf == '.');
}

/* an array's elements from number at on, with these dimensions; what comes after them */
static unsigned elements(val v, val dims, unsigned at, int quote)
{
    unsigned n;

    DEEP()
    if (dims == NIL) { print(element(v, at), quote); return at + 1; }
    outc('(');
    for (n = arraykind(v) == 2 ? vectorlength(v) : ISNUM(CAR(dims)) ? INT(CAR(dims)) : (unsigned)longof(CAR(dims)); n; n--) {
        at = elements(v, CDR(dims), at, quote);
        if (n > 1) outc(' ');
    }
    outc(')');
    return at;
}

void print(val v, int quote)
{
    val w;
    int k;
    char buf[TEXT];

    DEEP()
    if (ISNUM(v)) { printnumber(v); return; }
    if (ISCHAR(v)) {
        k = CODEOF(v);
        if (quote) outs("#\\");
        if (quote && k == '\n') outs("newline");
        else if (quote && k == ' ') outs("space");
        else outc(k);
        return;
    }
    switch (KIND(v)) {
    case K_FLO: printnumber(v); return;
    case K_SYM:
        w = fetch(v, S_NAME);
        if (w == NIL) { sprintf(buf, "#:g%u", v); outs(buf); return; }
        if (quote && odd(w)) { outc('|'); name(w, '|'); outc('|'); }
        else name(w, 0);
        return;
    case K_PAIR:
        outc('(');
        for (;;) {
            print(CAR(v), quote);
            v = CDR(v);
            if (!ISPAIR(v)) break;
            outc(' ');
        }
        if (v != NIL) { outs(" . "); print(v, quote); }
        outc(')');
        return;
    case K_OBJ:
        switch (TYPE(v)) {
        case T_LONG: case T_BIG: printnumber(v); return;
        case T_VEC:
            outs("#(");
            for (k = 0; k < INT(fetch(v, O_MORE)); k++) { if (k) outc(' '); print(element(v, k), quote); }
            outc(')');
            return;
        case T_ARRAY:
            w = CAR(fetch(v, O_MORE));
            outc('#');
            if (arraykind(v) != 2) { printnumber(NUM(count(w))); outc('a'); }
            elements(v, w, 0, quote);
            return;
        case T_STR:
            if (quote) outc('"');
            name(v, quote ? '"' : 0);
            if (quote) outc('"');
            return;
        case T_CLO: v = CAR(fetch(v, O_MORE));
        case T_CODE:
            outs("#<function");
            w = fetch(v, O_MORE);
            if (w != NIL) { outc(' '); print(w, 1); }
            outc('>');
            return;
        case T_PRIM: text(TX_PRIM + fetch(v, O_PLACE), buf); outs("#<function "); outs(buf); outc('>'); return;
        case T_MACRO: outs("#<macro>"); return;
        case T_CLASS:
            if (fetch(v, O_WHAT) & 255) { outs("#<class "); print(classname(v), 1); outc('>'); return; }
            text(TX_CLASS + fetch(v, O_PLACE), buf); outs("#<class "); outs(buf); outc('>');
            return;
        case T_INST:
            w = CAR(fetch(v, O_MORE));
            if (!ISNUM(w)) { outs("#<a "); print(classname(w), 1); outc('>'); return; }
            text(TX_CLASS + INT(w), buf); outc('#'); outs(buf);
            return;
        case T_STREAM: outs("#<stream>"); return;
        case T_GENERIC:
            outs("#<generic-function ");
            print(CAR(CDR(CDR(CDR(fetch(v, O_MORE))))), 1);
            outc('>');
            return;
        }
    }
    sprintf(buf, "#<%x>", v); outs(buf);
}

void report(val c)
{
    char buf[TEXT];
    val l = fetch(c, O_MORE), a = CAR(CDR(l));
    int e = fetch(c, O_WHAT) & 255, k = builtinof(classof(c));

    if (below(k, C_SIMPLE) && ISTYPE(a, T_STR)) { formatted(a, (val *)0, 0, CAR(CDR(CDR(l)))); return; }
    if (k != classof(c)) print(classname(CAR(l)), 0);
    else { text(e ? e : TX_CLASS + k, buf); outs(buf); }
    if (a != UNBOUND && !ISTYPE(a, T_STREAM) && k != C_ARITH && k != C_DIV0 && k != C_OVERFLOW) { outs(": "); print(a, 1); }
}
