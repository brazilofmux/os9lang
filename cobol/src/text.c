/* The source: lines, words, COPY; and memory */
#include "cob.h"
#include <far.h>

int pointis = '.';
int tok, tlen, line, comma = 0, debugging = 0, errors = 0;
char tbuf[LONGEST + 2];
jmp_buf again;

#define W(id, s) s,
static char *words[] = {
#include "words.h"
    0 };
#undef W

/* ---------------------------------------------------------------- memory */
#ifndef OS9
static char *blocks[256];
static int nblocks = 0;
int faralloc(void) { blocks[++nblocks] = malloc(8192); return nblocks; }
void farget(int b, unsigned at, void *to, int n) { if (at + n > 8192) abort(); memcpy(to, blocks[b] + at, n); }
void farput(int b, unsigned at, const void *from, int n) { if (at + n > 8192) abort(); memcpy(blocks[b] + at, from, n); }
#endif

#define FARS 8
static int fars[FARS];
static int nfars = 0;
static unsigned farat = 8192;

unsigned keep(char *s, int n)
{
    char c = n;

    if (farat + n + 1 > 8192) {
        if (nfars == FARS || !(fars[nfars] = faralloc())) fatal("there is not enough memory", 0);
        farat = nfars++ ? 0 : 1;                /* (0 is no text) */
    }
    farput(fars[nfars - 1], farat, &c, 1);
    if (n) farput(fars[nfars - 1], farat + 1, s, n);
    farat += n + 1;
    return (unsigned)(nfars - 1) * 8192 + (farat - n - 1);
}

int fetch(unsigned h, char *s)
{
    uchar n;

    farget(fars[h >> 13], h & 8191, &n, 1);
    if (n) farget(fars[h >> 13], (h & 8191) + 1, s, n);
    s[n] = 0;
    return n;
}

#ifdef MESSAGES
/* The texts of the errors are not in the 64K while the program runs: see ../tools/messages.py */
extern char messages[];
extern unsigned messagesize;
static int away[2];
static char *left = 0;                  /* what room can give of the place where they were */

static void putaway(void)
{
    unsigned n = messagesize > 8192 ? 8192 : messagesize;

    if (!(away[0] = faralloc()) || !(away[1] = faralloc())) { away[0] = 0; return; }
    farput(away[0], 0, messages, n);
    if (messagesize > n) farput(away[1], 0, messages + n, messagesize - n);
    left = messages;
}

static char *message(char *s)
{
    static char t[120];
    unsigned at = s - messages, k = 0;

    if (!away[0] || s < messages || at >= messagesize) return s;
    do farget(away[at >> 13], at & 8191, t + k, 1), at++; while (t[k++] && k < sizeof t - 1);
    return t;
}
#endif

void *room(unsigned n)
{
    char *p;

#ifdef MESSAGES
    if (left && n <= messages + messagesize - left) {
        p = left; left += n;
        memset(p, 0, n);
        return p;
    }
#endif
    p = malloc(n);
    if (!p) fatal("there is not enough memory", 0);
    memset(p, 0, n);
    return p;
}

/* for a statement: pieces that stay, and are used again by the next one */
#define PIECE 1024
static struct piece { struct piece *next; long align; char b[PIECE]; } *pieces = 0;
unsigned used = 0;

void *temp(unsigned n)
{
    struct piece **p = &pieces;
    unsigned k;

    n = (n + sizeof(char *) - 1) / sizeof(char *) * sizeof(char *);
    if (n > PIECE) fatal("this statement is too long", 0);
    if (used % PIECE + n > PIECE) used += PIECE - used % PIECE;
    for (k = used / PIECE; k; k--) p = &(*p)->next;
    if (!*p) *p = (struct piece *)room(sizeof(struct piece));
    k = used % PIECE;
    used += n;
    memset((*p)->b + k, 0, n);
    return (*p)->b + k;
}

/* ---------------------------------------------------------------- lines */
#define LINE 400
struct change { struct change *next; char *from, *to; };
static struct file {
    struct file *below;
    struct change *changes;             /* REPLACING */
    char *rest;                         /* what was behind COPY in its line, when another file is read first */
    FILE *f;
    int line;                           /* number of the last one read */
    char ahead[LINE], there, eof;       /* the next one, for it can go on the one before */
    char name[1];
} *file = 0;
#define TEXT (2 * LINE)
static char text[TEXT + 2];             /* the line that is read */
static char *at = text;                 /* the next character */
static int form;                        /* 0: not known yet, 1: columns, 2: free */
static char *copydir;
static int textline;

