/* Streams: files, strings, and the three that are there from the beginning; what is written goes through a buffer that all have in common */
#include "lisp.h"

/* T_STREAM: the small thing is what it can do; O_PLACE: a file's number in files; or for a string how much of it was read, or how much is in the
 * last piece. O_MORE: the string that is read; or (column last-piece ... first-piece), pieces are strings with PIECE characters */
enum { S_IN = 1, S_OUT = 2, S_BYTES = 4, S_STRING = 8, S_CLOSED = 16 };
#define FLAGS(s) (fetch(s, O_WHAT) & 255)
#define PIECE 64
#define FILES 10                        /* each has a buffer, which C's stack does not have then */
static struct { FILE *f; val s; byte way; int column; } files[FILES];     /* way: what was done last, S_IN or S_OUT */
#define FILEOF(s) files[fetch(s, O_PLACE)]
val standard[3];                        /* symbols, with the streams of now */
static val first[3];                    /* those of the beginning */

static val stream(int flags, int place, val more)
{
    val v = object(T_STREAM, flags, more);

    store(v, O_PLACE, place);
    return v;
}

/* ------------------------------------------------------------------ writing */
#define OUTBUF 128
static val to = NIL;                    /* the stream that is written to */
static char obuf[OUTBUF];
static int on = 0, column;

/* a file is read and written: between the two there must be this */
static void turn(int k, int way)
{
    if (files[k].way && files[k].way != way) fseek(files[k].f, 0L, SEEK_CUR);
    files[k].way = way;
}

static void failed(int k)               /* was it written? */
{
    if (!ferror(files[k].f)) return;
    clearerr(files[k].f);
    error(E_WRITE, files[k].s);
}

static void deliver(void)               /* what is in the buffer */
{
    int n = on, k, used, at;
    val l, s;

    on = 0;
    if (!(FLAGS(to) & S_STRING)) {
        k = fetch(to, O_PLACE);
        turn(k, S_OUT);
        fwrite(obuf, 1, n, files[k].f);
        failed(k);
        return;
    }
    for (at = 0; at < n; at += k) {
        l = CDR(fetch(to, O_MORE)); used = fetch(to, O_PLACE);
        if (l == NIL || used == PIECE) {
            s = bigobject(T_STR, 0, NUM(PIECE), PIECE);
            l = cons(s, l); store(fetch(to, O_MORE), 1, l);
            used = 0;
        }
        k = PIECE - used; if (k > n - at) k = n - at;
        s = CAR(l);
        putbig(fetch(s, O_BLOCK) >> 8, fetch(s, O_PLACE) + used, obuf + at, k);
        store(to, O_PLACE, used + k);
    }
}

void outend(void)                       /* what was written is there now. (After an error there can be something left) */
{
    if (to == NIL) return;
    if (!(FLAGS(to) & S_CLOSED)) {
        if (FLAGS(to) & S_STRING) store(fetch(to, O_MORE), 0, NUM(column)); else FILEOF(to).column = column;
        if (on) deliver();
    }
    on = 0;
    to = NIL;
}

void outto(val s)
{
    outend();
    to = s;
    column = FLAGS(s) & S_STRING ? INT(CAR(fetch(s, O_MORE))) : FILEOF(s).column;
}

void outc(int c)
{
    if (on == OUTBUF) deliver();
    obuf[on++] = c;
    if (c == '\n') column = 0; else if (column < 16000) column++;
}
void outn(char *s, int n)               /* the same for n characters */
{
    int c;

    for (; n > 0; n--) {
        if (on == OUTBUF) deliver();
        obuf[on++] = c = *s++;
        if (c == '\n') column = 0; else if (column < 16000) column++;
    }
}
void outs(char *s) { outn(s, strlen(s)); }

/* the screen, whatever the standard output is now: for the prompt and errors. shown: that was all */
void screen(void) { outto(first[1]); }
void shown(void) { outend(); fflush(stdout); }

/* the user has typed a line: the cursor is at the beginning of one */
void typed(void) { if (terminal()) files[1].column = 0; }

