/* What is written goes elsewhere, too: the file of SET ALTERNATE, the printer, a file for one command. And text files: TYPE,
 * COPY FILE, COPY TO and APPEND FROM with SDF and DELIMITED */
#include "xb.h"
#include "table.h"
#include "screen.h"
#include "scope.h"
#include "text.h"
#include "memo.h"

#define TWO(k) ((s[k] - '0') * 10 + s[k + 1] - '0')

#ifdef OS9
#define PRINTER "/p"
#else
#define PRINTER "printer.prn"
#endif
#define CR 13
#define LF 10

byte sinks = 0;                         /* is there more than the screen? */
byte device = 0;                        /* SET DEVICE TO PRINT */
byte console = 1, printing = 0;         /* SET CONSOLE, SET PRINT */
int margin = 0, prow = 0, pcol = 0;
static byte alternating = 0, once = 0, fresh = 1, owed = 0;     /* once: 1 TO PRINT, 2 TO FILE; owed: the end of a line that was typed */
static FILE *alternate = 0, *paper = 0, *tofile = 0;
static char *printer = 0;

static void now1(void) { sinks = !console || once || (alternating && alternate) || printing; }

static void good(FILE *f) { if (ferror(f)) { clearerr(f); error(E_WRITE); } }

/* ---------------------------------------------------------------- the printer */
static FILE *thepaper(void)
{
    if (!paper) {
        paper = fopen(printer ? printer : PRINTER, "w");
        if (!paper) { once = printing = device = 0; now1(); error(E_PRINTER); }
    }
    return paper;
}
static void onpaper(char *s, int n)
{
    FILE *f = thepaper();
    int k;

    if (fresh) { for (k = 0; k < margin; k++) putc(' ', f); fresh = 0; }
    fwrite(s, 1, n, f); pcol += n;
}
static void paperline(void) { FILE *f = thepaper(); putc('\n', f); fresh = 1; prow++; pcol = 0; good(f); }
void eject(void) { FILE *f = thepaper(); putc(12, f); fresh = 1; prow = pcol = 0; good(f); }

/* @ row, column SAY on paper */
void paperat(int r, int c, char *s, int n)
{
    FILE *f;

    if (r < prow) eject();
    while (r > prow) paperline();
    if (c < pcol) {                     /* back in the same line */
        f = thepaper();
#ifdef OS9
        for (; pcol > c; pcol--) putc(8, f);    /* (a CR would be followed by a LF) */
#else
        putc('\r', f); fresh = 1; pcol = 0;
#endif
    }
    while (pcol < c) onpaper(" ", 1);
    onpaper(s, n);
}

/* ---------------------------------------------------------------- all of them */
void othersline(void)
{
    owed = 0;
    if (alternating && alternate) { putc('\n', alternate); good(alternate); }
    if (once & 2) { putc('\n', tofile); good(tofile); }
    if (printing || once & 1) paperline();
}
void otherspage(void)
{
    if (alternating && alternate) putc(12, alternate);
    if (once & 2) putc(12, tofile);
    if (printing || once & 1) eject();
}
void others(char *s, int n)
{
    if (owed) othersline();
    if (alternating && alternate) fwrite(s, 1, n, alternate);
    if (once & 2) fwrite(s, 1, n, tofile);
    if (printing || once & 1) onpaper(s, n);
}
void echoed(char *s) { if (sinks) { others(s, strlen(s)); owed = 1; } }
void flushothers(void) { if (alternate) fflush(alternate); if (paper) fflush(paper); }

/* TO PRINT, TO FILE name: is it next? Until usual() is called */
int whereto(void)
{
    char *was = p, f[80];

    if (!word("TO")) return 0;
    if (word("PRINTER")) { thepaper(); once |= 1; }
    else if (word("FILE")) {
        filename(f, ".txt");
        if (!*f || once & 2) wrong(E_SYNTAX, p);
        if (!mayreplace(f)) error(E_CREATE);
        if (!(tofile = fopen(f, "w"))) error(E_CREATE);
        once |= 2;
    } else { p = was; return 0; }
    now1();
    return 1;
}
void usual(int quiet)
{
    int bad = 0;

    if (once & 2) { bad = ferror(tofile); if (fclose(tofile)) bad = 1; }
    once = 0; now1(); if (quiet) memotidy();
    if (bad && !quiet) error(E_WRITE);
}

static int onoff(void) { int k = word("ON"); if (!k && !word("OFF")) wrong(E_PHRASE, p); return k; }

