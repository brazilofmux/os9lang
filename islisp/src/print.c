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
    k = *buf == '-' || *buf == '+';
    if (k == n) return 0;
    while (k < n && isdigit(buf[k])) k++;
    return k == n || (n == 1 && *buf == '.');
}

void print(val v, FILE *f, int quote)
{
    val w;

    DEEP()
    if (ISNUM(v)) { fprintf(f, "%d", INT(v)); return; }
    switch (KIND(v)) {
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
        case T_PRIM: fprintf(f, "#<function %s>", prims[fetch(v, O_PLACE)].name); return;
        case T_MACRO: fputs("#<macro>", f); return;
        }
    }
    fprintf(f, "#<%x>", v);
}