/* ------------------------------------------------------------------ what a stream must be */
static val check(val s, int way, int bytes)
{
    int k;

    if (!ISTYPE(s, T_STREAM)) error(E_STREAM, s);
    k = FLAGS(s);
    if (!(k & way)) error(way == S_IN ? E_NOTIN : E_NOTOUT, s);
    if (k & S_CLOSED) error(E_CLOSED, s);
    if ((k & S_BYTES) != bytes) error(bytes ? E_NOBYTES : E_BYTES, s);
    return s;
}
val output(val s) { check(s, S_OUT, 0); outto(s); return s; }
static val thestream(val s) { if (!ISTYPE(s, T_STREAM)) error(E_STREAM, s); return s; }

/* the input stream of a function with n arguments, that one at i */
static val input(int n, int i, int bytes)
{
    outend();
    return check(n > i ? ARG(i) : fetch(standard[0], S_VALUE), S_IN, bytes);
}
static val ended(int n, val s)          /* at the end of s: what the arguments say */
{
    if (n < 2 || ARG(1) != NIL) error(E_END, s);
    return n > 2 ? ARG(2) : NIL;
}

/* ------------------------------------------------------------------ reading */
int inch(val s)                         /* the next character, or byte; or EOF */
{
    int c, k = fetch(s, O_PLACE);
    char b;
    val w;

    if (FLAGS(s) & S_STRING) {
        w = fetch(s, O_MORE);
        if (k >= INT(fetch(w, O_MORE))) return EOF;
        store(s, O_PLACE, k + 1);
        getbig(fetch(w, O_BLOCK) >> 8, fetch(w, O_PLACE) + k, &b, 1);
        return (byte)b;
    }
    if (!k) fflush(stdout);
    turn(k, S_IN);
    c = getc(files[k].f);
    if (c == EOF) clearerr(files[k].f);
    if (!k) {
        if (g.stop) { g.stop = 0; error(E_BREAK, UNBOUND); }
        if (c == '\n') typed();
    }
    return c;
}
/* What can be had at once of what comes next, at most n characters: they are still to be read, see pass. Of a file it is what is in its buffer
 * (so nothing is asked for, and it is still there when some are given back); from the terminal inch reads, which looks after Break */
int athand(val s, char *to, int n)
{
    int k = fetch(s, O_PLACE), m;
    val w;
    FILE *f;

    if (FLAGS(s) & S_STRING) {
        w = fetch(s, O_MORE);
        m = INT(fetch(w, O_MORE)) - k;
        if (n > m) n = m;
        if (n > 0) getbig(fetch(w, O_BLOCK) >> 8, fetch(w, O_PLACE) + k, to, n);
        return n;
    }
    if (!k || files[k].way != S_IN) return 0;
    f = files[k].f;
#ifdef OS9
    if (n > f->_n) n = f->_n;
    memcpy(to, f->_p, n);
#else
    if (fseek(f, 0L, SEEK_CUR)) return 0;
    n = fread(to, 1, n, f);
    fseek(f, (long)-n, SEEK_CUR);
#endif
    return n;
}
void pass(val s, int n)                 /* n of these were read; or -n are given back */
{
    int k = fetch(s, O_PLACE);

    if (FLAGS(s) & S_STRING) { store(s, O_PLACE, k + n); return; }
#ifdef OS9
    files[k].f->_p += n; files[k].f->_n -= n;
#else
    if (n) fseek(files[k].f, (long)n, SEEK_CUR);
#endif
}
void uninch(val s, int c)
{
    int k = fetch(s, O_PLACE);

    if (c == EOF) return;
    if (FLAGS(s) & S_STRING) store(s, O_PLACE, k - 1); else ungetc(c, files[k].f);
}

val p_read(int n)
{
    val s = input(n, 0, 0), v = readfrom(s);

    return v == eof ? ended(n, s) : v;
}
val p_compile(int n)                    /* (%compile stream): the codes of the next form, or nil */
{
    val v = readfrom(input(1, 0, 0));

    return v == eof ? NIL : compiled(v);
}
val p_readchar(int n) { val s = input(n, 0, 0); int c = inch(s); return c == EOF ? ended(n, s) : CHARACTER(c); }
val p_preview(int n)
{
    val s = input(n, 0, 0);
    int c = inch(s);

    if (c == EOF) return ended(n, s);
    uninch(s, c);
    return CHARACTER(c);
}
val p_readbyte(int n) { val s = input(n, 0, S_BYTES); int c = inch(s); return c == EOF ? ended(n, s) : NUM(c); }