void closealternate(void)
{
    int bad;

    if (!alternate) return;
    bad = ferror(alternate); if (fclose(alternate)) bad = 1;
    alternate = 0; now1();
    if (bad) error(E_WRITE);
}

/* SET ALTERNATE, CONSOLE, DEVICE, MARGIN, PRINT, PRINTER: 0: it is none of them */
int setothers(void)
{
    char f[80];
    int k;

    if (word("ALTERNATE")) {
        if (!word("TO")) alternating = onoff();
        else {
            skip(); *f = 0; if (*p) filename(f, ".txt");
            k = word("ADDITIVE"); lineend();
            closealternate();
            if (*f && (k || mayreplace(f)) && !(alternate = fopen(f, k ? "a" : "w"))) error(E_CREATE);
        }
    } else if (word("CONSOLE")) console = onoff();
    else if (word("DEVICE")) {
        word("TO");
        if (word("SCREEN")) device = 0; else if (word("PRINTER")) device = 1; else wrong(E_PHRASE, p);
    } else if (word("MARGIN")) {
        word("TO"); k = integer(eval('N'));
        if (k < 0 || k > 254) error(E_ARGUMENT);
        margin = k;
    } else if (word("PRINT") || word("PRINTER")) {
        if (word("TO")) {
            skip(); *f = 0; if (*p) { filename(f, ""); if (*f != '/' && !strchr(f, '.')) strcat(f, ".prn"); }
            lineend();
            if (paper) { k = fclose(paper); paper = 0; if (k) error(E_WRITE); }
            if (printer) { free(printer); printer = 0; }
            if (*f) { if (!(printer = malloc(strlen(f) + 1))) error(E_MEMORY); strcpy(printer, f); }
            fresh = 1; prow = pcol = 0;
        } else if ((printing = onoff())) thepaper();
    } else return 0;
    now1();
    return 1;
}
void closeothers(void) { closealternate(); if (paper) { fclose(paper); paper = 0; } }

/* ---------------------------------------------------------------- reading text: lines may end as here, or as on other computers */
static byte wascr;
int nextchar(FILE *f)               /* a character, '\n' at a line's end, or EOF */
{
    int k = getc(f);

    if (k == LF && wascr) k = getc(f);
    wascr = k == CR;
    return k == CR || k == LF ? '\n' : k == 0x1a ? EOF : k;
}
FILE *readtext(char *file)
{
    FILE *f = fopen(file, "r");

    if (!f) error(E_NOFILE);
    wascr = 0;
    return f;
}

/* an error must not leave the file open */
static void guarded(FILE *f, void (*what)(FILE *f))
{
    jmp_buf now, *old = home;
    int bad = 0;

    home = &now;
    if (setjmp(now)) bad = failed; else what(f);
    home = old;
    if (ferror(f) && !bad) bad = E_WRITE;
    if (fclose(f) && !bad) bad = E_WRITE;
    if (bad) error(bad);
}

static void typing(FILE *f)
{
    char buf[80];
    int k, n = 0, at = 0, some = 0;

    newline();
    while ((k = nextchar(f)) != EOF) {
        checkbreak();
        some = k != '\n';
        if (some) do { buf[n++] = k == '\t' ? ' ' : k; at++; if (n == 80) { out(buf, n); n = 0; } } while (k == '\t' && at & 7);
        else { out(buf, n); newline(); n = at = 0; }
    }
    if (some) { out(buf, n); newline(); }
}
void type1(void)
{
    char f[80];

    filename(f, ".txt"); whereto(); lineend();
    guarded(readtext(f), typing);
    usual(0);
}

static FILE *from1;
static void copying(FILE *f) { int k; while ((k = getc(from1)) != EOF) putc(k, f); }
void copyfile(void)                     /* COPY FILE a TO b */
{
    char f[80], t[80];
    FILE *o;

    filename(f, "");
    if (!word("TO")) wrong(E_SYNTAX, p);
    filename(t, ""); lineend();
    if (!strcmp(f, t)) error(E_OPEN);
    theopen(f, -1); theopen(t, -1);
    if (!mayreplace(t)) return;
    from1 = readtext(f);
    if (!(o = fopen(t, "w"))) { fclose(from1); error(E_CREATE); }
    guarded(o, copying);
    fclose(from1);
}

/* ---------------------------------------------------------------- SDF, DELIMITED */
static struct { byte sdf, quote, between; byte *map; int m; i32 n; } how;