int errorline = 0;
static void where(void)
{
    fprintf(stderr, "%s:%d: ", file ? file->name : "?", errorline ? errorline : textline);
}

void warn(char *s, char *w)
{
    where();
#ifdef MESSAGES
    s = message(s);
#endif
    if (w && *w) fprintf(stderr, "%s: %s\n", s, w); else fprintf(stderr, "%s\n", s);
    if (++errors >= 12) exit(1);
}

void fatal(char *s, char *w)
{
    warn(s, w);
    exit(1);
}

void error(char *s, char *w)
{
    warn(s, w);
    longjmp(again, 1);
}

/* the next line of the file that is not a comment into to: what is in its columns from 8 on, or all. 0: there is none.
 * 2: it goes on the line before */
static int getline1(char *to)
{
    char raw[LINE];
    int c, n, k, cont, long1;

    for (;;) {
        n = k = 0;
        while ((c = getc(file->f)) != EOF && c != '\n' && c != '\r') {
            if (c == '\t') { do if (n < LINE - 1) raw[n++] = ' '; while (n & 7 && n < LINE - 1); continue; }
            if (c == 26) continue;
            if (n < LINE - 1) raw[n++] = c; else if (c != ' ') k = 1;
        }
        if (c == EOF && !n) return 0;
        file->line++;
        while (n && raw[n - 1] == ' ') n--;
        raw[n] = 0;
        long1 = k;
        for (k = 0; raw[k] == ' '; k++) ;
        if (long1 && form != 1 && raw[k] != '*') { textline = file->line; fatal("this line is too long", 0); }
        if (!raw[k]) continue;
        if (raw[k] == '$' || (raw[k] == '>' && raw[k + 1] == '>')) {    /* only the form is of interest */
            char *p;

            for (p = raw + k; *p; p++) *p = toupper(*p & 255);
            if (strstr(raw + k, "FREE")) form = 2; else if (strstr(raw + k, "FIXED")) form = 1;
            else if (raw[k] == '>') { textline = file->line; fatal("this directive is not known", raw + k); }
            continue;
        }
        if (!form) {                    /* the first line shows it: is there a word where numbers of lines would be? */
            if (raw[k] == '*' && k != 6) continue;
            form = k < 6 && isalpha(raw[k] & 255) ? 2 : 1;
        }
        if (form == 2) {
            if (raw[k] == '*' && raw[k + 1] == '>') continue;
            strcpy(to, raw);
            return 1;
        }
        if (n < 7) continue;
        if (n > 72) { n = 72; while (raw[n - 1] == ' ') n--; raw[n] = 0; if (n < 7) continue; }
        c = raw[6];
        if (c == '*' || c == '/' || (!debugging && (c == 'D' || c == 'd')) || c == '$') continue;
        cont = c == '-';
        strcpy(to, raw + 7);
        for (k = 0; to[k] == ' '; k++) ;
        if (!to[k]) continue;
        return 1 + cont;
    }
}

/* text gets another line behind what is there, with all that it goes on in. 0: the file has no more */
static int moreline(void)
{
    int n, q, k;
    char *p;

    if (!file->there && !file->eof) file->there = getline1(file->ahead);
    if (!file->there) { file->eof = 1; return 0; }
    n = strlen(text);
    if (n) text[n++] = ' ';
    if (n + strlen(file->ahead) >= TEXT) fatal("this line is too long", 0);
    strcpy(text + n, file->ahead);
    textline = file->line;
    while ((file->there = getline1(file->ahead)) == 2) {
        for (q = 0, p = text; *p; p++) if (q) { if (*p == q) q = 0; } else if (*p == '"' || *p == '\'') q = *p;
        k = p - text - n;
        for (; q && k < 65; k++) *p++ = ' ';            /* a literal: it goes on to column 72 */
        for (k = 0; file->ahead[k] == ' '; k++) ;
        if (q && file->ahead[k] == q) k++;
        else if (!q && p - text - n == 65 && (p[-1] == '"' || p[-1] == '\'') && file->ahead[k] == p[-1] && file->ahead[k + 1] == p[-1]) k++;     /* two that stand for one, on two lines */
        if (p - text + strlen(file->ahead + k) >= TEXT) fatal("this line is too long", 0);
        strcpy(p, file->ahead + k);
        textline = file->line;
    }
    if (!file->there) file->eof = 1;
    return 1;
}