#define LONGLINE 2000                   /* the room for codes: a longer line is put together as in a string stream */
val p_readline(int n)
{
    val s = input(n, 0, 0), o = NIL;
    int c, k = 0, j;
    char *e;

    while ((c = inch(s)) != EOF && c != '\n') {
        if (o == NIL && k == LONGLINE) { o = stringstream(); outto(o); for (k = 0; k < LONGLINE; k++) outc(code[k]); }
        if (o != NIL) { outc(c); continue; }
        code[k++] = c;
        j = athand(s, (char *)code + k, LONGLINE - k);
        if (j <= 0) continue;
        e = memchr(code + k, '\n', j);
        if (e) j = e - (char *)(code + k);
        pass(s, j); k += j;
    }
    if (o != NIL) { outend(); return taken(o); }
    if (c == EOF && !k) return ended(n, s);
    return string((char *)code, k);
}
val p_ready(int n)
{
    val s = input(1, 0, 0);
    int c;

    if (!(FLAGS(s) & S_STRING) && !ready(files[fetch(s, O_PLACE)].f)) return NIL;
    c = inch(s);
    uninch(s, c);
    return TRUTH(c != EOF);
}

/* ------------------------------------------------------------------ strings */
val stringstream(void) { return stream(S_OUT | S_STRING, 0, cons(NUM(0), NIL)); }
val taken(val s)                        /* all that was written to it, and it is empty */
{
    val l = CDR(fetch(s, O_MORE)), v, w;
    int k = l == NIL ? 0 : fetch(s, O_PLACE);
    unsigned n = l == NIL ? 0 : (count(l) - 1) * PIECE + k;
    char buf[PIECE];

    v = bigobject(T_STR, 0, NUM(n), n);
    for (; l != NIL; l = CDR(l), k = PIECE) {
        w = CAR(l); n -= k;
        getbig(fetch(w, O_BLOCK) >> 8, fetch(w, O_PLACE), buf, k);
        putbig(fetch(v, O_BLOCK) >> 8, fetch(v, O_PLACE) + n, buf, k);
    }
    store(fetch(s, O_MORE), 1, NIL); store(s, O_PLACE, 0);
    return v;
}
val p_stringin(int n) { if (!ISTYPE(ARG(0), T_STR)) error(E_STRING, ARG(0)); return stream(S_IN | S_STRING, 0, ARG(0)); }
val p_stringout(int n) { return stringstream(); }
val p_getstring(int n)
{
    outend();
    if ((FLAGS(thestream(ARG(0))) & (S_OUT | S_STRING)) != (S_OUT | S_STRING)) error(E_NOSTRING, ARG(0));
    return taken(ARG(0));
}

/* ------------------------------------------------------------------ files */
void filename(val v, char *name)        /* NAMELONG characters */
{
    int n = ISTYPE(v, T_STR) ? INT(fetch(v, O_MORE)) : NAMELONG;

    if (n >= NAMELONG) error(E_FILENAME, v);
    getbig(fetch(v, O_BLOCK) >> 8, fetch(v, O_PLACE), name, n);
    name[n] = 0;
}

/* after the collector has marked: streams that nobody has any more are closed */
void unused(void)
{
    int k;

    for (k = 3; k < FILES; k++) if (files[k].f && !ismarked(files[k].s)) { fclose(files[k].f); files[k].f = 0; }
}

