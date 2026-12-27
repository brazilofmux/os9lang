/* The reader */
#include "lisp.h"
#include <ctype.h>

static val dot, closing;                /* what is read as . and ) */
val eof;
static val quote, function, quasi, unq, splice;
static char token[256];
struct input *in;                       /* what is read, a line or a part of one at a time. After its end EOF comes again and again */
/* Of a stream, too: but others read on where this ends, so what is left of the part then goes back, see giveback */
#define GET() (*in->at ? (byte)*in->at++ : more())
#define BACK() (in->at--)

static int more(void)
{
    int c, n = 0;

    if (in->s != NIL) {
        c = inch(in->s);
        *in->buf = in->buf[1] = 0; in->at = in->buf + 1;
        if (c != EOF) {
            *in->buf = c;
            n = athand(in->s, in->buf + 1, LINE - 2);
            if (n < 0) n = 0;
            in->buf[n + 1] = 0;
            if (n) { n = strlen(in->buf + 1); pass(in->s, n); }      /* (up to a character 0: that comes by itself) */
        }
        return c;
    }
    if (!in->f || !fgets(in->buf, LINE, in->f)) {
        if (g.stop) { g.stop = 0; if (in->f) clearerr(in->f); error(E_BREAK, UNBOUND); }
        *in->buf = in->buf[1] = 0; in->at = in->buf + 1; return EOF; }
    in->at = in->buf + 1;
    return (byte)*in->buf;
}

/* what a character is: 1 blank, 2 ends a token, 3 blank and that, 4 a large letter, 8 a digit, 16 a symbol with it is written between bars */
byte what[256];
#define IS(c, k) (what[(byte)(c)] & (k))

static void unfinished(int e) { error(e, in->s == NIL ? UNBOUND : in->s); }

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

    if (v == eof) unfinished(E_ENDFORM);
    if (v == dot || v == closing) error(E_DOT, UNBOUND);
    return v;
}

static val prefixed(val s) { val v = readone(); return cons(s, cons(v, NIL)); }

static val readlist(void)
{
    val first = NIL, last = NIL, v, x;

    for (;;) {
        v = readany();
        if (v == eof) unfinished(E_ENDLIST);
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

/* an integer that is longer than token: its first part is there, up to n */
static val longone(int c, int n)
{
    int base = 10, k = 0, neg;

    if (*token == '#') { base = token[1] == 'x' ? 16 : token[1] == 'o' ? 8 : 2; k = 2; }
    neg = token[k] == '-';
    if (neg || token[k] == '+') k++;
    nofigures();
    figures(token + k, n - k, base);
    for (n = 0; c != EOF && !IS(c, 2); c = GET()) {
        if (digitof(c) >= base) error(E_TOKEN, UNBOUND);
        token[n++] = c;
        if (n == 120) { figures(token, n, base); n = 0; }
    }
    if (c != EOF) BACK();
    figures(token, n, base);
    return figured(neg);
}

/* a symbol or a number, from c on; n characters are in token */
static val atom(int c, int n)
{
    int exact = 0;

    for (;; c = GET()) {
        if (c == '|') {
            exact = 1;
            while ((c = GET()) != '|') {
                if (c == '\\') c = GET();
                if (c == EOF) unfinished(E_ENDBARS);
                if (n == 127) error(E_TOKEN, UNBOUND);
                token[n++] = c;
            }
            continue;
        }
        if (c == EOF || IS(c, 2)) break;
        if (n == 120 && !exact && lexeme(token, n) == 1) return longone(c, n);
        if (c == '\\') { exact = 1; c = GET(); if (c == EOF) unfinished(E_ENDBARS); }
        else if (IS(c, 4)) c += 'a' - 'A';
        if (n == 127) error(E_TOKEN, UNBOUND);
        token[n++] = c;
    }
    if (c != EOF) BACK();
    token[n] = 0;
    if (exact) return intern(token, n);
    if (n == 1 && *token == '.') return dot;
    if (lexeme(token, n)) return number(token, n);
    if (*token == '#') error(E_HASH, UNBOUND);
    return intern(token, n);
}

static val readstring(void)
{
    int n = 0, c;

    while ((c = GET()) != '"') {
        if (c == '\\') c = GET();
        if (c == EOF) unfinished(E_ENDSTRING);
        if (n == 2000) error(E_LONG, UNBOUND);
        code[n++] = c;                  /* (no code is made while something is read) */
    }
    return string((char *)code, n);
}

/* a list without a point */
static val proper(val l) { val v; for (v = l; ISPAIR(v); v = CDR(v)) ; if (v != NIL) error(E_DOT, UNBOUND); return l; }

static val readchar(void)
{
    int c = GET(), n = 0;

    if (c == EOF) unfinished(E_ENDFORM);
    do {
        if (n && IS(c, 4)) c += 'a' - 'A';
        if (n < 20) token[n++] = c;
        c = GET();
    } while (c != EOF && !IS(c, 2));
    if (c != EOF) BACK();
    if (n == 1) return CHARACTER((byte)*token);
    token[n] = 0;
    if (!strcmp(token + 1, "ewline") && (*token == 'n' || *token == 'N')) return CHARACTER('\n');
    if (!strcmp(token + 1, "pace") && (*token == 's' || *token == 'S')) return CHARACTER(' ');
    error(E_CHARNAME, UNBOUND);
    return NIL;
}

static val readany(void)
{
    int c, n;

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
        if (c == '\\') return readchar();
        if (c == '(') return vectorof(proper(readlist()));
        if (IS(c, 8)) {
            for (n = 0; IS(c, 8) && n < 100; c = GET()) n = 10 * n + c - '0';
            if (c != 'a' && c != 'A') error(E_HASH, UNBOUND);
            return arrayof(n, readone());
        }
        if (strchr("bBoOxX", c) && c) { *token = '#'; return atom(c, 1); }
        error(E_HASH, UNBOUND);
    }
    return atom(c, 0);
}

val readform(void)
{
    val v = readany();

    if (v == closing || v == dot) error(E_DOT, UNBOUND);
    return v;
}

/* what was not read of a part of a stream, at the end or before an error */
void giveback(void)
{
    int n;

    if (!in || in->s == NIL) return;
    n = strlen(in->at);
    if (n == 1) uninch(in->s, (byte)*in->at); else if (n) pass(in->s, -n);
    *in->at = 0;
}

val readfrom(val s)
{
    struct input new;
    val v;

    new.old = in; in = &new;
    new.f = 0; new.s = s; new.at = new.buf; *new.buf = 0;
    v = readform();
    giveback();
    in = new.old;
    return v;
}

void initread(int step)
{
    static val here[8];
    static char ends[] = "()\"';,`";
    int k;

    for (k = 0; k < 128; k++) if (isspace(k)) what[k] = 19;
    for (k = 'A'; k <= 'Z'; k++) what[k] = 20;
    for (k = '0'; k <= '9'; k++) what[k] = 8;
    for (k = 0; ends[k]; k++) what[(byte)ends[k]] |= 18;
    what[0] |= 16; what['|'] |= 16; what['\\'] |= 16;

    if (step == 0) roots(here, 8);
    if (step == 1) {
        for (k = 0; k < 3; k++) here[k] = symbol();
        here[3] = intern("quote", 5); here[4] = intern("function", 8); here[5] = intern("quasiquote", 10);
        here[6] = intern("unquote", 7); here[7] = intern("unquote-splicing", 16);
    }
    eof = here[0]; dot = here[1]; closing = here[2]; quote = here[3]; function = here[4]; quasi = here[5]; unq = here[6]; splice = here[7];
}