/* TYPE SDF, DELIMITED WITH ...: is it next? */
int textform(void)
{
    char *was = p;

    word("TYPE");
    if (word("SDF")) { how.sdf = 1; return 1; }
    if (!word("DELIMITED")) { p = was; return 0; }
    how.sdf = 0; how.quote = '"'; how.between = ',';
    if (word("WITH")) {
        skip();
        if (word("BLANK")) { how.quote = 0; how.between = ' '; }
        else if (*p) {
            was = p;
            if ((*p == '"' || *p == '\'') && p[1] && p[1] != ' ' && p[2] == *p) { how.quote = p[1]; p += 3; }     /* "'" */
            else how.quote = *p++;
            if (*p && *p != ' ') wrong(E_PHRASE, was);
        }
    }
    return 1;
}

static void writing(FILE *f)
{
    struct area *a = here;
    int k, i, n;
    char *s;

    for (begin(ALL); another(); how.n++) {
        load(a);
        for (k = i = 0; k < how.m; k++) {
            struct field *x = a->f + how.map[k];
            s = a->buf + x->at; n = x->len;
            if (x->type == 'M') continue;
            if (how.sdf) {
                if (x->type == 'L') putc(strchr("TtYy", *s) ? 'T' : 'F', f); else fwrite(s, 1, n, f);
                continue;
            }
            if (i++) putc(how.between, f);
            while (n && s[n - 1] == ' ') n--;
            if (x->type != 'C') while (n && *s == ' ') { s++; n--; }
            else if (how.quote) putc(how.quote, f);
            fwrite(s, 1, n, f);
            if (x->type == 'C' && how.quote) putc(how.quote, f);
        }
        putc('\n', f); good(f);
    }
}
i32 copytext(char *file, byte *map, int m)
{
    FILE *f;

    theopen(file, -1);
    if (!(f = fopen(file, "w"))) error(E_CREATE);
    how.map = map; how.m = m; how.n = 0;
    guarded(f, writing);
    return how.n;
}

/* n characters as they are in the file, for field k. Nothing: it stays blank */
static void fromtext(struct area *a, int k, char *s, int n)
{
    struct field *x = a->f + k;
    struct value v;
    char *to = a->buf + x->at;

    if (x->type != 'C') { while (n && *s == ' ') { s++; n--; } while (n && s[n - 1] == ' ') n--; }
    if (!n) return;
    v.dec = v.len = 0;
    switch (v.t = x->type) {
    case 'C': v.u.s = s; v.len = n; break;
    case 'N':
        {
            char b[132];
            readnumber(s, n, &v); writenumber(&v, x->len, x->dec, b);
            touch(a); memcpy(to, b, x->len); a->dirty = a->changed = 1;     /* (stars if it does not fit) */
            return;
        }
    case 'L':
        if (strchr("TtYy", *s)) *to = 'T'; else if (strchr("FfNn", *s)) *to = 'F';
        return;
    case 'D':
        for (k = 0; k < n && isdigit(s[k] & 255); k++) ;
        if (k == 8 && n == 8) v.u.l = daynumber(TWO(0) * 100 + TWO(2), TWO(4), TWO(6)); else v.u.l = readdate(s, n);
        k = x - a->f;
        break;
    default: return;
    }
    putfield(a, k, &v);
}

static void adding(FILE *f)
{
    struct area *a = here;
    char buf[LONGEST + 1];
    int c, k, n, quote;

    c = nextchar(f);
    while (c != EOF) {
        checkbreak();
        appendblank(a);
        for (k = 0; k < a->fields && c != '\n' && c != EOF; k++) {
            if (a->f[k].type == 'M') continue;
            n = 0;
            if (how.sdf) for (; n < a->f[k].len && c != '\n' && c != EOF; c = nextchar(f)) buf[n++] = c;
            else {
                if (how.between == ' ') while (c == ' ') c = nextchar(f);
                quote = c == how.quote && c;
                if (quote) c = nextchar(f);
                for (; c != '\n' && c != EOF && c != (quote ? how.quote : how.between); c = nextchar(f)) if (n < LONGEST) buf[n++] = c;
                while (c != '\n' && c != EOF && c != how.between) c = nextchar(f);
                if (c == how.between) c = nextchar(f);
            }
            load(a); fromtext(a, k, buf, n);
        }
        while (c != '\n' && c != EOF) c = nextchar(f);
        if (c == '\n') c = nextchar(f);
        if (wanted()) how.n++; else takeback(a);
    }
}
i32 appendtext(char *file)
{
    how.n = 0;
    guarded(readtext(file), adding);
    return how.n;
}