/* file v in one of these ways; the first that there is. 0: there is none */
static FILE *opened(val v, char *mode, char *mode2)
{
    char name[NAMELONG];
    FILE *f;

    filename(v, name);
    f = fopen(name, mode);
    if (!f && mode2) f = fopen(name, mode2);
    if (f) return f;
    gc(0);                              /* perhaps too many are open */
    f = fopen(name, mode);
    if (!f && mode2) f = fopen(name, mode2);
    return f;
}
static int element8(val v)              /* the class of a file's elements: S_BYTES, or 0: characters */
{
    if (v == NUM(8)) return S_BYTES;
    if (!ISTYPE(v, T_CLASS) || theclass(v) != C_CHARACTER) error(E_ELEMENT, v);
    return 0;
}
static val openfile(int n, int flags, char *mode, char *mode2)
{
    int k, tries;
    FILE *f;
    val s;

    if (n > 1) flags |= element8(ARG(1));
    outend();
    for (tries = 0; ; tries++) {
        for (k = 3; k < FILES && files[k].f; k++) ;
        if (k < FILES) break;
        if (tries) error(E_OPEN, ARG(0));
        gc(0);
    }
    s = stream(flags, k, NIL);
    f = opened(ARG(0), mode, mode2);
    if (!f) error(E_OPEN, ARG(0));
    files[k].f = f; files[k].s = s; files[k].way = 0; files[k].column = 0;
    return s;
}
val p_openin(int n) { return openfile(n, S_IN, "r", 0); }
val p_openout(int n) { return openfile(n, S_OUT, "w", 0); }
val p_openio(int n) { return openfile(n, S_IN | S_OUT, "r+", "w+"); }

val p_close(int n)                      /* (the three of the beginning stay open: the prompt needs them) */
{
    val s = thestream(ARG(0));
    int k = fetch(s, O_PLACE), bad;

    outend();
    if (FLAGS(s) & S_CLOSED || s == first[0] || s == first[1] || s == first[2]) return NIL;
    store(s, O_WHAT, fetch(s, O_WHAT) | S_CLOSED);
    if (FLAGS(s) & S_STRING) return NIL;
    bad = fclose(files[k].f);
    files[k].f = 0;
    if (bad) error(E_WRITE, s);
    return NIL;
}
val p_finish(int n)
{
    val s = ARG(0);

    outend();
    check(s, S_OUT, FLAGS(thestream(s)) & S_BYTES);
    if (FLAGS(s) & S_STRING) return NIL;
    fflush(FILEOF(s).f);
    failed(fetch(s, O_PLACE));
    return NIL;
}
val p_writebyte(int n)
{
    val z = ARG(0), s = ARG(1);
    int k;

    outend();
    check(s, S_OUT, S_BYTES);
    if (!ISNUM(z) || INT(z) < 0 || INT(z) > 255) error(E_BYTE, z);
    k = fetch(s, O_PLACE);
    turn(k, S_OUT);
    putc(INT(z), files[k].f);
    failed(k);
    return z;
}
static int thefile(val s)               /* its number */
{
    outend();
    thestream(s);
    if (FLAGS(s) & S_STRING || s == first[0] || s == first[1] || s == first[2]) error(E_NOFILE, s);
    if (FLAGS(s) & S_CLOSED) error(E_CLOSED, s);
    return fetch(s, O_PLACE);
}
FILE *bytefile(val s) { int k; outend(); check(s, S_OUT, S_BYTES); turn(k = fetch(s, O_PLACE), S_OUT); return files[k].f; }
val p_position(int n) { return integer(ftell(files[thefile(ARG(0))].f)); }
val p_setposition(int n)
{
    int k = thefile(ARG(0));
    val z = ARG(1);
    long x;

    if (!integral(z)) error(E_INTEGER, z);
    if (arith(O_JNLT, z, NUM(0)) != NIL) error(E_NEGATIVE, z);
    if (!ISNUM(z) && TYPE(z) == T_BIG) error(E_POSITION, z);
    x = ISNUM(z) ? INT(z) : longof(z);
    if (fseek(files[k].f, x, SEEK_SET)) { clearerr(files[k].f); error(E_POSITION, z); }
    files[k].way = 0; files[k].column = 0;
    return z;
}
val p_probe(int n)
{
    FILE *f = opened(ARG(0), "r", 0);

    if (f) fclose(f);
    return TRUTH(f);
}
val p_filelength(int n)
{
    FILE *f;
    long x = -1;

    element8(ARG(1));
    outend(); fflush(0);
    f = opened(ARG(0), "r", 0);
    if (!f) return NIL;
    if (!fseek(f, 0L, SEEK_END)) x = ftell(f);
    fclose(f);
    return x < 0 ? NIL : integer(x);
}