/* ---- REPLACING. The next word of a text, as COPY sees them: *p is where it begins, the result where it ends */
#define SPLITS(p) ((*(p) == '.' || *(p) == ',' || *(p) == ';') && ((p)[1] == ' ' || !(p)[1]))
static char *textword(char **p)
{
    char *s = *p;
    int q;

    while (*s == ' ' || (*s != '.' && SPLITS(s))) s++;
    *p = s;
    if (!*s) return s;
    if (*s == '(' || *s == ')' || *s == ':' || SPLITS(s)) return s + 1;
    while (*s && *s != ' ' && *s != '(' && *s != ')' && *s != ':' && !SPLITS(s)) {
        q = *s++;
        if (q == '"' || q == '\'') { while (*s && *s != q) s++; return *s ? s + 1 : s; }
    }
    return s;
}

static int sameword(char *a, char *e, char *b, char *f)
{
    int q = 0;

    if (e - a != f - b) return 0;
    for (; a < e; a++, b++) {
        if (*a == '"' || *a == '\'') q = 1;
        if (*a != *b && (q || toupper(*a & 255) != toupper(*b & 255))) return 0;
    }
    return 1;
}

/* does the text from p on begin with the words of c? Where they end; 0: no. More lines are read for it */
static char *matches(char *p, struct change *c)
{
    char *f = c->from, *e, *g;

    for (;;) {
        g = textword(&f);
        if (f == g) return p;
        e = textword(&p);
        while (p == e && moreline()) e = textword(&p);
        if (!sameword(p, e, f, g)) return 0;
        p = e; f = g;
    }
}

static void replacing(struct change *all)
{
    struct change *c;
    char *p = text, *e;
    int n;

    for (;;) {
        e = textword(&p);
        if (p == e) return;
        for (c = all; c; c = c->next) {
            char *m = matches(p, c);

            if (!m) continue;
            n = strlen(c->to);
            if (strlen(text) + n - (m - p) >= TEXT) fatal("this line is too long", 0);
            memmove(p + n, m, strlen(m) + 1);
            memcpy(p, c->to, n);
            e = p + n;
            break;
        }
        p = e;
    }
}

/* text = the next line of the source */
static int newline(void)
{
    struct file *f;

    if (!file) return 0;
    *(at = text) = 0;
    if (!moreline()) {
        if (file->f) fclose(file->f);
        file->f = 0;
        if (!file->below) return 0;     /* (its name is still needed) */
        file = file->below;
        strcpy(text, file->rest);       /* back in the line with COPY */
        return 1;
    }
    for (f = file; f; f = f->below) if (f->changes) replacing(f->changes);
    return 1;
}

static int tryopen(char *dir, char *name, char *ending)
{
    char s[100];
    FILE *f;
    struct file *n;

    if (strlen(name) + strlen(ending) + (dir ? strlen(dir) : 0) > 97) return 0;
    *s = 0;
    if (dir) { strcpy(s, dir); strcat(s, "/"); }
    strcat(s, name); strcat(s, ending);
    f = fopen(s, "r");
    if (!f) return 0;
    n = (struct file *)room(sizeof(struct file) + strlen(s));
    strcpy(n->name, s);
    n->f = f; n->below = file;
    file = n;
    return 1;
}

void source(char *name, int f, char *dir)
{
    form = f; copydir = dir;
#ifdef MESSAGES
    putaway();
#endif
    if (!tryopen(0, name, "")) { fprintf(stderr, "cobol: cannot open %s\n", name); exit(1); }
}

/* ---------------------------------------------------------------- words */
static int picnext = 0, skipping = 0;
static char *began;                     /* where the word begins */

static int wordtoken(void)
{
    int a = 0, b = W_last - T_WORDS - 2, m, c;

    while (a <= b) {
        m = (a + b) / 2;
        c = strcmp(tbuf, words[m]);
        if (c == 0) return T_WORDS + 1 + m;
        if (c < 0) b = m - 1; else a = m + 1;
    }
    return T_NAME;
}

