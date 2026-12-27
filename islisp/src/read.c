/* The reader */
#include "lisp.h"
#include <ctype.h>

static val dot, closing;                /* what is read as . and ) */
val eof;
static val quote, function, quasi, unq, splice;
static char token[256];
struct input *in;                       /* what is read, a line or a part of one at a time. After its end EOF comes again and again */
#define GET() (*in->at ? (byte)*in->at++ : more())
#define BACK() (in->at--)

static int more(void)
{
    if (!fgets(in->buf, LINE, in->f)) {
        if (g.stop) { g.stop = 0; clearerr(in->f); error(E_BREAK, UNBOUND); }
        *in->buf = in->buf[1] = 0; in->at = in->buf + 1; return EOF; }
    in->at = in->buf + 1;
    return (byte)*in->buf;
}

/* what a character is: 1 blank, 2 ends a token, 3 blank and that, 4 a large letter, 8 a digit */
static byte what[256];
#define IS(c, k) (what[(byte)(c)] & (k))

static int next(void)                /* what is not blank or comment */
{
    int c, depth;

    for (;;) {
        c = GET();
        if (c == ';') { while ((c = GET()) != EOF && c != '\n') ; }
        if (c == EOF) return c;
        if (IS(c, 1)) continue;
        if (c != '#') return c;
        c = GET();
        if (c != '|') { BACK(); return '#'; }
        for (depth = 1; depth && c != EOF; ) {
            c = GET();
            if (c == '|') { c = GET(); if (c == '#') depth--; else BACK(); }
            else if (c == '#') { c = GET(); if (c == '|') depth++; else BACK(); }
        }
    }
}

static val readany(void);
static val readone(void)
{
    val v = readany();

    if (v == eof) error(E_ENDFORM, UNBOUND);
    if (v == dot || v == closing) error(E_DOT, UNBOUND);
    return v;
}

static val prefixed(val s) { val v = readone(); return cons(s, cons(v, NIL)); }

static val readlist(void)
{
    val first = NIL, last = NIL, v, x;

    for (;;) {
        v = readany();
        if (v == eof) error(E_ENDLIST, UNBOUND);
        if (v == closing) return first;
        if (v == dot) {
            if (last == NIL) error(E_NOTHING, UNBOUND);
            store(last, 1, readone());
            if (readany() != closing) error(E_AFTERDOT, UNBOUND);
            return first;
        }
        x = cons(v, NIL);
        if (last == NIL) first = x; else store(last, 1, x);
        last = x;
    }
}

static val atom(int c)
{
    int n = 0, k, exact = 0;
    long v = 0;

    for (;; c = GET()) {
        if (c == '|') {
            exact = 1;
            while ((c = GET()) != '|') {
                if (c == '\\') c = GET();
                if (c == EOF) error(E_ENDBARS, UNBOUND);
                if (n < 127) token[n++] = c;
            }
            continue;
        }
        if (c == EOF || IS(c, 2)) break;
        if (c == '\\') { exact = 1; c = GET(); }
        else if (IS(c, 4)) c += 'a' - 'A';
        if (n < 127) token[n++] = c;
    }
    if (c != EOF) BACK();
    token[n] = 0;
    if (exact) return intern(token, n);
    if (n == 1 && *token == '.') return dot;
    k = *token == '-' || *token == '+';
    if (!token[k]) return intern(token, n);
    for (; IS(token[k], 8); k++) if (v < 100000L) v = v * 10 + token[k] - '0';
    if (token[k]) return intern(token, n);
    if (*token == '-') v = -v;
    if (!FITS(v)) error(E_LARGE, UNBOUND);
    return NUM((int)v);
}

static val readstring(void)
{
    int n = 0, c;

    while ((c = GET()) != '"') {
        if (c == '\\') c = GET();
        if (c == EOF) error(E_ENDSTRING, UNBOUND);
        if (n == 255) error(E_LONG, UNBOUND);
        token[n++] = c;
    }
    return string(token, n);
}

static val readany(void)
{
    int c;

    DEEP()
    c = next();

    switch (c) {
    case EOF: return eof;
    case '(': return readlist();
    case ')': return closing;
    case '\'': return prefixed(quote);
    case '`': return prefixed(quasi);
    case ',':
        c = GET();
        if (c == '@') return prefixed(splice);
        BACK();
        return prefixed(unq);
    case '"': return readstring();
    case '#':
        c = GET();
        if (c == '\'') return prefixed(function);
        error(E_HASH, UNBOUND);
    }
    return atom(c);
}

val readform(void)
{
    val v = readany();

    if (v == closing || v == dot) error(E_DOT, UNBOUND);
    return v;
}

void initread(void)
{
    static val here[8];
    static char ends[] = "()\"';,`";
    int k;

    for (k = 0; k < 256; k++) what[k] = (isspace(k) ? 3 : 0) | (k >= 'A' && k <= 'Z' ? 4 : 0) | (k >= '0' && k <= '9' ? 8 : 0);
    for (k = 0; ends[k]; k++) what[(byte)ends[k]] |= 2;

    roots(here, 8);
    here[0] = eof = symbol(); here[1] = dot = symbol(); here[2] = closing = symbol();
    here[3] = quote = intern("quote", 5); function = intern("function", 8); quasi = intern("quasiquote", 10);
    unq = intern("unquote", 7); splice = intern("unquote-splicing", 16);
}