/* ------------------------------------------------------------------ questions, and the standard ones */
static int can(val s, int what) { return ISTYPE(s, T_STREAM) && FLAGS(s) & what; }
val p_streamp(int n) { return TRUTH(ISTYPE(ARG(0), T_STREAM)); }
val p_openp(int n) { return TRUTH(ISTYPE(ARG(0), T_STREAM) && !can(ARG(0), S_CLOSED)); }
val p_inputp(int n) { return TRUTH(can(ARG(0), S_IN)); }
val p_outputp(int n) { return TRUTH(can(ARG(0), S_OUT)); }
val p_stdin(int n) { return fetch(standard[0], S_VALUE); }
val p_stdout(int n) { return fetch(standard[1], S_VALUE); }
val p_stderr(int n) { return fetch(standard[2], S_VALUE); }
val p_standard(int n)                   /* (%standard k stream): can it be that one? */
{
    val s = thestream(ARG(1));

    if (!can(s, ARG(0) == NUM(0) ? S_IN : S_OUT)) error(ARG(0) == NUM(0) ? E_NOTIN : E_NOTOUT, s);
    return s;
}

/* ------------------------------------------------------------------ format */
static val done(void) { outend(); return NIL; }
static void tab(int n) { do outc(' '); while (column < n); }
static val whole8(val v) { if (!integral(v)) error(E_INTEGER, v); return v; }
static int radix(val v)
{
    if (!ISNUM(whole8(v)) || INT(v) < 2 || INT(v) > 36) error(E_RADIX, v);
    return INT(v);
}

val p_print(int n) { output(p_stdout(0)); print(ARG(0), 1); outc('\n'); outend(); return ARG(0); }
val p_princ(int n) { output(p_stdout(0)); print(ARG(0), 0); outend(); return ARG(0); }
val p_formatchar(int n)
{
    check(ARG(0), S_OUT, 0);
    if (!ISCHAR(ARG(1))) error(E_CHAR, ARG(1));
    outto(ARG(0)); outc(CODEOF(ARG(1)));
    return done();
}
val p_formatfloat(int n)
{
    val v;

    check(ARG(0), S_OUT, 0);
    if (!numeric(ARG(1))) error(E_NUMBER, ARG(1));
    v = tofloat(ARG(1));
    outto(ARG(0)); printnumber(v);
    return done();
}
val p_formatfresh(int n) { output(ARG(0)); if (column) outc('\n'); return done(); }
val p_formatinteger(int n)
{
    int r;

    check(ARG(0), S_OUT, 0);
    whole8(ARG(1)); r = radix(ARG(2));
    outto(ARG(0)); printradix(ARG(1), r);
    return done();
}
val p_formatobject(int n) { output(ARG(0)); print(ARG(1), ARG(2) != NIL); return done(); }
val p_formattab(int n)
{
    val v = ARG(1);

    check(ARG(0), S_OUT, 0);
    whole8(v);
    if (arith(O_JNLT, v, NUM(0)) != NIL) error(E_NEGATIVE, v);
    if (!ISNUM(v)) error(E_TAB, v);
    outto(ARG(0)); tab(INT(v));
    return done();
}

/* The text of s, with its directives. The things for them: at `next` and down from there, n of them; or if that is 0 in the list l. That is the text of an
 * error: there what is not right is written as it is, since it would be an error in telling of one */