int reserved(char *w) { strcpy(tbuf, w); return wordtoken() != T_NAME; }

#define ISNAME(c) (isalnum(c) || (c) == '-' || (c) == '_')

static int scan(void)
{
    int c, n = 0, q, k;
    char *p;

    comma = 0;
    for (;;) {
        while (*at == ' ' || (!picnext && ((*at == ',' && !(pointis == ',' && isdigit(at[1] & 255))) || *at == ';'))) if (*at++ != ' ') comma = 1;
        if (*at && !(*at == '*' && at[1] == '>')) break;
        if (!newline()) return T_END;
    }
    began = at;
    line = file->below ? 0 : textline;
    c = *at & 255;
    if (picnext) {
        while (*at && *at != ' ' && !((*at == '.' || *at == ',' || *at == ';') && (at[1] == ' ' || !at[1]))) { if (n == LONGEST) fatal("this picture is too long", 0); tbuf[n++] = toupper(*at++ & 255); }
        tbuf[tlen = n] = 0;
        if (n == 2 && tbuf[0] == 'I' && tbuf[1] == 'S') return scan();
        picnext = 0;
        return T_STR;
    }
    if (c == '"' || c == '\'') {
        q = c;
        for (at++; ; at++) {
            if (!*at) { if (skipping) break; tbuf[n > 20 ? 20 : n] = 0; fatal("a literal without its end", tbuf); }
            if (*at == q) { if (at[1] == q) at++; else break; }
            if (n == LONGEST) fatal("this literal is too long", 0);
            tbuf[n++] = *at;
        }
        if (*at) at++;
        tbuf[tlen = n] = 0;
        return T_STR;
    }
    if (isdigit(c) || (c == pointis && isdigit(at[1] & 255))) {
        for (p = at; isdigit(*p & 255); p++) ;
        if (!ISNAME(*p & 255) || c == pointis) {
            if (*p == pointis && isdigit(p[1] & 255)) for (p++; isdigit(*p & 255); p++) ;
            for (; at < p; at++) if (n < LONGEST) tbuf[n++] = *at == ',' ? '.' : *at;
            tbuf[tlen = n] = 0;
            return T_NUM;
        }
    }
    if (ISNAME(c) && c != '-') {
        for (; ISNAME(*at & 255); at++) if (n < 60) tbuf[n++] = toupper(*at & 255); else if (!skipping) fatal("this name is too long", 0);
        while (n > 1 && tbuf[n - 1] == '-') { n--; at--; }
        tbuf[tlen = n] = 0;
        if (n == 1 && *tbuf == 'X' && (*at == '"' || *at == '\'')) {    /* X"0D" */
            c = *at; n = 0;
            for (at++; *at && *at != c; at++) {
                k = toupper(*at & 255);
                k = isdigit(k) ? k - '0' : k >= 'A' && k <= 'F' ? k - 'A' + 10 : -1;
                if (k < 0 || n >= 2 * LONGEST) fatal("this is no hexadecimal literal", 0);
                if (n & 1) tbuf[n >> 1] |= k; else tbuf[n >> 1] = k << 4;
                n++;
            }
            if (*at) at++;
            if (n & 1) fatal("this is no hexadecimal literal", 0);
            tbuf[tlen = n >> 1] = 0;
            return T_STR;
        }
        return wordtoken();
    }
    if ((c == '-' || c == '+') && at > text && at[-1] == ' ' && at[1] != ' ') comma |= 2;
    at++;
    tbuf[0] = c; tbuf[1] = 0; tlen = 1;
    switch (c) {
    case '*': if (*at == '*') { at++; return T_POWER; } return c;
    case '=': if (*at == '=') { at++; return T_PSEUDO; } return c;
    case '>': if (*at == '=') { at++; return T_GE; } return c;
    case '<': if (*at == '=') { at++; return T_LE; } if (*at == '>') { at++; return T_NE; } return c;
    case '.': case '+': case '-': case '/': case '(': case ')': case ':': case '&': return c;
    }
    if (!skipping) error("this character cannot be here", tbuf);
    return c;
}

