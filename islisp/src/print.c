/* The printer */
#include "lisp.h"
#include <ctype.h>

static void name(val v, FILE *f, int bars)
{
    char buf[128];
    int n = INT(fetch(v, O_MORE)), k, m, b = fetch(v, O_BLOCK) >> 8;
    unsigned p = fetch(v, O_PLACE);

    for (; n > 0; n -= m, p += m) {
        m = n > 128 ? 128 : n;
        getbig(b, p, buf, m);
        for (k = 0; k < m; k++) {
            if (bars == '"' && (buf[k] == '"' || buf[k] == '\\')) putc('\\', f);
            putc(buf[k], f);
        }
    }
}

/* must it be between bars to be read again? */
static int odd(val v)
{
    char buf[128];
    int n = INT(fetch(v, O_MORE)), k;

    if (!n || n > 127) return 1;
    getbig(fetch(v, O_BLOCK) >> 8, fetch(v, O_PLACE), buf, n);
    for (k = 0; k < n; k++) if (isupper(buf[k]) || isspace(buf[k]) || strchr("()\"';,`|\\", buf[k])) return 1;
    return *buf == '#' || lexeme(buf, n) || (n == 1 && *buf == '.');
}

/* an array's elements from number at on, with these dimensions; what comes after them */
static unsigned elements(val v, val dims, unsigned at, FILE *f, int quote)
{
    unsigned n;

    DEEP()
    if (dims == NIL) { print(element(v, at), f, quote); return at + 1; }
    putc('(', f);
    for (n = arraykind(v) == 2 ? vectorlength(v) : ISNUM(CAR(dims)) ? INT(CAR(dims)) : (unsigned)longof(CAR(dims)); n; n--) {
        at = elements(v, CDR(dims), at, f, quote);
        if (n > 1) putc(' ', f);
    }
    putc(')', f);
    return at;
}

void print(val v, FILE *f, int quote)
{
    val w;
    int k;
    char buf[TEXT];

    DEEP()
    if (ISNUM(v)) { fprintf(f, "%d", INT(v)); return; }
    if (ISCHAR(v)) {
        k = CODEOF(v);
        if (quote) fputs("#\\", f);
        if (quote && k == '\n') fputs("newline", f);
        else if (quote && k == ' ') fputs("space", f);
        else putc(k, f);
        return;
    }
    switch (KIND(v)) {
    case K_FLO: printnumber(v, f); return;
    case K_SYM:
        w = fetch(v, S_NAME);
        if (w == NIL) { fprintf(f, "#:g%u", v); return; }
        if (quote && odd(w)) { putc('|', f); name(w, f, 0); putc('|', f); }
        else name(w, f, 0);
        return;
    case K_PAIR:
        putc('(', f);
        for (;;) {
            print(CAR(v), f, quote);
            v = CDR(v);
            if (!ISPAIR(v)) break;
            putc(' ', f);
        }
        if (v != NIL) { fputs(" . ", f); print(v, f, quote); }
        putc(')', f);
        return;
    case K_OBJ:
        switch (TYPE(v)) {
        case T_LONG: case T_BIG: printnumber(v, f); return;
        case T_VEC:
            fputs("#(", f);
            for (k = 0; k < INT(fetch(v, O_MORE)); k++) { if (k) putc(' ', f); print(element(v, k), f, quote); }
            putc(')', f);
            return;
        case T_ARRAY:
            w = CAR(fetch(v, O_MORE));
            putc('#', f);
            if (arraykind(v) != 2) fprintf(f, "%da", count(w));
            elements(v, w, 0, f, quote);
            return;
        case T_STR:
            if (quote) putc('"', f);
            name(v, f, quote ? '"' : 0);
            if (quote) putc('"', f);
            return;
        case T_CLO: v = CAR(fetch(v, O_MORE));
        case T_CODE:
            fputs("#<function", f);
            w = fetch(v, O_MORE);
            if (w != NIL) { putc(' ', f); print(w, f, 1); }
            putc('>', f);
            return;
        case T_PRIM: text(TX_PRIM + fetch(v, O_PLACE), buf); fprintf(f, "#<function %s>", buf); return;
        case T_MACRO: fputs("#<macro>", f); return;
        case T_CLASS:
            if (fetch(v, O_WHAT) & 255) { fputs("#<class ", f); print(classname(v), f, 1); putc('>', f); return; }
            text(TX_CLASS + fetch(v, O_PLACE), buf); fprintf(f, "#<class %s>", buf);
            return;
        case T_INST:
            w = CAR(fetch(v, O_MORE));
            if (!ISNUM(w)) { fputs("#<a ", f); print(classname(w), f, 1); putc('>', f); return; }
            text(TX_CLASS + INT(w), buf); fprintf(f, "#%s", buf);
            return;
        case T_GENERIC:
            fputs("#<generic-function ", f);
            print(CAR(CDR(CDR(CDR(fetch(v, O_MORE))))), f, 1);
            putc('>', f);
            return;
        }
    }
    fprintf(f, "#<%x>", v);
}

/* the text of a simple error, as (format f s . args) will be: ~A ~S ~D ~% ~~ */
static void formatted(FILE *f, val s, val args)
{
    int n = INT(fetch(s, O_MORE)), k, b = fetch(s, O_BLOCK) >> 8;
    unsigned p = fetch(s, O_PLACE);
    char c;

    for (k = 0; k < n; k++) {
        getbig(b, p + k, &c, 1);
        if (c != '~' || k == n - 1) { putc(c, f); continue; }
        k++;
        getbig(b, p + k, &c, 1);
        switch (toupper(c)) {
        case '%': putc('\n', f); break;
        case '~': putc('~', f); break;
        case 'A': case 'S': case 'D':
            if (ISPAIR(args)) { print(CAR(args), f, toupper(c) == 'S'); args = CDR(args); b = fetch(s, O_BLOCK) >> 8; p = fetch(s, O_PLACE); }
            break;
        default: putc('~', f); putc(c, f);
        }
    }
}

void report(val c, FILE *f)
{
    char buf[TEXT];
    val l = fetch(c, O_MORE), a = CAR(CDR(l));
    int e = fetch(c, O_WHAT) & 255, k = builtinof(classof(c));

    if (below(k, C_SIMPLE) && ISTYPE(a, T_STR)) { formatted(f, a, CAR(CDR(CDR(l)))); return; }
    if (k != classof(c)) print(classname(CAR(l)), f, 0);
    else { text(e ? e : TX_CLASS + k, buf); fputs(buf, f); }
    if (a != UNBOUND && k != C_ARITH && k != C_DIV0 && k != C_OVERFLOW) { fputs(": ", f); print(a, f, 1); }
}