void formatted(val s, val *next, int n, val l)
{
    int k, size = INT(fetch(s, O_MORE)), d, some, was, from = 0, end = 0;
    char c, buf[32], *p;                /* the characters from .. end are in buf */
    val v;
#define CHAR(k) { if ((k) < from || (k) >= end) { from = (k); end = from + 32 > size ? size : from + 32; \
    getbig(fetch(s, O_BLOCK) >> 8, fetch(s, O_PLACE) + from, buf, end - from); } c = buf[(k) - from]; }

    for (k = 0; k < size; k++) {
        CHAR(k);
        if (c != '~') {                 /* and all before the next ~ that is in buf */
            p = memchr(buf + (k - from), '~', end - k);
            d = (p ? p - buf + from : end) - k;
            outn(buf + (k - from), d);
            k += d - 1;
            continue;
        }
        was = k;
        for (d = some = 0; ++k < size; some = 1) {
            CHAR(k);
            if (c < '0' || c > '9') break;
            if (d < 1000) d = 10 * d + c - '0';
        }
        if (k == size) c = 0;
        if (c >= 'a' && c <= 'z') c -= 'a' - 'A';
        if (some && c != 'R' && c != 'T') c = 0;
        v = UNBOUND;
        switch (c) {
        case '%': outc('\n'); continue;
        case '&': if (column) outc('\n'); continue;
        case '~': outc('~'); continue;
        case 'T': tab(d); continue;
        case 'R': if (d < 2 || d > 36) { if (next) error(E_RADIX, NUM(d)); break; }
        case 'A': case 'S': case 'B': case 'C': case 'D': case 'G': case 'O': case 'X':
            if (next) { if (!n) error(E_NOTHINGFOR, s); n--; v = *next--; }
            else if (ISPAIR(l)) { v = CAR(l); l = CDR(l); }
        }
        if (v == UNBOUND) {
            if (next) error(E_DIRECTIVE, s);
            for (; was < k; was++) { CHAR(was); outc(c); }
            k--;
            if (was < size) { CHAR(was); outc(c); k++; }
            continue;
        }
        switch (c) {
        case 'A': print(v, 0); continue;
        case 'S': print(v, 1); continue;
        case 'C': if (ISCHAR(v)) { outc(CODEOF(v)); continue; } if (next) error(E_CHAR, v); break;
        case 'G': if (numeric(v)) { printnumber(tofloat(v)); continue; } if (next) error(E_NUMBER, v); break;
        default:
            if (integral(v)) { printradix(v, c == 'B' ? 2 : c == 'O' ? 8 : c == 'X' ? 16 : c == 'D' ? 10 : d); continue; }
            if (next) error(E_INTEGER, v);
        }
        print(v, 1);
    }
}
val p_format(int n)
{
    check(ARG(0), S_OUT, 0);
    if (!ISTYPE(ARG(1), T_STR)) error(E_STRING, ARG(1));
    outto(ARG(0));
    formatted(ARG(1), &ARG(2), n - 2, NIL);
    return done();
}

/* ------------------------------------------------------------------ the time */
static long start;                      /* day and second */
static int startday;
static long last = 1, late = 0;          /* (of p_ticks) */

static long daysecond(int *day, int *part)      /* the second of the day; the day since 1900; how many 60ths of a second */
{
    static int before[12] = { 0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334 };
    byte t[8];

    clocks(t);                          /* year - 1900, month, day, hour, minute, second, 60ths */
    *day = t[0] * 365 + (t[0] - 1) / 4 + before[(t[1] + 11) % 12] + t[2] - 1 + (t[1] > 2 && !(t[0] & 3));
    *part = t[6];
    return (t[3] * 60 + t[4]) * 60L + t[5];
}
val p_universal(int n)
{
    int day, part;
    long s = daysecond(&day, &part);
    val v = arith(O_MUL, integer((unsigned)day), integer(86400L));

    return arith(O_ADD, v, integer(s));
}
val p_ticks(int n)                      /* since the start, in 60ths of a second */
{
    int day, part;
    long s = daysecond(&day, &part);

    s += (unsigned)(day - startday) * 86400L - start;
    s = s * 60 + part + 1 + late;
    if (s < last) { late += last - s; s = last; }       /* somebody has set the clock, or the system has */
    last = s;
    return integer(s);
}
val p_units(int n) { return NUM(60); }

/* for an image: there the files are closed */
void shut(int on)
{
    int k;

    for (k = 3; k < FILES; k++) if (files[k].f) store(files[k].s, O_WHAT, on ? fetch(files[k].s, O_WHAT) | S_CLOSED : fetch(files[k].s, O_WHAT) & ~S_CLOSED);
}

void initstreams(int step)
{
    int k, part;

    if (step == 0) { roots(standard, 3); roots(first, 3); roots(&to, 1); return; }
    if (step == 1) { for (k = 0; k < 3; k++) { first[k] = stream(k ? S_OUT : S_IN, k, NIL); standard[k] = symbol(); } return; }
    files[0].f = stdin; files[1].f = stdout; files[2].f = stderr;
    for (k = 0; k < 3; k++) {
        files[k].s = first[k];
        store(standard[k], S_VALUE, first[k]);
    }
    start = daysecond(&startday, &part);
}