/* ---- COPY */
/* a text for REPLACING: ==some words==, or the word that is there. t: what scan said; and the next one */
static char *pseudo(int *t)
{
    char s[TEXT + 1], *p;
    int n = 0;

    if (*t == T_PSEUDO) {
        for (;;) {
            if (!*at) { if (!newline()) error("== is missing", 0); if (n) s[n++] = ' '; continue; }
            if (*at == '=' && at[1] == '=') break;
            if (n < TEXT - 2) s[n++] = *at;
            at++;
        }
        at += 2;
    } else {
        if (*t <= 0) error("a word is missing", 0);
        for (p = began; p < at; p++) s[n++] = *p;
    }
    while (n && s[n - 1] == ' ') n--;
    s[n] = 0;
    for (p = s; *p == ' '; p++) ;
    *t = scan();
    return strcpy((char *)room(strlen(p) + 1), p);
}

static void copy(void)
{
    char name[LONGEST + 2], dir[62];
    char *d = 0;
    int t = scan(), c;
    static char *endings[] = { "", ".cpy", ".CPY", ".cbl", ".cob", 0 };
    struct change *n, *first = 0, **p = &first;
    struct file *old = file;

    if (t != T_NAME && t != T_STR && t <= T_WORDS) error("COPY of what?", 0);
    strcpy(name, tbuf);
    if (t != T_STR) for (c = 0; name[c]; c++) name[c] = tolower(name[c] & 255);
    t = scan();
    if (t == W_OF || t == W_IN) { scan(); strncpy(dir, tbuf, 60); dir[60] = 0; d = dir; t = scan(); }
    if (t == W_REPLACING) {
        t = scan();
        while (t != '.' && t != T_END) {
            n = (struct change *)room(sizeof(struct change));
            n->from = pseudo(&t);
            if (t != W_BY || !*n->from) error("BY is missing", 0);
            t = scan();
            n->to = pseudo(&t);
            *p = n; p = &n->next;
        }
    }
    if (t != '.') error("a period is missing after COPY", tbuf);
    file->rest = strcpy((char *)room(strlen(at) + 1), at);      /* read when the other file has ended */
    for (c = 0; endings[c]; c++) if (tryopen(d, name, endings[c]) || (!d && copydir && tryopen(copydir, name, endings[c]))) break;
    if (file == old) fatal("cannot open what COPY names", name);
    file->changes = first;
    *(at = text) = 0;
}

/* Words that were looked at before their time. Only behind NOT: the text of a long literal is cut off there */
static struct { int tok, len, line; char s[62]; } ahead[2];
static int nahead = 0;

void next(void)
{
    if (nahead) {
        tok = ahead[0].tok; tlen = ahead[0].len; line = ahead[0].line;
        strcpy(tbuf, ahead[0].s);
        ahead[0] = ahead[1];
        nahead--;
        return;
    }
    while ((tok = scan()) == W_COPY && !skipping) copy();
}

/* NOT is here: does it begin the phrase of this statement, or that of one around it? The word behind it, and behind ON or AT, says it. */
int notphrase(int t, char *a, char *b)
{
    char s[LONGEST + 2];
    int l = tlen, at1 = line, k;

    if (tok != W_NOT) return 0;
    strcpy(s, tbuf);
    for (k = 0; k < 2; k++) {
        if (k == nahead) {
            while ((tok = scan()) == W_COPY && !skipping) copy();
            ahead[k].tok = tok; ahead[k].line = line;
            ahead[k].len = tlen > 60 ? 60 : tlen;
            memcpy(ahead[k].s, tbuf, ahead[k].len); ahead[k].s[ahead[k].len] = 0;
            nahead++;
        }
        if (ahead[k].tok != W_ON && ahead[k].tok != W_AT) break;
    }
    tok = W_NOT; tlen = l; line = at1; strcpy(tbuf, s);
    if (k == 2) return 0;
    if (ahead[k].tok != T_NAME) return ahead[k].tok == t;
    return (a && strcmp(ahead[k].s, a) == 0) || (b && strcmp(ahead[k].s, b) == 0);
}

int have(int t)
{
    if (tok != t) return 0;
    next();
    return 1;
}

void want(int t, char *what)
{
    if (tok != t) error(what, tok == T_END ? "the end of the file" : tbuf);
    next();
}

void skipto(int a, int b, int c, int d)
{
    skipping = 1;
    while (tok != T_END && tok != a && tok != b && tok != c && tok != d) next();
    skipping = 0;
}

void picword(void)
{
    picnext = 1;
    next();
}
