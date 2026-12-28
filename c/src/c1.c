/* c1: compiles C to P-code for crun.   c1 prog.c prog.p
 *
 * It reads the source once. An expression becomes a tree of nodes, then code. All of it is
 * written so that c1 can compile itself: an int has 16 bits there, so what may need more is a
 * long. ../docs/design.md says more, ../engine/pcode.txt has the instructions.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stddef.h>

typedef unsigned char uchar;

/* ---------------------------------------------------------------- types */
enum { VOID, CHAR, UCHAR, INT, UINT, LONG, ULONG, FLOAT, DOUBLE, PTR, ARRAY, FUNC, STRUCT };        /* in this order */

struct type {
    uchar kind;
    uchar known;                /* a struct whose fields were given; a function with parameters given */
    uchar dots;                 /* a function with ...; any other: const, a copy whose "to" is the type without it, but for a pointer */
    uchar isunion;
    unsigned size;              /* 0: not known */
    struct type *to;            /* what a pointer points to, elements, a function's result */
    struct type *ptr;           /* the pointer to this type, once there is one */
    struct sym *list;           /* fields, or parameters */
};

/* --------------------------------------------------------------- names */
enum { GLOBAL, LOCAL, FUNCT, ENUMC, TYPEDEF, FIELD, TAG };

struct sym {
    struct sym *next;           /* the one declared before; a list's next */
    struct type *type;
    struct name *name;
    uchar kind;
    uchar given;                /* bits. 1: defined, 2: a pointer to it, 4: its values, 8: static, 16: "real" counts, 32: register.
                                 * A bit field: its lowest bit * 16 + how many it has; 0: a whole field */
    int val;                    /* a place in the frame or struct, a number, a constant */
    /* the rest is there only in functions and for tags: SMALL is without it */
    struct sym *outer;          /* what the name was outside; a tag's: the tag before it */
    struct sym *real;           /* one declared in a block: the function or variable itself */
};

#define SMALL offsetof(struct sym, outer)

struct name {                   /* every word in the source, once */
    struct name *next;
    struct sym *sym;            /* if it is a macro, that is here, and the symbol there */
    uchar key;                  /* a keyword's token, and MACRO; VALUE: a constant of an enum outside of functions, and
                                 * sym is just its value: there may be hundreds */
    char s[1];
};

/* ------------------------------------------------------------ expressions */
enum { N_CON, N_REAL, N_ADR, N_IND, N_HOLE,
    N_ADD, N_SUB, N_MUL, N_DIV, N_DIVU, N_MOD, N_MODU, N_AND, N_OR, N_XOR, N_SHL, N_SHR, N_SHRU,
    N_EQ, N_NE, N_LT, N_LE, N_GT, N_GE, N_LTU, N_LEU, N_GTU, N_GEU,
    N_NEG, N_COM, N_NOT, N_ADDV, N_SUBV, N_MULV, N_NEGV, N_RNG, N_CAST,
    N_ANDAND, N_OROR, N_COND, N_COMMA, N_FIRST, N_ASG, N_OPASG, N_PRE, N_POST, N_CALL, N_ARG };

struct node {
    uchar op;
    struct type *t;
    struct node *l, *r;
    struct sym *s;              /* an address: the variable's, 0 for one on the frame */
    long val;                   /* N_IND: of a bit field, "given" */
};

/* N_REAL, a constant: l points to its value. N_FIRST: l, whose value it is, and then r.
 * With -g: N_ADDV to N_NEGV: an int that must fit; N_RNG: the index l, which must be below val */
#define real(n) (*(double *)(n)->l)

/* --------------------------------------------------------------- tokens */
enum { T_END = 128, T_NUM, T_STR, T_ID,
    T_INC, T_DEC, T_ARROW, T_SHL, T_SHR, T_LE, T_GE, T_EQ, T_NE, T_ANDAND, T_OROR, T_DOTS,
    T_ADDA, T_SUBA, T_MULA, T_DIVA, T_MODA, T_ANDA, T_ORA, T_XORA, T_SHLA, T_SHRA,
    K_AUTO, K_BREAK, K_CASE, K_CHAR, K_CONST, K_CONTINUE, K_DEFAULT, K_DO, K_DOUBLE, K_ELSE,
    K_ENUM, K_EXTERN, K_FLOAT, K_FOR, K_GOTO, K_IF, K_INT, K_LONG, K_REGISTER, K_RETURN,
    K_SHORT, K_SIGNED, K_SIZEOF, K_STATIC, K_STRUCT, K_SWITCH, K_TYPEDEF, K_UNION, K_UNSIGNED,
    K_VOID, K_VOLATILE, K_WHILE };

static char *keywords[] = { "auto", "break", "case", "char", "const", "continue", "default", "do",
    "double", "else", "enum", "extern", "float", "for", "goto", "if", "int", "long", "register",
    "return", "short", "signed", "sizeof", "static", "struct", "switch", "typedef", "union",
    "unsigned", "void", "volatile", "while", 0 };

/* A character constant's value. OS-9 ends a line with 13, so that is \n */
#define NEWLINE 13
#define RETURN 10

#define STRMAX 1000             /* a string, with those after it */
#define HASH 64
#ifndef POOL
#define POOL 1000000            /* (compiled by itself, it takes what there is) */
#endif
#define SPARE 2000              /* but for the files' buffers */
#ifndef STACK
#define STACK 3000              /* and this */
#endif

static FILE *out;
static int ch;                  /* the next character */
static int line = 1;
static int tok;
static unsigned long numval;
static double numreal;          /* or this, */
static struct type *numtype;    /* and its type */
static struct name *id;
static char str[STRMAX + 1];    /* a string or a word */
static int slen;

static void fail(char *msg, char *what);

/* Memory: what stays grows up, what goes when a statement or a block ends grows down */
#define ALIGN (sizeof(char *))
static char *permp, *tempp, *poolend;

#ifdef OS9
char *_sbrk(int n);
#endif

static void getpool(void)
{
#ifdef OS9
    char *spare = malloc(SPARE);

    permp = _sbrk(0);
    _sbrk((char *)&spare - STACK - permp);
    tempp = poolend = _sbrk(0);
    free(spare);
#else
    permp = malloc(POOL);
    tempp = poolend = permp + POOL;
#endif
    if (!permp) exit(1);
}

static char *perm(unsigned n)
{
    char *p = permp;

    n = (n + ALIGN - 1) / ALIGN * ALIGN;
    if ((unsigned long)(tempp - permp) < n) fail("the program is too large", 0);
    permp += n;
    return memset(p, 0, n);
}

static char *temp(unsigned n)
{
    n = (n + ALIGN - 1) / ALIGN * ALIGN;
    if ((unsigned long)(tempp - permp) < n) fail("the program is too large", 0);
    tempp -= n;
    return memset(tempp, 0, n);
}

static void release(char *to)
{
#ifndef OS9
    memset(tempp, 0x55, to - tempp);            /* so that what is used after that is noticed */
#endif
    tempp = to;
}

/* ---------------------------------------------------------------- words */
static struct name *names[HASH];

/* The words that came with one function or declaration are no longer needed after it if they mean nothing then, as those of its
 * variables. Their places are for later words: "dead" has them. keep(n): something points to n */
#define BORN 64
static struct name *born[BORN], *dead;
static int nborn = 0;

static unsigned bucket(char *s)
{
    unsigned h = 0;

    while (*s) h = h * 5 + *s++;
    return h & (HASH - 1);
}

static struct name *word(char *s)
{
    unsigned h = bucket(s), size;
    struct name *n, **p;

    for (n = names[h]; n; n = n->next)
        if (strcmp(n->s, s) == 0) return n;
    size = strlen(s);
    for (p = &dead; *p && strlen((*p)->s) < size; p = &(*p)->next) ;
    n = *p;
    if (n) { *p = n->next; n->sym = 0; }
    else n = (struct name *)perm(sizeof(struct name) + size);
    strcpy(n->s, s);
    n->next = names[h];
    names[h] = n;
    if (nborn < BORN) born[nborn++] = n;
    return n;
}

static void keep(struct name *n)
{
    int k;

    for (k = 0; k < nborn; k++) if (born[k] == n) { born[k] = born[--nborn]; return; }
}

static void bury(void)
{
    struct name *n, **p;

    while (nborn) {
        n = born[--nborn];
        if (n->key || n->sym || n == id) continue;
        for (p = &names[bucket(n->s)]; *p != n; p = &(*p)->next) ;
        *p = n->next;
        n->next = dead;
        dead = n;
    }
}

/* ---------------------------------------------------------------- what is read
 *
 * Files, and on top of them the texts of macros. Text ends with SEP, a blank that # does not
 * show; PAINT before a word says that it is not to be replaced any more. In the text of a macro
 * PARAM, RAW and SHOW and a byte stand for a parameter: replaced first, as it is, or as a string.
 */
enum { PAINT = 1, PARAM, RAW, SHOW, SEP };

#define VALUE 1
#define MACRO 64                /* (no keyword's token has this bit) */

struct macro {
    struct sym *sym;
    int params;                 /* -1: there is no (; -2: __LINE__, -3: __FILE__, -4: __DATE__, -5: __TIME__ */
    uchar on;                   /* its text is being read */
    char text[1];
};

static struct macro *macroof(struct name *n)
{
    return n->key & MACRO ? (struct macro *)n->sym : 0;
}

/* (what it returns for a VALUE is good until the next one) */
static struct sym *symof(struct name *n)
{
    static struct sym constant;

    if (n->key == VALUE) {
        constant.kind = ENUMC; constant.name = n; constant.val = (int)(size_t)n->sym;
        return &constant;
    }
    return n->key & MACRO ? ((struct macro *)n->sym)->sym : n->sym;
}

static void setsym(struct name *n, struct sym *s)
{
    if (n->key & MACRO) ((struct macro *)n->sym)->sym = s;
    else n->sym = s;
}

/* the same, to be kept */
static struct sym *kept(struct name *n)
{
    struct sym *s = symof(n);

    if (n->key != VALUE) return s;
    n->key = 0;
    return n->sym = (struct sym *)memcpy(perm(SMALL), s, SMALL);
}

static int keyof(struct name *n)
{
    return n->key & 128 ? n->key & ~MACRO : 0;
}

struct source {
    FILE *f;
    char *p;                    /* or a text */
    char *begin;
    struct macro *m;
    char *name;                 /* what was read before: its name, line, next character */
    int line, saved, ifs;
};

#define SOURCES 40
#define IFS 32
#define PARAMS 31
#define WORD 127
#ifdef OS9
#define TEXT 800                /* for macros being replaced: twice this */
#else
#define TEXT 20000
#endif

static struct source sources[SOURCES], *src = sources;
static char texts[TEXT], *textp = texts;        /* the texts in sources */
static char work[TEXT], *workp = work;          /* arguments, and what is being put together */
static char *fname, *mainname;
static char wbuf[WORD + 1];     /* a word */
static uchar ifs[IFS];          /* 1: after #else */
static int nifs = 0;
static int bol = 1;             /* nothing but blanks yet in this line */
static int indir = 0;           /* in a directive: the end of the line ends it */
static int inif = 0;            /* in the expression after #if */

static void fail(char *msg, char *what)
{
    if (fname != mainname) fprintf(stderr, "c1: %s, line %d: %s", fname, line, msg);
    else fprintf(stderr, "c1: line %d: %s", line, msg);
    if (what) fprintf(stderr, " %s", what);
    fprintf(stderr, "\n");
    exit(1);
}

static struct source *push(void)
{
    if (src == sources + SOURCES - 1) fail("too many files or macros, one in the other", 0);
    src++;
    src->f = 0; src->p = 0; src->m = 0;
    src->saved = ch; src->name = fname; src->line = line; src->ifs = nifs;
    return src;
}

/* the next character: to ch */
static void get(void)
{
    int c;

    if (src->p) {
        c = *src->p & 255;
        if (c) { src->p++; ch = c; return; }
        if (!src->m) { ch = EOF; return; }              /* an argument: its reader ends it */
        src->m->on = 0;
        textp = src->begin;
        ch = src->saved;
        src--;
        return;
    }
    if (ch == '\n') line++;
    while ((c = getc(src->f)) == '\\') {                /* at the end of a line: goes on in the next */
        c = getc(src->f);
        if (c == '\n') { line++; continue; }
        if (c != EOF) ungetc(c, src->f);
        c = '\\';
        break;
    }
    ch = c;
    if (c != EOF) return;
    if (nifs != src->ifs) fail("#endif is missing", 0);
    if (src == sources) return;
    fclose(src->f);
    fname = src->name; line = src->line; ch = src->saved;
    src--;
}

/* the one after ch */
static int peek(void)
{
    int c;

    if (src->p) return *src->p & 255;
    c = getc(src->f);
    if (c != EOF) ungetc(c, src->f);
    return c;
}

/* Characters. WHITE: white() has something to do */
enum { LETTER = 1, DIGIT = 2, BLANK = 4, WHITE = 8 };
static uchar ctab[256];
#define letter(c) (ctab[(c) & 255] & LETTER)
#define digit(c) (ctab[(c) & 255] & DIGIT)

static void chars(void)
{
    char *p;
    int c;

    for (c = 'a'; c <= 'z'; c++) ctab[c] = ctab[c + 'A' - 'a'] = LETTER;
    ctab['_'] = LETTER;
    for (c = '0'; c <= '9'; c++) ctab[c] = DIGIT;
    for (p = " \t\r\f\v"; *p; p++) ctab[(int)*p] = BLANK | WHITE;
    ctab['\n'] = ctab[SEP] = ctab['/'] = ctab['#'] = WHITE;
}

/* get() for what comes after a character that is no end of a line, once c was read from the file */
static void got(int c)
{
    if (c == '\\' || c == EOF) {
        if (c != EOF) ungetc(c, src->f);
        get();
    } else ch = c;
}

static void directive(void);

/* over blanks, comments and directives; 0 if there was nothing, SEP if only that */
static int white(void)
{
    int had = 0, c;
    FILE *f;

    for (;;) {
        if (!(ctab[ch & 255] & WHITE)) { bol = 0; return had; }
        switch (ch) {
        case '\n':
            if (indir) return had;
            get();
            bol = 1; had = ' ';
            continue;
        case ' ': case '\t': case '\r': case '\f': case '\v':
            had = ' ';
            if (src->p) get();
            else {
                f = src->f;
                do c = getc(f); while (ctab[c & 255] & BLANK);
                got(c);
            }
            continue;
        case SEP:
            if (!had) had = SEP;
            get();
            continue;
        case '/':
            c = peek();
            if (c == '/') while (ch != '\n' && ch != EOF) get();
            else if (c == '*') {
                get(); get();
                for (;;) {
                    if (ch == EOF) fail("a comment does not end", 0);
                    if (!src->p && ch != '\n' && ch != '*') {      /* most of it */
                        f = src->f;
                        do c = getc(f); while (c != '*' && c != '\n' && c != '\\' && c != EOF);
                        got(c);
                        continue;
                    }
                    c = ch;
                    get();
                    if (c == '*' && ch == '/') break;
                }
                get();
            } else break;
            had = ' ';
            continue;
        case '#':
            if (!bol || indir || src->p) break;
            directive();
            continue;
        }
        bol = 0;
        return had;
    }
}

static struct name *readword(void)
{
    char *p = wbuf, *q;
    int c = ch;
    FILE *f;

    if (!(ctab[c & 255] & (LETTER | DIGIT))) ;
    else if ((q = src->p) != 0) {
        do {
            if (p == wbuf + WORD) fail("a word is too long", 0);
            *p++ = c;
            c = *q++;
        } while (ctab[c & 255] & (LETTER | DIGIT));
        src->p = q - 1;                         /* c is to be read again: it may be the end */
        get();
    } else {
        f = src->f;
        do {
            if (p == wbuf + WORD) fail("a word is too long", 0);
            *p++ = c;
            c = getc(f);
        } while (ctab[c & 255] & (LETTER | DIGIT));
        got(c);
    }
    *p = 0;
    return word(wbuf);
}

/* ---------------------------------------------------------------- macros */
static void add(int c)
{
    if (workp == work + TEXT) fail("a macro becomes too long", 0);
    *workp++ = c;
}

static void adds(char *s)
{
    while (*s) add(*s++);
}

/* a string, a number or another character, but no word: to the work */
static void copytoken(void)
{
    int q = ch;

    if (q == '"' || q == '\'') {
        add(q);
        get();
        while (ch != q) {
            if (ch == '\n' || ch == EOF) fail("a quote is missing", 0);
            if (ch == '\\') { add(ch); get(); }
            add(ch);
            get();
        }
        add(q);
        get();
    } else if (digit(q) || (q == '.' && digit(peek()))) {
        while (letter(ch) || digit(ch) || ch == '.') {
            q = ch;
            add(ch);
            get();
            if ((q == 'e' || q == 'E') && (ch == '+' || ch == '-')) { add(ch); get(); }
        }
    } else {
        add(q);
        get();
    }
}

/* text p, to be read next. m: the macro that it is of; 0: an argument */
static void pushtext(char *p, struct macro *m)
{
    unsigned n = (unsigned)strlen(p);
    struct source *s = push();

    if ((unsigned)(texts + TEXT - textp) < n + 2) fail("a macro becomes too long", 0);
    s->m = m;
    s->begin = s->p = textp;
    strcpy(textp, p);
    textp += n;
    if (m) { *textp++ = SEP; *textp = 0; m->on = 1; }
    textp++;
    get();
}

static int replace(struct name *n);

/* the argument p with its macros replaced, at the end of the work */
static char *expanded(char *p)
{
    char *r = workp;
    struct name *n;
    int c;

    pushtext(p, 0);
    for (;;) {
        c = white();
        if (c) add(c);
        if (ch == EOF) break;
        if (ch == PAINT) {
            add(ch); get();
            adds(readword()->s);
        } else if (letter(ch)) {
            n = readword();
            c = 0;
            if ((n->key & MACRO) && macroof(n)->on) add(PAINT);
            else if (n->key & MACRO) {
                if (replace(n)) continue;
                c = 1;
            }
            adds(n->s);
            if (c) add(' ');                    /* (one may have been read, looking for a parenthesis) */
        } else copytoken();
    }
    textp = src->begin;
    ch = src->saved;
    src--;
    add(0);
    return r;
}

/* the argument p as a string */
static void show(char *p)
{
    int q = 0;

    add('"');
    for (; *p; p++) {
        if (*p == SEP || *p == PAINT) continue;
        if (*p == '"' || (*p == '\\' && q)) add('\\');
        if (*p == '\\' && q) { add(*p++); if (*p == '"' || *p == '\\') add('\\'); }
        else if (q ? *p == q : *p == '"' || *p == '\'') q = q ? 0 : *p;
        add(*p);
    }
    add('"');
}

/* the arguments of n, after the parenthesis: to args, and how many */
static int arguments(struct name *n, char **args)
{
    int count = 0, depth = 0, c;
    struct name *w;

    indir++;                                    /* (a # is no directive in them) */
    args[0] = workp;
    get();
    for (;;) {
        c = white();
        if (ch == '\n' && indir > 1) fail("the arguments do not end:", n->s);
        if (ch == '\n') { get(); c = ' '; if (workp != args[count] && workp[-1] != ' ') add(' '); continue; }
        if (c && (depth || (ch != ')' && ch != ',')) && workp != args[count] && workp[-1] != ' ') add(c);
        if (ch == EOF) fail("the arguments do not end:", n->s);
        if (ch == PAINT) {
            add(ch); get();
            adds(readword()->s);
        } else if (letter(ch)) {
            w = readword();
            if ((w->key & MACRO) && macroof(w)->on) add(PAINT);
            adds(w->s);
        } else if (depth == 0 && (ch == ',' || ch == ')')) {
            while (workp != args[count] && (workp[-1] == ' ' || workp[-1] == SEP)) workp--;
            add(0);
            count++;
            if (ch == ')') break;
            if (count == PARAMS) fail("too many arguments:", n->s);
            args[count] = workp;
            get();
        } else {
            if (ch == '(') depth++;
            if (ch == ')') depth--;
            copytoken();
        }
    }
    get();
    indir--;
    return count;
}

/* when we began: year - 1900, month, day, hour, minute, second. (Not by time.h: that takes memory that c1.c itself needs) */
static uchar when[6];
#ifdef OS9
#define clocktime _now
void _now(uchar *t);
#else
#include <time.h>
static void clocktime(uchar *t)
{
    time_t now = time(0);
    struct tm *l = localtime(&now);

    t[0] = l->tm_year; t[1] = l->tm_mon + 1; t[2] = l->tm_mday; t[3] = l->tm_hour; t[4] = l->tm_min; t[5] = l->tm_sec;
}
#endif

static void add2(int n) { add(n / 10 + '0'); add(n % 10 + '0'); }

/* the word n was read: if it is a macro, its text comes next. 0 if not */
static int replace(struct name *n)
{
    struct macro *m = macroof(n);
    char *args[PARAMS], *full[PARAMS], *begin = workp, *r, *p;
    int k, count, c;

    if (!m || m->on) return 0;
    if (m->params >= 0) {
        white();
        if (ch != '(') return 0;
        count = arguments(n, args);
        if (count != m->params && !(m->params == 0 && count == 1 && !*args[0])) fail("not the right number of arguments:", n->s);
        for (k = 0; k < m->params; k++) {
            full[k] = 0;
            for (p = m->text; *p; p++) if (*p <= SHOW && *p > PAINT) { if (*p == PARAM && p[1] == k + 1) { full[k] = expanded(args[k]); break; } p++; }
        }
    }
    r = workp;
    if (m->params == -2) {
        for (k = 10000; k > 1 && line < k; k /= 10) ;
        for (; k; k /= 10) add(line / k % 10 + '0');
    } else if (m->params == -3) {
        add('"');
        for (p = fname; *p; p++) { if (*p == '\\' || *p == '"') add('\\'); add(*p); }
        add('"');
    } else if (m->params == -4) {
        add('"');
        for (k = 0; k < 3; k++) add("JanFebMarAprMayJunJulAugSepOctNovDec"[when[1] * 3 - 3 + k]);
        add(' ');
        add2(when[2]);
        if (when[2] < 10) workp[-2] = ' ';
        add(' '); add2(19 + when[0] / 100); add2(when[0] % 100);
        add('"');
    } else if (m->params == -5) {
        add('"'); add2(when[3]); add(':'); add2(when[4]); add(':'); add2(when[5]); add('"');
    } else for (p = m->text; (c = *p) != 0; p++) {
        if (c > SHOW || c <= PAINT) { add(c); continue; }
        k = *++p - 1;
        if (c == PARAM) { add(SEP); adds(full[k]); add(SEP); }
        else if (c == RAW) adds(*args[k] == PAINT ? args[k] + 1 : args[k]);
        else show(args[k]);
    }
    add(0);
    pushtext(r, m);
    workp = begin;
    return 1;
}

static struct name *wantword(void)
{
    white();
    if (!letter(ch)) fail("a name is missing", 0);
    return readword();
}

static void setmacro(struct name *n, int params, char *text)
{
    struct macro *m = (struct macro *)perm(sizeof(struct macro) + (unsigned)strlen(text));

    m->params = params;
    strcpy(m->text, text);
    m->sym = kept(n);
    n->sym = (struct sym *)m;
    n->key |= MACRO;
}

static void define(void)
{
    struct name *n = wantword(), *w, *names[PARAMS];
    int params = -1, k, blank, paste = 0;
    char *begin = workp, *last = 0;             /* the last parameter in the text, if nothing came after it */

    if (strcmp(n->s, "defined") == 0) fail("this cannot be changed", 0);
    if (ch == '(') {
        params = 0;
        get();
        white();
        if (ch != ')') for (;;) {
            if (params == PARAMS) fail("too many parameters:", n->s);
            names[params] = wantword();
            for (k = 0; k < params; k++) if (names[k] == names[params]) fail("declared twice:", names[k]->s);
            params++;
            white();
            if (ch != ',') break;
            get();
        }
        if (ch != ')') fail("missing: ')'", 0);
        get();
    }
    white();
    while (ch != '\n' && ch != EOF) {
        if (ch == '#') {
            get();
            if (ch == '#') {
                get();
                white();
                if (workp == begin || ch == '\n' || ch == EOF) fail("## needs something on both sides", 0);
                if (last) *last = RAW;
                paste = 1;
                continue;
            }
            if (params < 0) add('#');
            else {
                w = wantword();
                for (k = 0; k < params && names[k] != w; k++) ;
                if (k == params) fail("this is not a parameter:", w->s);
                add(SHOW);
                add(k + 1);
            }
            last = 0;
        } else if (letter(ch)) {
            w = readword();
            for (k = 0; k < params && names[k] != w; k++) ;
            last = 0;
            if (k < params) {
                last = workp;
                add(paste ? RAW : PARAM);
                add(k + 1);
            } else adds(w->s);
        } else {
            last = 0;
            copytoken();
        }
        paste = 0;
        blank = white();
        if (blank && ch != '\n' && ch != EOF && !(ch == '#' && peek() == '#')) add(' ');
    }
    add(0);
    if ((n->key & MACRO) && (macroof(n)->params != params || strcmp(macroof(n)->text, begin) != 0)) fail("defined before with another text:", n->s);
    if (!(n->key & MACRO)) setmacro(n, params, begin);
    workp = begin;
}

/* ---------------------------------------------------------------- directives */
#define DIRS 8
static char *dirs[DIRS];        /* where the files of #include are */
static int ndirs = 0;

/* over the rest of the line */
static void restline(void)
{
    int q;

    for (;;) {
        white();
        if (ch == '\n' || ch == EOF) return;
        if (ch == '"' || ch == '\'') {
            q = ch;
            get();
            while (ch != q && ch != '\n' && ch != EOF) {
                if (ch == '\\') get();
                if (ch != '\n' && ch != EOF) get();
            }
            if (ch != q) return;
        }
        get();
    }
}

static int ifvalue(void);

/* over what #if and its kin leave out. taken: also what comes after #else */
static void skip(int taken)
{
    int depth = 0;

    for (;;) {
        restline();
        if (ch == EOF) fail("#endif is missing", 0);
        get();
        white();
        if (ch != '#') continue;
        get();
        white();
        if (!letter(ch)) continue;
        readword();
        if (strcmp(wbuf, "if") == 0 || strcmp(wbuf, "ifdef") == 0 || strcmp(wbuf, "ifndef") == 0) depth++;
        else if (strcmp(wbuf, "endif") == 0) {
            if (!depth) { nifs--; return; }
            depth--;
        } else if (!depth && strcmp(wbuf, "else") == 0) {
            if (ifs[nifs - 1]) fail("#else is there twice", 0);
            ifs[nifs - 1] = 1;
            if (!taken) return;
        } else if (!depth && strcmp(wbuf, "elif") == 0) {
            if (ifs[nifs - 1]) fail("#elif after #else", 0);
            if (!taken && ifvalue()) return;
        }
    }
}

static void newif(int value)
{
    if (nifs == IFS) fail("too many #if, one in the other", 0);
    ifs[nifs++] = 0;
    if (!value) skip(0);
}

/* file name of the folder in dir's first n characters */
static FILE *tryopen(char *dir, int n, char *name, char **full)
{
    FILE *f;
    char *p = workp;

    if (n + strlen(name) + 2 > (unsigned)(work + TEXT - workp)) fail("this name is too long:", name);
    memcpy(p, dir, n);
    if (n && p[n - 1] != '/') p[n++] = '/';
    strcpy(p + n, name);
    f = fopen(p, "r");
    if (f) { *full = perm((unsigned)strlen(p) + 1); strcpy(*full, p); }
    return f;
}

static void include(void)
{
    char *begin = workp, *name, *full, *p;
    FILE *f = 0;
    int k, q;

    white();
    while (letter(ch) && replace(readword())) white();
    q = ch;
    if (q == '<') q = '>';
    else if (q != '"') fail("a file's name is missing", 0);
    get();
    while (ch != q) {
        if (ch == '\n' || ch == EOF) fail("a file's name does not end", 0);
        if (ch != SEP) add(ch);
        get();
    }
    add(0);
    get();
    restline();
    name = begin;
    if (*name == '/') f = tryopen("", 0, name, &full);
    else {
        if (q == '"') {
            for (p = fname + strlen(fname); p != fname && p[-1] != '/'; p--) ;
            f = tryopen(fname, (int)(p - fname), name, &full);
        }
        for (k = 0; k < ndirs && !f; k++) f = tryopen(dirs[k], (int)strlen(dirs[k]), name, &full);
    }
    if (!f) fail("cannot open", name);
    workp = begin;
    push()->f = f;
    fname = full; line = 0; ch = '\n';
}

static void directive(void)
{
    struct name *n;
    char *begin = workp;
    int k;

    indir++;
    get();
    white();
    if (letter(ch)) {
        readword();
        if (strcmp(wbuf, "define") == 0) define();
        else if (strcmp(wbuf, "undef") == 0) { n = wantword(); if (n->key & MACRO) { if (macroof(n)->params < -1) fail("this cannot be changed", 0); n->sym = symof(n); n->key &= ~MACRO; } }
        else if (strcmp(wbuf, "include") == 0) { include(); indir--; bol = 1; return; }
        else if (strcmp(wbuf, "ifdef") == 0) { n = wantword(); newif((n->key & MACRO) != 0); }
        else if (strcmp(wbuf, "ifndef") == 0) { n = wantword(); newif((n->key & MACRO) == 0); }
        else if (strcmp(wbuf, "if") == 0) newif(ifvalue());
        else if (strcmp(wbuf, "elif") == 0 || strcmp(wbuf, "else") == 0) {
            if (nifs == src->ifs) fail("#if is missing", 0);
            if (ifs[nifs - 1]) fail("#endif is missing", 0);
            if (wbuf[2] == 's') ifs[nifs - 1] = 1;
            skip(1);
        } else if (strcmp(wbuf, "endif") == 0) {
            if (nifs == src->ifs) fail("#if is missing", 0);
            nifs--;
        } else if (strcmp(wbuf, "error") == 0) {
            while (ch != '\n' && ch != EOF) { add(ch); get(); }
            add(0);
            fail("#error", begin + (*begin == ' '));
        } else if (strcmp(wbuf, "line") == 0) {
            white();
            while (letter(ch) && replace(readword())) white();
            if (!digit(ch)) fail("a number is missing", 0);
            for (k = 0; digit(ch); get()) k = k * 10 + ch - '0';
            line = k - 1;
            white();
            while (letter(ch) && replace(readword())) white();
            if (ch == '"') {
                get();
                while (ch != '"' && ch != '\n' && ch != EOF) { add(ch); get(); }
                if (ch != '"') fail("a file's name does not end", 0);
                get();
                add(0);
                fname = strcpy(perm((unsigned)strlen(begin) + 1), begin);
                workp = begin;
            }
        } else if (strcmp(wbuf, "pragma") != 0) fail("this is no directive: #", wbuf);
    } else if (ch != '\n' && ch != EOF) fail("a directive is missing after #", 0);
    restline();
    indir--;
    bol = 1;
}

/* ---------------------------------------------------------------- tokens */
/* the next character of a string or a character constant */
static int charc(void)
{
    int c, n, v;

    c = ch;
    if (c == EOF || c == '\n') fail("a quote is missing", 0);
    get();
    if (c != '\\') return c;
    c = ch;
    get();
    switch (c) {
    case 'n': return NEWLINE;
    case 'r': return RETURN;
    case 't': return 9;
    case 'a': return 7;
    case 'b': return 8;
    case 'f': return 12;
    case 'v': return 11;
    case 'x':
        v = 0;
        for (;;) {
            if (digit(ch)) v = v * 16 + ch - '0';
            else if (ch >= 'a' && ch <= 'f') v = v * 16 + ch - 'a' + 10;
            else if (ch >= 'A' && ch <= 'F') v = v * 16 + ch - 'A' + 10;
            else return v & 255;
            v &= 255;
            get();
        }
    }
    if (c < '0' || c > '7') return c;
    v = c - '0';
    for (n = 1; n < 3 && ch >= '0' && ch <= '7'; n++) { v = v * 8 + ch - '0'; get(); }
    return v & 255;
}

static struct type tvoid, tchar, tuchar, tint, tuint, tlong, tulong, tfloat, tdouble;

/* (float.h would take more memory than these two) */
#define FMAX 3.4028234663852886e+38
#define DMAX 1.7976931348623157e+308

/* v, if a double, or a float, can have it */
static double inrange(struct type *t, double v)
{
    if (t == &tfloat) {
        if (v > FMAX || v < -FMAX) {
            if (v > 3.4028235677973366e38 || v < -3.4028235677973366e38) fail("this number is too large", 0);
            v = v > 0 ? FMAX : -FMAX;             /* it is, once it is rounded */
        }
        v = (float)v;
    } else if (!(v <= DMAX && v >= -DMAX)) fail("this number is too large", 0);
    return v == 0 ? 0 : v;                              /* (there is no -0) */
}

static char digits[80];         /* a number, if it is a double */
static int ndigits;

static void take(void)
{
    if (ndigits == sizeof digits - 1) fail("this number is too long", 0);
    digits[ndigits++] = ch;
    get();
}

/* the rest of a number with a point or an exponent */
static void realnumber(void)
{
    if (ch == '.') take();
    while (digit(ch)) take();
    if (ch == 'e' || ch == 'E') {
        take();
        if (ch == '+' || ch == '-') take();
        if (!digit(ch)) fail("a number's exponent is missing", 0);
        while (digit(ch)) take();
    }
    digits[ndigits] = 0;
    numreal = strtod(digits, (char **)0);
    numtype = &tdouble;
    if (ch == 'f' || ch == 'F') { numtype = &tfloat; get(); }
    else if (ch == 'l' || ch == 'L') get();
    if (letter(ch) || digit(ch)) fail("a bad digit in a number", 0);
    numreal = inrange(numtype, numreal);
}

static void number(void)
{
    int base = 10, d, u = 0, l = 0;
    char *bad = 0;

    numval = 0;
    ndigits = 0;
    if (ch == '0') {
        base = 8;
        take();
        if (ch == 'x' || ch == 'X') { base = 16; get(); }
    }
    for (;;) {
        if (digit(ch)) d = ch - '0';
        else if (base == 16 && ch >= 'a' && ch <= 'f') d = ch - 'a' + 10;
        else if (base == 16 && ch >= 'A' && ch <= 'F') d = ch - 'A' + 10;
        else break;
        if (d >= base) bad = "a bad digit in a number";
        if (numval > (0xffffffff - d) / base) bad = "this number is too large";
        numval = numval * base + d;
        take();
    }
    if (base != 16 && (ch == '.' || ch == 'e' || ch == 'E')) { realnumber(); return; }
    if (bad) fail(bad, 0);
    for (;;) {
        if (ch == 'u' || ch == 'U') u = 1;
        else if (ch == 'l' || ch == 'L') l = 1;
        else break;
        get();
    }
    if (ch == '.' || letter(ch) || digit(ch)) fail("a bad digit in a number", 0);
    if (numval > 0x7fffffff || (u && (l || numval > 65535))) numtype = &tulong;
    else if (l || numval > 65535 || (numval > 32767 && !u && base == 10)) numtype = &tlong;
    else numtype = u || numval > 32767 ? &tuint : &tint;
    if (inif) numtype = u || numval > 0x7fffffff ? &tulong : &tlong;
}

/* c, or if c2 comes next, t */
static int two(int c, int c2, int t)
{
    if (ch != c2) return c;
    get();
    return t;
}

static int scan(void)
{
    int c, paren;
    struct name *n;

again:
    white();
    if (ch == EOF || ch == '\n') return T_END;          /* (a directive's) */
    if (ch == PAINT) { get(); id = readword(); return keyof(id) ? keyof(id) : T_ID; }
    if (letter(ch)) {
        n = readword();
        if ((n->key & MACRO) && replace(n)) goto again;
        id = n;                                 /* (now: an #if may have come in between) */
        if (!inif) return keyof(id) ? keyof(id) : T_ID;
        numval = 0;
        numtype = &tlong;
        if (strcmp(id->s, "defined") == 0) {
            white();
            paren = ch == '(';
            if (paren) get();
            numval = (wantword()->key & MACRO) != 0;
            white();
            if (paren) { if (ch != ')') fail("missing: ')'", 0); get(); }
        }
        return T_NUM;
    }
    if (digit(ch)) { number(); return T_NUM; }
    c = ch;
    get();
    switch (c) {
    case '"':
        while (ch != '"') {
            if (slen == STRMAX) fail("a string is too long", 0);
            c = charc();
            str[slen++] = c;
        }
        get();
        str[slen] = 0;
        return T_STR;
    case '\'':
        c = charc();
        numval = c > 127 ? c + (inif ? 0xffffff00 : 65280u) : c;        /* a char has a sign */
        numtype = inif ? &tlong : &tint;
        if (ch != '\'' && ch != '\n' && ch != EOF) numval = (unsigned)c << 8 | charc();         /* two of them */
        if (ch != '\'') fail("a quote is missing", 0);
        get();
        return T_NUM;
    case '/': return two(c, '=', T_DIVA);
    case '+': return ch == '+' ? two(c, '+', T_INC) : two(c, '=', T_ADDA);
    case '-':
        if (ch == '>') { get(); return T_ARROW; }
        return ch == '-' ? two(c, '-', T_DEC) : two(c, '=', T_SUBA);
    case '*': return two(c, '=', T_MULA);
    case '%': return two(c, '=', T_MODA);
    case '^': return two(c, '=', T_XORA);
    case '=': return two(c, '=', T_EQ);
    case '!': return two(c, '=', T_NE);
    case '&': return ch == '&' ? two(c, '&', T_ANDAND) : two(c, '=', T_ANDA);
    case '|': return ch == '|' ? two(c, '|', T_OROR) : two(c, '=', T_ORA);
    case '<':
        if (ch == '<') { get(); return two(T_SHL, '=', T_SHLA); }
        return two(c, '=', T_LE);
    case '>':
        if (ch == '>') { get(); return two(T_SHR, '=', T_SHRA); }
        return two(c, '=', T_GE);
    case '.':
        if (digit(ch)) { digits[0] = c; ndigits = 1; while (digit(ch)) take(); realnumber(); return T_NUM; }
        if (ch != '.') return c;
        get();
        if (ch != '.') fail("this cannot be:", "..");
        get();
        return T_DOTS;
    case '(': case ')': case '[': case ']': case '{': case '}':
    case ';': case ',': case ':': case '?': case '~':
        return c;
    }
    wbuf[0] = c; wbuf[1] = 0;
    fail("this cannot be:", wbuf);
    return 0;
}

static int ahead = 0;           /* a token that was read already */

static void next(void)
{
    tok = ahead;
    ahead = 0;
    if (!tok) { slen = 0; tok = scan(); }
    if (tok == T_STR) while ((ahead = scan()) == T_STR) ;       /* strings become one */
}

static int have(int t)
{
    if (tok != t) return 0;
    next();
    return 1;
}

static void want(int t)
{
    char s[4];

    if (tok != t) {
        s[0] = s[2] = '\''; s[1] = t; s[3] = 0;
        fail("missing:", s);
    }
    next();
}

/* --------------------------------------------------------------- writing P-code */
static int labels = 0;          /* the last label's number */
static int things = 0;          /* the last function's or variable's */
static int outline = 0;         /* the last line's */

/* c2 reads bytes; pasm.py reads text, which is only written where this was not compiled by itself */
#define O(name, what) O_##name,
enum { O_none,
#include "ops.h"
    O_count };
#undef O
#ifdef OS9
#define text 0
#else
#define O(name, what) #name,
static char *optext[] = { 0,
#include "ops.h"
    0 };
#undef O
static int text = 0;
#endif

static void out2(int v)
{
    putc(v >> 8 & 255, out);
    putc(v & 255, out);
}

static void outs(char *s)
{
    do putc(*s, out); while (*s++);
}

static int checks = 0;           /* -g: each pointer is checked before it is used, an index, and whether an int fits */
static char *procfile;          /* the file of the function before */

static void op0(int op)
{
#ifndef OS9
    if (text) { fprintf(out, " %s\n", optext[op]); return; }
#endif
    putc(op, out);
}

static void op1(int op, int v)
{
#ifndef OS9
    if (text) { fprintf(out, " %s %d\n", optext[op], op == O_calli ? v & 255 : v); return; }
#endif
    putc(op, out);
    out2(v);
}

/* with an address of variable s, or without one on the frame; then a number if k is not 0 */
static void opa(int op, struct sym *s, int off, int k)
{
#ifndef OS9
    if (text) {
        fprintf(out, " %s ", optext[op]);
        if (!s) fprintf(out, "%d", off);
        else if (off) fprintf(out, "G%d+%d", s->val, off);
        else fprintf(out, "G%d", s->val);
        if (k) fprintf(out, ",%d", k);
        fprintf(out, "\n");
        return;
    }
#endif
    putc(op, out);
    if (s) out2(s->val);
    out2(off);
    if (k) out2(k);
}

/* with function f, and a number */
static void opf(int op, int f, int k)
{
#ifndef OS9
    if (text) {
        if (op == O_call) fprintf(out, " call P%d,%d\n", f, k & 255);
        else fprintf(out, op == O_lap ? " lap P%d\n" : " word P%d\n", f);
        return;
    }
#endif
    putc(op, out);
    out2(f);
    if (op == O_call) out2(k);
}

/* with a name: what thing is that is numbered v; or how large, if there is none */
static void opn(int op, int kind, int v, char *name, unsigned size)
{
#ifndef OS9
    if (text) {
        fprintf(out, " %s %c%d", optext[op], kind, v);
        if (name) fprintf(out, ",%s\n", name);
        else fprintf(out, ",%u\n", size);
        return;
    }
#endif
    putc(op, out);
    if (op != O_proc && op != O_bss) putc(kind, out);
    out2(v);
    if (name) outs(name); else out2((int)size);
}

static void jump(int op, int l)
{
#ifndef OS9
    if (text) { fprintf(out, " %s L%d\n", optext[op], l); return; }
#endif
    op1(op, l);
}

static void label(int l)
{
#ifndef OS9
    if (text) { fprintf(out, "L%d:\n", l); return; }
#endif
    op1(O_label, l);
}

/* the functions from here on are in this file */
static void outfile(char *s)
{
#ifndef OS9
    if (text) { fprintf(out, " file %s\n", s); return; }
#endif
    putc(O_file, out);
    outs(s);
}

static void codeline(void)
{
    if (line != outline) op1(O_line, outline = line);
}

/* ------------------------------------------------------------------- types */
static int level;               /* 0: outside of functions */
static int stay;                /* a declaration in a function whose types may be needed after it */

/* One made in a function goes with the block or statement, if it does not say "stay" */
static struct type *mktype(int kind, struct type *to, unsigned size)
{
    struct type *t = (struct type *)(level && !stay ? temp(sizeof(struct type)) : perm(sizeof(struct type)));

    t->kind = kind; t->to = to; t->size = size;
    return t;
}

static struct type *ptrto(struct type *t)
{
    int old = stay;

    if (!t->ptr) {
        if ((char *)t >= tempp && (char *)t < poolend) return mktype(PTR, t, 2);  /* it may go before t */
        stay = 1;
        t->ptr = mktype(PTR, t, 2);
        stay = old;
    }
    return t->ptr;
}

#define isconst(t) ((t)->dots && (t)->kind != FUNC)

/* t without its const: all nodes have such types, only what a pointer points to has it */
static struct type *bare(struct type *t)
{
    if (t->kind == STRUCT) return t->to ? t->to : t;
    return !isconst(t) ? t : t->kind == PTR ? ptrto(t->to) : t->to;
}

/* const t. Those of the numbers are there once */
static struct type *constof(struct type *t)
{
    static struct type *numbers[DOUBLE + 1];
    struct type *c;
    int old = stay;

    if (isconst(t) || t->kind == FUNC) return t;
    if (t->kind == ARRAY) return mktype(ARRAY, constof(t->to), t->size);
    if (t->kind <= DOUBLE) {
        if (numbers[t->kind]) return numbers[t->kind];
        stay = 1;
    }
    c = mktype(t->kind, t->kind == PTR ? t->to : bare(t), t->size);
    if (t->kind == STRUCT) { c->list = t->list; c->known = t->known; c->isunion = t->isunion; }
    c->dots = 1;
    if (t->kind <= DOUBLE) numbers[t->kind] = c;
    stay = old;
    return c;
}

static int isint(struct type *t) { return t->kind >= CHAR && t->kind <= ULONG; }
static int isnum(struct type *t) { return t->kind >= CHAR && t->kind <= DOUBLE; }
#define isreal(t) ((t)->kind == FLOAT || (t)->kind == DOUBLE)
static int wide(struct type *t) { return t->kind == LONG || t->kind == ULONG; }
/* how many words it takes on the stack, if it is no struct */
static int words(struct type *t) { return t->kind == DOUBLE ? 4 : t->kind >= LONG && t->kind <= FLOAT ? 2 : 1; }
static int isptr(struct type *t) { return t->kind == PTR; }

static int same(struct type *a, struct type *b)
{
    struct sym *p, *q;

    if (a == b) return 1;
    if (a->kind != b->kind) return 0;
    switch (a->kind) {
    case PTR: return same(a->to, b->to);
    case ARRAY: return (a->size == b->size || !a->size || !b->size) && same(a->to, b->to);
    case FUNC:
        if (!same(a->to, b->to)) return 0;
        if (!a->known || !b->known) return 1;
        for (p = a->list, q = b->list; p && q; p = p->next, q = q->next)
            if (!same(p->type, q->type)) return 0;
        return !p && !q && a->dots == b->dots;
    case STRUCT: return bare(a) == bare(b);
    }
    return 1;
}

/* v as a value of type t has it */
static long fit(struct type *t, long v)
{
    if (wide(t)) {
        v &= 0xffffffff;
        return (v ^ 0x80000000) - 0x80000000;
    }
    v &= 65535;
    if (t->kind == CHAR) { v &= 255; if (v > 127) v -= 256; }
    else if (t->kind == UCHAR) v &= 255;
    else if (v > 32767) v -= 65536;
    return v;
}

/* --------------------------------------------------------------- symbols */
static struct sym *scope;       /* the last one declared */
static struct sym *globals;
static struct sym *funcs;       /* functions, by next */

static struct sym *tags;        /* the tags of structs and enums, by outer: there are not many */

static struct sym *findtag(struct name *n)
{
    struct sym *s;

    for (s = tags; s && s->name != n; s = s->outer) ;
    return s;
}

static struct sym *declare(struct name *n, int kind, struct type *t)
{
    struct sym *s = (struct sym *)(level ? temp(sizeof(struct sym)) : perm(kind == TAG ? sizeof(struct sym) : SMALL));

    s->name = n; s->kind = kind; s->type = t;
    s->next = scope; scope = s;
    if (kind == TAG) { keep(n); s->outer = tags; tags = s; }
    else {
        if (level) s->outer = kept(n);
        setsym(n, s);
    }
    return s;
}

/* the end of a block: what was declared after "old" goes */
static void undeclare(struct sym *old)
{
    while (scope != old) {
        if (scope->kind == TAG) tags = scope->outer;
        else setsym(scope->name, scope->outer);
        scope = scope->next;
    }
}

static struct sym *outside;     /* the last one declared before this block */

/* is n declared in this block already? As a tag? */
static struct sym *inblock(struct name *n, int tag)
{
    struct sym *s;

    for (s = scope; s != outside; s = s->next)
        if (s->name == n && (s->kind == TAG) == tag) return s;
    return 0;
}

/* ------------------------------------------------------------- expressions: nodes */
static struct node *expr(void);
static struct node *assign(void);
static struct node *unary(void);
static struct node *make(int op, struct type *t, struct node *l, struct node *r);
static struct type *typename(void);
static int istype(void);

static int reals;               /* this function has to do with floats */

static struct node *node(int op, struct type *t, struct node *l, struct node *r)
{
    struct node *n = (struct node *)temp(sizeof(struct node));

    n->op = op; n->t = t; n->l = l; n->r = r;
    if (t->kind == PTR) t = t->to;
    if (isreal(t)) reals = 1;
    return n;
}

static struct node *con(struct type *t, long v)
{
    struct node *n = node(N_CON, t, 0, 0);

    n->val = fit(t, v);
    return n;
}

static struct node *realcon(struct type *t, double v)
{
    double *p = (double *)temp(sizeof(double));

    *p = inrange(t, v);
    return node(N_REAL, t, (struct node *)p, 0);
}

static struct node *adr(struct type *t, struct sym *s, int off)
{
    struct node *n = node(N_ADR, t, 0, 0);

    n->s = s; n->val = off;
    return n;
}

/* what is at address a */
static struct node *ind(struct node *a)
{
    return node(N_IND, bare(a->t->to), a, 0);
}

/* what a bit field has, whose word is n: a number with a sign if that is an int */
static struct node *bits(struct node *n, int given)
{
    int at = given >> 4, many = given & 15;

    if (n->t->kind == INT)
        return node(N_SHR, &tint, make(N_SHL, &tint, n, con(&tint, (long)(16 - at - many))), con(&tint, (long)(16 - many)));
    if (at) n = make(N_SHRU, &tuint, n, con(&tint, (long)at));
    n = make(N_AND, &tuint, n, con(&tuint, (1L << many) - 1));
    return node(N_CAST, &tint, n, 0);
}

/* as a value: an array is its first element's address, a function its own */
static struct node *value(struct node *n)
{
    if (n->t->kind == ARRAY) { n = n->l; n->t = ptrto(n->t->to->to); }
    else if (n->t->kind == FUNC) n = n->l;
    else if (n->op == N_IND && n->val) return bits(ind(n->l), (int)n->val);
    return n;
}

static struct node *cast(struct node *n, struct type *t)
{
    double v;

    if (n->op == N_REAL) {
        if (isreal(t)) return realcon(t, real(n));
        v = real(n);
        if (v <= -2147483649.0 || v >= 4294967296.0) fail("this number is too large", 0);
        return con(t, v < 0 ? (long)v : (long)(unsigned long)v);
    }
    if (isreal(t)) {                    /* from a long, if it was an integer */
        if (n->op == N_CON) return realcon(t, n->t->kind == ULONG ? (double)(n->val & 0xffffffff) : n->t->kind == UINT ? (double)(n->val & 65535) : (double)n->val);
        if (n->t == t) return n;
        if (!isreal(n->t)) n = cast(n, n->t->kind == ULONG ? &tulong : &tlong);
        return node(N_CAST, t, n, 0);
    }
    if (isreal(n->t)) {                 /* and to one */
        n = node(N_CAST, t->kind == ULONG ? &tulong : &tlong, n, 0);
        return cast(n, t);
    }
    if (n->op == N_CON) {
        if (wide(t) && (n->t->kind == UINT || isptr(n->t))) return con(t, n->val & 65535);
        return con(t, n->val);
    }
    if (n->t == t) return n;
    if (wide(n->t) && (t->kind == CHAR || t->kind == UCHAR)) n = cast(n, &tint);
    if ((t->kind == CHAR || t->kind == UCHAR) && n->t->kind != t->kind) {
        if (n->op == N_CAST && !wide(n->l->t)) n = n->l;
        return node(N_CAST, t, n, 0);
    }
    if (n->op == N_ADR && !wide(t)) return adr(t, n->s, (int)n->val);
    return node(N_CAST, t, n, 0);
}

static int isnull(struct node *n)
{
    return n->op == N_CON && n->val == 0;
}

/* n as the type t of what it is assigned to */
static struct node *convert(struct node *n, struct type *t)
{
    n = value(n);
    t = bare(t);
    if (t->kind == VOID) return n;
    if (n->t->kind == VOID) fail("this has no value", 0);
    if (t->kind == STRUCT || n->t->kind == STRUCT) {
        if (t != n->t) fail("another type is needed", 0);
        return n;
    }
    if (isptr(t) && !isnull(n)) {
        if (!isptr(n->t)) fail("a pointer is needed", 0);
        if (t->to->kind != VOID && n->t->to->kind != VOID && !same(t->to, n->t->to)
            && !(isint(t->to) && isint(n->t->to) && t->to->size == n->t->to->size))
            fail("a pointer to another type is needed", 0);
        if (isconst(n->t->to) && !isconst(t->to)) fail("this points to something const", 0);
    } else if (isnum(t) && isptr(n->t)) fail("a number is needed, not a pointer", 0);
    return cast(n, t);
}

/* an operand: a char becomes an int */
static struct node *operand(struct node *n)
{
    n = value(n);
    if (n->t->kind == CHAR || n->t->kind == UCHAR) return cast(n, &tint);
    if (!isnum(n->t) && !isptr(n->t)) fail("a number or a pointer is needed", 0);
    return n;
}

static void numeric(struct node *n)
{
    if (!isnum(n->t)) fail("a number is needed", 0);
}

static void integer(struct node *n)
{
    if (!isint(n->t)) fail("an integer is needed", 0);
}

/* x op y, both of type t; what comes out may have too many bits */
static long constop(int op, struct type *t, long x, long y)
{
    unsigned long mask = wide(t) ? 0xffffffff : 65535, a = x & mask, b = y & mask;

    switch (op) {
    case N_ADD: return a + b;
    case N_SUB: return a - b;
    case N_MUL: return a * b;
    case N_DIV: return y == -1 ? 0 - a : x / y;
    case N_MOD: return y == -1 ? 0 : x % y;
    case N_DIVU: return a / b;
    case N_MODU: return a % b;
    case N_AND: return a & b;
    case N_OR: return a | b;
    case N_XOR: return a ^ b;
    case N_SHL: return a << (b & 31);
    case N_SHRU: return a >> (b & 31);
    case N_SHR: return x >> (b & 31);
    case N_EQ: return a == b;
    case N_NE: return a != b;
    case N_LT: return x < y;
    case N_LE: return x <= y;
    case N_GT: return x > y;
    case N_GE: return x >= y;
    case N_LTU: return a < b;
    case N_LEU: return a <= b;
    case N_GTU: return a > b;
    case N_GEU: return a >= b;
    }
    return 0;
}

/* v is 2 to the power that is returned, or -1 */
static int power(long v)
{
    int k;

    for (k = 1; k < 31; k++) if (v == 1L << k) return k;
    return -1;
}

/* the same for two floats or doubles */
static struct node *realop(int op, struct type *t, struct node *l, struct node *r)
{
    double x, y;
    int k = 0;

    if (l->op != N_REAL || r->op != N_REAL || (op == N_DIV && real(r) == 0)) return node(op, t, l, r);
    x = real(l); y = real(r);
    switch (op) {
    case N_ADD: return realcon(t, x + y);
    case N_SUB: return realcon(t, x - y);
    case N_MUL: return realcon(t, x * y);
    case N_DIV: return realcon(t, x / y);
    case N_EQ: k = x == y; break;
    case N_NE: k = x != y; break;
    case N_LT: k = x < y; break;
    case N_LE: k = x <= y; break;
    case N_GT: k = x > y; break;
    case N_GE: k = x >= y; break;
    }
    return con(&tint, (long)k);
}

/* l op r, of type t: constants are worked out, and go to the right */
static struct node *make(int op, struct type *t, struct node *l, struct node *r)
{
    struct node *n;
    int k;

    if (isreal(l->t)) return realop(op, t, l, r);
    if (l->op == N_CON && r->op == N_CON && (r->val != 0 || op < N_DIV || op > N_MODU)) return con(t, constop(op, l->t, l->val, r->val));
    if (l->op == N_CON && op >= N_LT && op <= N_GEU) {
        n = l; l = r; r = n;
        if (op == N_LT || op == N_LE || op == N_LTU || op == N_LEU) op += 2; else op -= 2;
    }
    if (op == N_ADD || op == N_MUL || op == N_AND || op == N_OR || op == N_XOR || op == N_EQ || op == N_NE)
        if (l->op == N_CON || (l->op == N_ADR && r->op != N_CON)) { n = l; l = r; r = n; }
    if (r->op == N_CON) {
        if (op == N_SUB) { op = N_ADD; r = con(r->t, -r->val); }
        if (op == N_ADD) {
            if (r->val == 0) return cast(l, t);
            if (l->op == N_ADR) return adr(t, l->s, (int)fit(&tint, l->val + r->val));
            if (l->op == N_ADD && l->r->op == N_CON)
                return node(N_ADD, t, l->l, con(r->t, l->r->val + r->val));
            if (l->op == N_ADD && l->r->op == N_ADR)
                return node(N_ADD, t, l->l, adr(l->r->t, l->r->s, (int)fit(&tint, l->r->val + r->val)));
        }
        if (op == N_MUL || op == N_DIVU || op == N_MODU) {
            if (r->val == 1) return op == N_MODU ? node(N_COMMA, t, l, con(t, 0L)) : cast(l, t);
            k = power(r->val);
            if (k > 0) {
                if (op == N_MODU) { op = N_AND; r = con(r->t, r->val - 1); }
                else { op = op == N_MUL ? N_SHL : N_SHRU; r = con(&tint, k); }
            }
        }
    }
    return node(op, t, l, r);
}

/* p + n * the size of what p points to */
static struct node *element(int op, struct node *p, struct node *n)
{
    unsigned size = bare(p->t->to)->size;

    if (!size) fail("the size of what this points to is not known", 0);
    return make(op, p->t, p, make(N_MUL, &tint, n, con(&tint, (long)size)));
}

/* the operator with the numbers l and r, or pointers */
static struct node *binary(int op, struct node *l, struct node *r)
{
    struct type *t;
    int uns, k;

    l = operand(l); r = operand(r);
    if (op == N_ADD && isptr(r->t)) { struct node *n = l; l = r; r = n; }
    if (isptr(l->t) && op == N_ADD) { integer(r); return element(op, l, cast(r, &tint)); }
    if (isptr(l->t) && op == N_SUB) {
        if (!isptr(r->t)) { integer(r); return element(op, l, cast(r, &tint)); }
        if (!same(l->t->to, r->t->to)) fail("pointers to different types", 0);
        t = bare(l->t->to);
        if (!t->size) fail("the size of what this points to is not known", 0);
        l = make(N_SUB, &tint, cast(l, &tint), cast(r, &tint));
        if (t->size == 1) return l;
        k = power((long)t->size);
        return k > 0 ? make(N_SHR, &tint, l, con(&tint, (long)k)) : make(N_DIV, &tint, l, con(&tint, (long)t->size));
    }
    if (op >= N_EQ && op <= N_GEU && (isptr(l->t) || isptr(r->t))) {
        if (!isptr(l->t) && !isnull(l)) fail("a pointer and a number", 0);
        if (!isptr(r->t) && !isnull(r)) fail("a pointer and a number", 0);
        if (isptr(l->t) && isptr(r->t) && l->t->to->kind != VOID && r->t->to->kind != VOID
            && !same(l->t->to, r->t->to)) fail("pointers to different types", 0);
        t = &tuint;
    } else {
        if (op >= N_MOD && op <= N_SHRU) { integer(l); integer(r); }
        else { numeric(l); numeric(r); }
        t = l->t;
        if (op == N_SHL || op == N_SHR) r = cast(r, &tint);
        else {
            if (r->t->kind > t->kind) t = r->t;         /* (they are in that order) */
            l = cast(l, t); r = cast(r, t);
        }
    }
    uns = t->kind == UINT || t->kind == ULONG;
    if (op >= N_EQ && op <= N_GEU) t = &tint;
    if (uns)
        switch (op) {
        case N_DIV: op = N_DIVU; break;
        case N_MOD: op = N_MODU; break;
        case N_SHR: op = N_SHRU; break;
        case N_LT: op = N_LTU; break;
        case N_LE: op = N_LEU; break;
        case N_GT: op = N_GTU; break;
        case N_GE: op = N_GEU; break;
        }
    if (checks && op <= N_MUL && t->kind == INT && (l->op != N_CON || r->op != N_CON)) return node(op + (N_ADDV - N_ADD), t, l, r);
    return make(op, t, l, r);
}

/* ---------------------------------------------------------- expressions: reading */
/* is there a const in a struct? */
static int constfield(struct type *t)
{
    struct sym *f;

    if (t->kind != STRUCT) return 0;
    for (f = t->list; f; f = f->next) {
        t = f->type;
        while (t->kind == ARRAY) t = t->to;
        if (isconst(t) || constfield(t)) return 1;
    }
    return 0;
}

static struct node *place(struct node *n)
{
    if (n->op != N_IND || n->t->kind == ARRAY || n->t->kind == FUNC) fail("this cannot be changed", 0);
    if (isconst(n->l->t->to) || constfield(n->t)) fail("this is const", 0);
    return n;
}

static int room(unsigned size);

/* The place n, so that it can be there twice: if its address is no variable's, it is put aside, by *before */
static struct node *stable(struct node *n, struct node **before)
{
    struct node *a = n->l, *m;

    if (a->op == N_ADR) return n;
    m = ind(adr(ptrto(a->t), 0, room(2)));
    *before = node(N_ASG, a->t, m, a);
    m = ind(ind(m->l));
    m->val = n->val;
    return m;
}

static struct node *after1(struct node *before, struct node *n)
{
    return before ? node(N_COMMA, n->t, before, n) : n;
}

static int cheap(struct node *c);

/* the bit field l = v. v first: it may change the same word */
static struct node *setbits(struct node *l, struct node *v)
{
    struct node *before = 0, *n;
    int at = (int)l->val >> 4;
    unsigned mask = (1 << (l->val & 15)) - 1;
    struct type *t = l->t;

    v = cast(v, &tuint);
    if (!cheap(v)) {
        n = ind(adr(ptrto(&tuint), 0, room(2)));
        before = node(N_ASG, &tuint, n, v);
        v = ind(n->l);
    }
    v = make(N_AND, &tuint, v, con(&tuint, (long)mask));
    if (at) v = make(N_SHL, &tuint, v, con(&tint, (long)at));
    n = make(N_AND, &tuint, node(N_HOLE, &tuint, 0, 0), con(&tuint, (long)(unsigned)~(mask << at)));
    n = node(N_OPASG, t, ind(l->l), make(N_OR, &tuint, n, v));
    return after1(before, bits(n, (int)l->val));
}

static struct node *change(int op, struct node *n, int down)
{
    int k = 1;
    struct node *m, *before = 0;

    place(n);
    if (isptr(n->t)) {
        k = bare(n->t->to)->size;
        if (!k) fail("the size of what this points to is not known", 0);
    } else numeric(n);
    if (n->val || isreal(n->t) || (checks && n->t->kind == INT)) {      /* n += k; the value before is taken first */
        n = stable(n, &before);
        m = binary(N_ADD, value(n), con(&tint, (long)(down ? -k : k)));
        m = n->val ? setbits(n, m) : node(N_ASG, n->t, n, m);
        if (op == N_POST) m = node(N_FIRST, value(n)->t, value(n), m);
        return after1(before, m);
    }
    if (wide(n->t)) {                   /* n += k, and for the value before, - k again */
        m = con(n->t, (long)(down ? -k : k));
        if (n->l->op == N_ADR) m = node(N_ASG, n->t, n, make(N_ADD, n->t, ind(n->l), m));
        else m = node(N_OPASG, n->t, n, make(N_ADD, n->t, node(N_HOLE, n->t, 0, 0), m));
        return op == N_PRE ? m : node(N_CAST, n->t, make(N_ADD, n->t, m, con(n->t, (long)(down ? k : -k))), 0);
    }
    n = node(op, n->t, n, 0);
    n->val = down ? -k : k;
    return n;
}

static int newthing(void)
{
    return ++things;
}

/* a function's number: it gets one when it is used, as the most of what a header declares never is, and each takes c3's memory */
static int funcno(struct sym *f)
{
    if (!f->val) f->val = newthing();
    return f->val;
}

static struct sym *findfield(struct type *t, struct name *n)
{
    struct sym *f;

    for (f = t->list; f; f = f->next) if (f->name == n) return f;
    fail("no such field:", n->s);
    return 0;
}

/* the field that comes next, of the struct at address a */
static struct node *field(struct node *a)
{
    struct sym *f;
    struct type *t;

    next();
    if (!isptr(a->t) || a->t->to->kind != STRUCT) fail("this is not a struct", 0);
    if (tok != T_ID) fail("a field's name is missing", 0);
    f = findfield(bare(a->t->to), id);
    next();
    t = isconst(a->t->to) ? constof(f->type) : f->type;
    a = ind(make(N_ADD, ptrto(t), a, con(&tint, (long)f->val)));
    a->val = f->given;
    return a;
}

/* Function types: each only once, as many functions look the same. f and its parameters are temporary */
struct ftype { struct type t; struct ftype *next; };
static struct ftype *ftypes[HASH];

static struct type *shared(struct type *f)
{
    struct ftype *t, **h;
    struct sym *p, *q, **last;

    h = &ftypes[((unsigned)(size_t)f->to / 2 + (f->list ? (unsigned)(size_t)f->list->type / 4 : 0)) & (HASH - 1)];
    for (t = *h; t; t = t->next) {
        if (t->t.to != f->to || t->t.known != f->known || t->t.dots != f->dots) continue;
        for (p = t->t.list, q = f->list; p && q && p->type == q->type; p = p->next, q = q->next) ;
        if (!p && !q) return &t->t;
    }
    t = (struct ftype *)perm(sizeof(struct ftype));
    t->t = *f;
    t->t.ptr = 0;
    t->next = *h;
    *h = t;
    last = &t->t.list;
    for (q = f->list; q; q = q->next) {
        *last = p = (struct sym *)perm(offsetof(struct sym, name));   /* no more than the type */
        p->type = q->type;
        last = &p->next;
    }
    *last = 0;
    return &t->t;
}

static struct sym *newfunc(struct name *n, struct type *t)
{
    struct sym *s = (struct sym *)perm(SMALL);

    s->name = n; s->kind = FUNCT; s->type = t;
    s->next = funcs; funcs = s;
    return s;
}

/* With -g the library's functions are not checked, but what they are given: these take no null pointer */
static char takers[] = " strcpy strncpy strcat strncat strcmp strncmp strcoll strchr strrchr strlen strspn strcspn strpbrk \
strstr memcpy memmove memset memcmp memchr atoi atol atof printf fprintf sprintf puts fputs gets fgets \
fopen fclose fread fwrite fgetc fputc ungetc fseek ftell rewind scanf fscanf sscanf remove rename getenv qsort \
gget gput play ";

static int ptaker(struct node *f)
{
    char *p, *s;
    int k;

    if (!checks || f->op != N_ADR || !f->s || f->s->kind != FUNCT) return 0;
    s = f->s->name->s;
    k = strlen(s);
    for (p = takers; (p = strchr(p, ' ')) != 0 && p[1]; ) if (strncmp(++p, s, k) == 0 && p[k] == ' ') return 1;
    return 0;
}

/* how much an argument takes */
static unsigned argsize(struct type *t)
{
    return t->size < 2 ? 2 : (t->size + 1) / 2 * 2;
}

static struct node *call(struct node *f)
{
    struct type *t, *res;
    struct sym *p;
    struct node *n, *a, *list = 0, **r;
    unsigned size = 0;
    int taker, given;

    f = value(f);
    if (!isptr(f->t) || f->t->to->kind != FUNC) fail("this is not a function", 0);
    t = f->t->to;
    p = t->list;
    taker = ptaker(f);
    next();
    if (tok != ')') do {
        a = assign();
        given = taker && p && p->type->kind == PTR;
        if (p) { a = convert(a, p->type); p = p->next; }
        else {
            if (t->known && !t->dots) fail("too many arguments", 0);
            a = value(a);
            if (a->t->kind != STRUCT) a = operand(a);
            if (a->t->kind == FLOAT) a = cast(a, &tdouble);
        }
        if (a->t->kind == VOID) fail("this has no value", 0);
        list = node(N_ARG, a->t, a, list);              /* the last one first */
        list->val = given;
        size += argsize(a->t);
    } while (have(','));
    want(')');
    if (p) fail("too few arguments", 0);
    res = bare(t->to);
    if (res->kind == STRUCT) {          /* its place is the first argument, and the result */
        a = adr(ptrto(res), 0, room(res->size));
        for (r = &list; *r; r = &(*r)->r) ;
        *r = node(N_ARG, a->t, a, 0);
        size += 2;
    }
    if (size > 255) fail("the arguments are too large", 0);
    n = node(N_CALL, res->kind == STRUCT ? ptrto(res) : res, f, list);
    n->val = size;
    return res->kind == STRUCT ? ind(n) : n;
}

static int indata;              /* the variable whose data is being written, 0 for none */
static char bytes[64];          /* its next bytes */
static int nbytes;

static void dataline(void)
{
    int k;

    if (!nbytes) return;
#ifndef OS9
    if (text) {
        for (k = 0; k < nbytes; k++) fprintf(out, k ? ",%d" : " byte %d", bytes[k] & 255);
        fprintf(out, "\n");
        nbytes = 0;
        return;
    }
#endif
    putc(O_byte, out);
    putc(nbytes, out);
    for (k = 0; k < nbytes; k++) putc(bytes[k], out);
    nbytes = 0;
}

static void databyte(int c)
{
    bytes[nbytes++] = c;
    if (nbytes == sizeof bytes) dataline();
}

static void zeros(unsigned n)
{
    if (n) { dataline(); op1(O_zero, (int)n); }
}

/* The string just read, as an address. The strings of a function are one variable, so that c3 has less to remember */
static struct sym *strings;
static unsigned strsize;

static struct node *string(void)
{
    struct node *n;
    int k;

    if (!strings || (strsize + slen > 1500 && !indata)) {
        strings = (struct sym *)perm(SMALL);
        strings->val = newthing();
        strsize = 0;
    }
#ifndef OS9
    if (text) {
        fprintf(out, " data G%d\n byte %d", strings->val, str[0] & 255);
        for (k = 1; k <= slen; k++) fprintf(out, ",%d", str[k] & 255);
        fprintf(out, "\n");
        if (indata) fprintf(out, " data G%d\n", indata);
    } else
#endif
    {
        op1(O_str, strings->val);
        out2(slen + 1);
        for (k = 0; k <= slen; k++) putc(str[k], out);
    }
    n = ind(adr(ptrto(mktype(ARRAY, &tchar, slen + 1)), strings, (int)strsize));
    strsize += slen + 1;
    return n;
}

/* n, an index of an array of type t, to be checked; but [1], at the end of a struct, often has more */
static struct node *within(struct type *t, struct node *n)
{
    unsigned k;

    if (t->kind != ARRAY || !t->size || (k = t->size / t->to->size) == 1) return n;
    n = operand(n);
    integer(n);
    n = cast(n, &tint);
    if (n->op == N_CON && n->val >= 0 && n->val <= k) return n;
    n = node(N_RNG, &tint, n, 0);
    n->val = k;
    return n;
}

static struct node *after(struct node *n)
{
    for (;;)
        switch (tok) {
        case '[':
            next();
            n = binary(N_ADD, n, checks ? within(n->t, expr()) : expr());
            want(']');
            if (!isptr(n->t)) fail("this is not an array", 0);
            n = ind(n);
            break;
        case '(': n = call(n); break;
        case '.':
            if (n->op != N_IND) fail("this is not a struct", 0);
            n = field(n->l);
            break;
        case T_ARROW: n = field(value(n)); break;
        case T_INC: next(); n = change(N_POST, n, 0); break;
        case T_DEC: next(); n = change(N_POST, n, 1); break;
        default: return n;
        }
}

static struct node *primary(void)
{
    struct node *n = 0;
    struct sym *s;
    struct type *t;

    switch (tok) {
    case T_NUM:
        n = isreal(numtype) ? realcon(numtype, numreal) : con(numtype, (long)numval);
        next();
        break;
    case T_STR:
        dataline();
        n = string();
        next();
        break;
    case T_ID:
        s = symof(id);
        if (!s) {
            struct name *nm = id;

            next();
            if (tok != '(') fail("not declared:", nm->s);
            t = (struct type *)temp(sizeof(struct type));
            t->kind = FUNC; t->to = &tint;
            s = newfunc(nm, shared(t));
            t = s->type;
            setsym(nm, s);                /* (for the rest of the program) */
        } else next();
        if (s->given & 16) s = s->real;
        if (s->kind == ENUMC) n = con(&tint, (long)s->val);
        else if (s->kind == LOCAL) n = ind(adr(ptrto(s->type), 0, s->val));
        else if (s->kind == TYPEDEF) fail("this is a type:", s->name->s);
        else n = ind(adr(ptrto(s->type), s, 0));
        break;
    default:
        fail("an expression is missing", 0);
    }
    return after(n);
}

/* &a[n] may be the address behind the last element: is that index in n? */
static int beyond(struct node *n)
{
    if (n->op == N_MUL || n->op == N_SHL) n = n->l;
    if (n->op != N_RNG) return 0;
    n->val++;
    return 1;
}

static struct node *unary(void)
{
    struct node *n;
    struct type *t;
    int k = tok;

    switch (k) {
    case T_INC: case T_DEC:
        next();
        return change(N_PRE, unary(), k == T_DEC);
    case '*':
        next();
        n = value(unary());
        if (!isptr(n->t) || n->t->to->kind == VOID) fail("this does not point to anything", 0);
        return ind(n);
    case '&':
        next();
        k = tok == T_ID && symof(id) && symof(id)->kind == LOCAL && symof(id)->given & 32;
        n = unary();
        if (k && n->op == N_IND && n->l->op == N_ADR) fail("a register has no address", 0);
        if (n->op != N_IND || n->val) fail("this has no address", 0);
        n = n->l;
        if (checks && n->op == N_ADD && !beyond(n->r)) beyond(n->l);
        return n;
    case '+': case '-': case '~':
        next();
        n = operand(unary());
        numeric(n);
        if (k == '~') integer(n);
        if (k == '+') return n;
        if (n->op == N_REAL) return realcon(n->t, -real(n));
        if (n->op == N_CON) return con(n->t, k == '-' ? -n->val : ~n->val);
        return node(k == '~' ? N_COM : checks && n->t->kind == INT ? N_NEGV : N_NEG, n->t, n, 0);
    case '!':
        next();
        n = operand(unary());
        if (n->op == N_CON) return con(&tint, (long)!n->val);
        if (n->op == N_REAL) return con(&tint, (long)(real(n) == 0));
        return node(N_NOT, &tint, n, 0);
    case K_SIZEOF:
        next();
        if (tok == '(') {
            next();
            if (istype()) { t = typename(); want(')'); }
            else {
                n = expr();
                want(')');
                t = after(n)->t;                /* (it may be only the beginning) */
            }
        } else t = unary()->t;
        t = bare(t);
        if (!t->size) fail("this size is not known", 0);
        return con(&tuint, (long)t->size);
    case '(':
        next();
        if (istype()) {
            t = bare(typename());
            want(')');
            n = value(unary());
            if (t->kind == VOID) return node(N_CAST, t, n, 0);
            if (n->t->kind == VOID || n->t->kind == STRUCT || t->kind == STRUCT || t->kind == ARRAY || t->kind == FUNC)
                fail("this type cannot be converted", 0);
            if ((isptr(t) && isreal(n->t)) || (isreal(t) && isptr(n->t))) fail("this type cannot be converted", 0);
            return cast(n, t);
        }
        n = expr();
        want(')');
        return after(n);
    }
    return primary();
}

/* a binary operator: how strongly it binds, 0 if tok is none; and what it does */
static int binop;               

static int binding(void)
{
    switch (tok) {
    case '*': binop = N_MUL; return 10;
    case '/': binop = N_DIV; return 10;
    case '%': binop = N_MOD; return 10;
    case '+': binop = N_ADD; return 9;
    case '-': binop = N_SUB; return 9;
    case T_SHL: binop = N_SHL; return 8;
    case T_SHR: binop = N_SHR; return 8;
    case '<': binop = N_LT; return 7;
    case '>': binop = N_GT; return 7;
    case T_LE: binop = N_LE; return 7;
    case T_GE: binop = N_GE; return 7;
    case T_EQ: binop = N_EQ; return 6;
    case T_NE: binop = N_NE; return 6;
    case '&': binop = N_AND; return 5;
    case '^': binop = N_XOR; return 4;
    case '|': binop = N_OR; return 3;
    case T_ANDAND: binop = N_ANDAND; return 2;
    case T_OROR: binop = N_OROR; return 1;
    }
    return 0;
}

/* operators that bind at least as strongly as min */
static struct node *operators(int min)
{
    struct node *l = unary(), *r;
    int b, op;

    while ((b = binding()) >= min) {
        op = binop;
        next();
        r = operators(b + 1);
        if (op == N_ANDAND || op == N_OROR) {
            l = operand(l); r = operand(r);
            if (l->op == N_CON) {
                if ((op == N_ANDAND) == (l->val == 0)) l = con(&tint, (long)(op == N_OROR));
                else l = r->op == N_CON ? con(&tint, (long)(r->val != 0)) : node(N_NOT, &tint, node(N_NOT, &tint, r, 0), 0);
            } else l = node(op, &tint, l, r);
        } else l = binary(op, l, r);
    }
    return l;
}

static struct node *conditional(void)
{
    struct node *n = operators(1), *a, *b;
    struct type *t;

    if (tok != '?') return n;
    n = operand(n);
    next();
    a = value(expr());
    want(':');
    b = value(conditional());
    if (isnum(a->t) && isnum(b->t)) {
        a = operand(a); b = operand(b);
        t = a->t->kind > b->t->kind ? a->t : b->t;
    } else if (isptr(a->t) && (isnull(b) || (isptr(b->t) && b->t->to->kind == VOID))) t = isnull(b) ? a->t : b->t;
    else if (isptr(b->t) && isnull(a)) t = b->t;
    else {
        t = a->t;
        if (isptr(t) && isptr(b->t) && isconst(b->t->to)) { t = b->t; a = convert(a, t); }
        else if (t->kind != VOID || b->t->kind != VOID) b = convert(b, t);
    }
    if (t->kind == STRUCT) {            /* the address of one or the other */
        t = ptrto(t);
        return ind(node(N_COND, t, n, node(N_COMMA, t, a->l, b->l)));
    }
    if (n->op == N_CON) return cast(n->val ? a : b, t);
    if (t->kind != VOID) { a = cast(a, t); b = cast(b, t); }
    return node(N_COND, t, n, node(N_COMMA, t, a, b));
}

static struct node *assign(void)
{
    struct node *l = conditional(), *r;
    int op;

    switch (tok) {
    case '=':
        place(l);
        next();
        r = convert(assign(), l->t);
        if (l->val) return setbits(l, r);
        r = node(N_ASG, l->t, l, r);
        return l->t->kind == STRUCT ? ind(node(N_CAST, ptrto(l->t), r, 0)) : r;
    case T_ADDA: op = N_ADD; break;
    case T_SUBA: op = N_SUB; break;
    case T_MULA: op = N_MUL; break;
    case T_DIVA: op = N_DIV; break;
    case T_MODA: op = N_MOD; break;
    case T_ANDA: op = N_AND; break;
    case T_ORA: op = N_OR; break;
    case T_XORA: op = N_XOR; break;
    case T_SHLA: op = N_SHL; break;
    case T_SHRA: op = N_SHR; break;
    default: return l;
    }
    place(l);
    next();
    r = assign();
    if (l->val) {
        struct node *before = 0;

        l = stable(l, &before);
        return after1(before, setbits(l, convert(binary(op, value(l), r), l->t)));
    }
    if (l->l->op == N_ADR)              /* a variable: l = l op r */
        return node(N_ASG, l->t, l, convert(binary(op, ind(l->l), r), l->t));
    /* the address stays on the stack, the hole stands for what was loaded from there */
    r = binary(op, node(N_HOLE, l->t, 0, 0), r);
    return node(N_OPASG, l->t, l, convert(r, l->t));
}

static struct node *expr(void)
{
    struct node *n = assign();

    while (have(',')) {
        struct node *r = value(assign());

        n = node(N_COMMA, r->t, n, r);
    }
    return n;
}

static long constant4(void)
{
    struct node *n = value(conditional());

    if (n->op != N_CON) fail("a constant is needed", 0);
    return convert(n, &tlong)->val;             /* (0xffff is no -1 there) */
}
static int constant(void) { return (int)fit(&tint, constant4()); }

/* the value after #if: an int is a long there */
static int ifvalue(void)
{
    char *t = tempp;
    struct node *n;
    int k, oldtok = tok, oldahead = ahead, oldlen = slen;  /* (we are in the middle of next) */

    inif = 1;
    ahead = 0;
    tint.kind = LONG; tuint.kind = ULONG;
    next();
    n = value(conditional());
    if (n->op != N_CON || tok != T_END) fail("a constant is needed", 0);
    tint.kind = INT; tuint.kind = UINT;
    inif = 0;
    tok = oldtok; ahead = oldahead; slen = oldlen;
    k = n->val != 0;
    release(t);
    return k;
}

/* ----------------------------------------------------------- expressions: code */
static uchar opnames[] = { 0, 0, 0, 0, 0,
    O_addp, O_sub, O_mul, O_div, O_divu, O_mod, O_modu, O_and, O_or, O_xor, O_shl, O_shr, O_shru,
    O_eq, O_ne, O_lt, O_le, O_gt, O_ge, O_ltu, O_leu, O_gtu, O_geu, O_neg, O_com, O_not,
    O_addv, O_subv, O_mulv, O_negv };

static uchar longnames[] = { 0, 0, 0, 0, 0,
    O_ladd, O_lsub, O_lmul, O_ldiv, O_ldivu, O_lmod, O_lmodu, O_land, O_lor, O_lxor, O_lshl, O_lshr, O_lshru };

static void gen(struct node *n, int used);
static void cond(struct node *n, int l, int sense);

/* the k bytes of v, a double or a float, as the CoCo has them, the highest first */
static void inmemory(uchar *b, int k, double v)
{
    float f;

    if (k == 8) memcpy(b, &v, 8);
    else { f = (float)v; memcpy(b, &f, 4); }
#ifndef OS9
    {
        uchar c;
        int i;

        for (i = 0; i < k / 2; i++) { c = b[i]; b[i] = b[k - 1 - i]; b[k - 1 - i] = c; }
    }
#endif
}

static int isbyte(int v) { return v >= -128 && v < 128; }

/* variables in the frame that an instruction with a byte reaches */
static int near(struct node *a) { return a->op == N_ADR && !a->s && isbyte((int)a->val); }

static int narrow(struct type *t) { return t->kind == CHAR || t->kind == UCHAR; }

/* what is on top goes away */
static void drop(struct type *t)
{
    int k = words(t);

    if (k == 4) op0(O_ddrop);
    else if (k == 2) { op0(O_drop); op0(O_drop); }
    else op0(O_drop);
}

/* address a, where something is taken or put. Only the program's own $FF00 and up, the hardware, is not checked */
static void genplace(struct node *a)
{
    gen(a, 1);
    if (checks && a->op != N_ADR && !(a->op == N_CON && (a->val & 0xff00) == 0xff00)) op0(O_chk);
}

static void load(struct node *a, struct type *t)
{
    if (words(t) > 1) { genplace(a); op0(words(t) == 4 ? O_dld : O_lld); return; }
    if (a->op == N_ADR && a->s && a->s->kind != FUNCT) {
        opa(narrow(t) ? O_ldgc : O_ldg, a->s, (int)a->val, 0);
        if (t->kind == UCHAR) op0(O_zxt);
    } else if (near(a) || (a->op == N_ADR && !a->s && !narrow(t))) {
        op1(narrow(t) ? O_ldlc : O_ldl, (int)a->val);
        if (t->kind == UCHAR) op0(O_zxt);
    } else {
        genplace(a);
        op0(t->kind == CHAR ? O_ldc : t->kind == UCHAR ? O_ldu : O_ldi);
    }
}

/* what is on top goes to address a */
static void store(struct node *a, struct type *t)
{
    if (words(t) > 1) { genplace(a); op0(words(t) == 4 ? O_dsa : O_lsa); return; }
    if (a->op == N_ADR && a->s) opa(narrow(t) ? O_stgc : O_stg, a->s, (int)a->val, 0);
    else if (near(a) || (a->op == N_ADR && !narrow(t))) op1(narrow(t) ? O_stlc : O_stl, (int)a->val);
    else {
        genplace(a);
        op0(narrow(t) ? O_sac : O_sai);
    }
}

/* n, whose low byte is all that is wanted */
static struct node *lowbyte(struct node *n)
{
    while (n->op == N_CAST && !wide(n->l->t)) n = n->l;
    return n;
}

static void genasg(struct node *n, int used)
{
    struct node *a = n->l->l, *r = n->r;
    struct type *t = n->t;

    if (t->kind == STRUCT) {
        genplace(a);
        if (used) op0(O_dup);
        genplace(r->l);
        op1(O_mov, (int)t->size);
        return;
    }
    if (narrow(t) && !used) r = lowbyte(r);
    gen(r, 1);
    if (used) op0(words(t) == 4 ? O_ddup : words(t) == 2 ? O_ldup : O_dup);
    store(a, t);
}

static void genchange(struct node *n, int used)
{
    struct node *a = n->l->l;
    struct type *t = n->t;
    int c = narrow(t), local = near(a) && !c;

    if (local || (a->op == N_ADR && a->s && !c)) {
        if (used && n->op == N_POST) load(a, t);
        opa(local ? O_incl : O_incg, a->s, (int)a->val, (int)n->val);
        if (used && n->op == N_PRE) load(a, t);
        return;
    }
    genplace(a);
    if (n->op == N_POST && used) op1(c ? O_pincc : O_pinc, (int)n->val);
    else op1(c ? O_incmc : O_incm, (int)n->val);
    if (!used) op0(O_drop);
    else if (t->kind == UCHAR) op0(O_zxt);
}

/* a call's operand: how many bytes the arguments take, and 256 for each word of the result, for native code */
static void gencall(struct node *n, int used)
{
    struct node *a;
    int k = (int)n->val;

    for (a = n->r; a; a = a->r) {
        gen(a->l, 1);
        if (a->val) op0(O_chk);
        if (a->t->kind == STRUCT) { op1(O_con, (int)argsize(a->t)); op0(O_push); }
    }
    if (n->t->kind != DOUBLE && n->t->kind != VOID) k += words(n->t) << 8;
    a = n->l;
    if (a->op == N_ADR && a->s && a->s->kind == FUNCT) {
        opf(O_call, funcno(a->s), k);
        a->s->given |= 2;
    } else { genplace(a); op1(O_calli, k); }
    if (n->t->kind == DOUBLE) { if (used) op0(O_dres); }
    else if (!used && n->t->kind != VOID) drop(n->t);
}

/* a constant: its words, the last one first */
static void genreal(struct node *n)
{
    uchar b[8];
    int k = n->t->kind == DOUBLE ? 8 : 4;

    inmemory(b, k, real(n));
    while (k) { k -= 2; op1(O_con, (int)fit(&tint, (long)b[k] << 8 | b[k + 1])); }
}

/* the instruction that makes a number of one kind one of another; only LONG and ULONG can be with a FLOAT or DOUBLE */
static int conversion(int from, int to)
{
    if (from == FLOAT) return to == DOUBLE ? O_f2d : to == ULONG ? O_f2ul : O_f2l;
    if (from == DOUBLE) return to == FLOAT ? O_d2f : to == ULONG ? O_d2ul : O_d2l;
    if (to == FLOAT) return from == ULONG ? O_ul2f : O_l2f;
    return from == ULONG ? O_ul2d : O_l2d;
}

/* code for n; its value stays on top if it is used */
static void gen(struct node *n, int used)
{
    int l, m;

    switch (n->op) {
    case N_HOLE:                        /* it is on the stack already */
        if (!used) drop(n->t);
        return;
    case N_REAL:
        if (used) genreal(n);
        return;
    case N_CON:
        if (!used) return;
        op1(O_con, (int)fit(&tint, n->val));
        if (wide(n->t)) op1(O_con, (int)(n->val >> 16));
        return;
    case N_ADR:
        if (!used) return;
        if (n->s && n->s->kind == FUNCT) { opf(O_lap, funcno(n->s), 0); n->s->given |= 2; }
        else opa(n->s ? O_lag : O_lal, n->s, (int)n->val, 0);
        return;
    case N_IND:
        if (!used) gen(n->l, 0);
        else if (n->t->kind == STRUCT) genplace(n->l);
        else load(n->l, n->t);
        return;
    case N_ASG: genasg(n, used); return;
    case N_OPASG:
        genplace(n->l->l);
        op0(O_dup);
        op0(n->t->kind == CHAR ? O_ldc : n->t->kind == UCHAR ? O_ldu : words(n->t) == 4 ? O_dld : words(n->t) == 2 ? O_lld : O_ldi);
        gen(n->r, 1);
        if (words(n->t) == 4) op0(used ? O_dtei : O_dsti);
        else if (words(n->t) == 2) op0(used ? O_ltei : O_lsti);
        else op0(narrow(n->t) ? used ? O_tec : O_stc : used ? O_tei : O_sti);
        return;
    case N_PRE: case N_POST: genchange(n, used); return;
    case N_CALL: gencall(n, used); return;
    case N_COMMA:
        gen(n->l, 0);
        gen(n->r, used);
        return;
    case N_FIRST:
        gen(n->l, used);
        gen(n->r, 0);
        return;
    case N_CAST:
        if (n->t->kind != VOID && (isreal(n->t) || isreal(n->l->t))) {
            gen(n->l, used);
            if (used) op0(conversion(n->l->t->kind, n->t->kind));
        } else if (used && n->t->kind == CHAR) { gen(lowbyte(n), 1); op0(O_sxt); }
        else if (used && n->t->kind == UCHAR) { gen(lowbyte(n), 1); op0(O_zxt); }
        else if (used && wide(n->t) && !wide(n->l->t)) {
            gen(n->l, 1);
            if (n->l->t->kind == INT || n->l->t->kind == CHAR) op0(O_i2l);
            else op1(O_con, 0);
        } else {
            gen(n->l, used);
            if (used && !wide(n->t) && wide(n->l->t)) op0(O_drop);
        }
        return;
    case N_COND:
        l = ++labels; m = ++labels;
        cond(n->l, l, 0);
        gen(n->r->l, used);
        jump(O_jmp, m);
        label(l);
        gen(n->r->r, used);
        label(m);
        return;
    case N_RNG:
        gen(n->l, used);
        if (used) opa(O_rng, 0, 0, (int)n->val);
        return;
    case N_NEG: case N_COM: case N_NOT: case N_NEGV:
        gen(n->l, used);
        if (!used) return;
        if (isreal(n->l->t)) {
            l = n->l->t->kind == DOUBLE;
            if (n->op == N_NEG) { op0(l ? O_dneg : O_fneg); return; }
            op0(l ? O_dtst : O_ftst);
        } else if (wide(n->l->t)) op0(n->op == N_NEG ? O_lneg : n->op == N_COM ? O_lcom : O_ltst);
        if (!wide(n->l->t) || n->op == N_NOT) op0(opnames[n->op]);
        return;
    }
    if (n->op == N_ANDAND || n->op == N_OROR || (used && n->op >= N_EQ && n->op <= N_GEU)) {
        l = ++labels; m = ++labels;             /* 1 or 0 */
        cond(n, l, 0);
        if (used) op1(O_con, 1);
        jump(O_jmp, m);
        label(l);
        if (used) op1(O_con, 0);
        label(m);
        return;
    }
    if (!used) { gen(n->l, 0); gen(n->r, 0); return; }
    gen(n->l, 1);
    if (words(n->t) > 1) {
        gen(n->r, 1);
        op0(isreal(n->t) ? (n->t->kind == DOUBLE ? O_dadd : O_fadd) + (n->op - N_ADD) : longnames[n->op]);
        return;
    }
    if (n->op == N_ADD) {
        if (n->r->op == N_CON) { op1(O_adi, (int)n->r->val); return; }
        if (n->r->op == N_ADR && n->r->s && n->r->s->kind != FUNCT) { opa(O_adp, n->r->s, (int)n->r->val, 0); return; }
        if (n->r->op == N_ADR && !n->r->s) { op1(O_adl, (int)n->r->val); return; }
    }
    if (n->op == N_SHL && n->r->op == N_CON && n->r->val == 1) { op0(O_lsl1); return; }
    gen(n->r, 1);
    op0(opnames[n->op]);
}

/* to l if n is true (sense 1) or false (0), or else on */
static void cond(struct node *n, int l, int sense)
{
    int m;

    switch (n->op) {
    case N_CON:
        if ((n->val != 0) == sense) jump(O_jmp, l);
        return;
    case N_NOT:
        cond(n->l, l, !sense);
        return;
    case N_ANDAND: case N_OROR:
        if ((n->op == N_OROR) == sense) {       /* each of the two can decide it */
            cond(n->l, l, sense);
            cond(n->r, l, sense);
        } else {
            m = ++labels;
            cond(n->l, m, !sense);
            cond(n->r, l, sense);
            label(m);
        }
        return;
    }
    if (n->op >= N_EQ && n->op <= N_GEU) {
        gen(n->l, 1);
        gen(n->r, 1);
        if (words(n->l->t) > 1) {                       /* that says how they are, compared with 0 */
            op0(n->l->t->kind == DOUBLE ? O_dcmp : n->l->t->kind == FLOAT ? O_fcmp : n->op >= N_LTU ? O_lcmpu : O_lcmp);
            op1(O_con, 0);
            op0(opnames[n->op >= N_LTU ? n->op - N_LTU + N_LT : n->op]);
        } else op0(opnames[n->op]);
    } else {
        gen(n, 1);
        if (words(n->t) > 1) op0(n->t->kind == DOUBLE ? O_dtst : n->t->kind == FLOAT ? O_ftst : O_ltst);
    }
    jump(sense ? O_jt : O_jf, l);
}

/* ------------------------------------------------------------- declarations */
static int storage;             /* K_EXTERN and the like, 0 for none */
static struct name *declname;   /* what declarator() found */
static struct sym *params;      /* and the parameters, if it is a function */

static int istype(void)
{
    if (tok == T_ID) return symof(id) && symof(id)->kind == TYPEDEF;
    switch (tok) {
    case K_CHAR: case K_CONST: case K_DOUBLE: case K_ENUM: case K_FLOAT: case K_INT: case K_LONG:
    case K_SHORT: case K_SIGNED: case K_STRUCT: case K_UNION: case K_UNSIGNED: case K_VOID: case K_VOLATILE:
        return 1;
    }
    return 0;
}

static int isstorage(void)
{
    return tok == K_AUTO || tok == K_EXTERN || tok == K_REGISTER || tok == K_STATIC || tok == K_TYPEDEF;
}

static struct type *declarator(struct type *t);
static struct type *specifier(void);

static struct type *structure(int isunion)
{
    struct type *t, *base;
    struct sym *s = 0, *f, *last = 0;
    struct name *tag = 0;
    unsigned size = 0, bit = 16;        /* the next bit of the last word */
    int many;

    stay = 1;
    next();
    if (tok == T_ID) { tag = id; s = findtag(id); next(); }
    if (s && (tok == '{' || tok == ';') && !inblock(tag, 1)) s = 0;     /* another one, for this block */
    if (s && s->type->kind != STRUCT) fail("this is an enum:", tag->s);
    if (s && tok != '{') return s->type;
    if (s && s->type->known) fail("defined twice:", tag->s);
    if (s) t = s->type;
    else {
        t = mktype(STRUCT, 0, 0);
        if (tag) declare(tag, TAG, t);
    }
    if (!have('{')) return t;
    while (tok != '}') {
        base = specifier();
        do {
            f = (struct sym *)perm(SMALL);
            f->kind = FIELD;
            declname = 0;
            f->type = tok == ':' ? base : declarator(base);
            f->name = declname;
            keep(declname);
            for (s = t->list; s; s = s->next) if (s->name == f->name) fail("declared twice:", declname->s);
            if (have(':')) {
                many = constant();
                if (f->type->kind != INT && f->type->kind != UINT) fail("a bit field must be an int", 0);
                if (many < 0 || many > 16 || (!many && f->name)) fail("a bit field with too many bits, or none", 0);
                if (!many) { bit = 16; continue; }              /* the next one begins a new word */
                if (isunion || bit + many > 16) {
                    bit = 0;
                    if (!isunion) size += 2; else if (!size) size = 2;
                }
                f->val = isunion ? 0 : (int)size - 2;
                f->given = bit << 4 | (many & 15);
                bit += many;
                if (!f->name) continue;
            } else {
                if (!f->name) fail("a field's name is missing", 0);
                if (!f->type->size) fail("the size of this field is not known:", f->name->s);
                f->val = isunion ? 0 : (int)size;
                if (!isunion) size += f->type->size;
                else if (f->type->size > size) size = f->type->size;
                bit = 16;
            }
            if (last) last->next = f; else t->list = f;
            last = f;
        } while (have(','));
        want(';');
    }
    next();
    t->size = size;
    t->known = 1;
    t->isunion = isunion;
    return t;
}

static int plain;               /* in the beginning of a declaration outside of functions */

static struct type *enumeration(void)
{
    int v = 0;
    struct name *n;
    struct sym *s;

    next();
    if (tok == T_ID) {
        n = id;
        next();
        s = tok == '{' ? inblock(n, 1) : findtag(n);
        if (s && s->type->kind == STRUCT) fail("this is a struct:", n->s);
        if (s && tok == '{') fail("defined twice:", n->s);
        if (!s) declare(n, TAG, &tint);
    }
    if (have('{')) {
        while (tok != '}') {
            if (tok != T_ID) fail("a name is missing", 0);
            n = id;
            next();
            if (level ? inblock(n, 0) != 0 : symof(n) != 0) fail("declared twice:", n->s);
            if (have('=')) v = constant();
            if (!level && !n->key && !n->sym) { n->key = VALUE; n->sym = (struct sym *)(size_t)(unsigned)v++; }
            else declare(n, ENUMC, &tint)->val = v++;
            if (plain) bury();                  /* (they are many) */
            if (!have(',')) break;
        }
        want('}');
    }
    return &tint;
}

/* the type that a declaration begins with */
static struct type *specifier(void)
{
    struct type *t = 0;
    int sign = 0, any = 0, sh = 0, l = 0, two = 0, con = 0, sto;

    storage = 0;
    for (;;) {
        if (isstorage()) {
            if (storage) two = 1;
            storage = tok;
            if (tok == K_EXTERN || tok == K_TYPEDEF) stay = 1;
            next();
            continue;
        }
        if (t && istype() && tok != T_ID && tok != K_CONST && tok != K_VOLATILE && tok != K_LONG && tok != K_SIGNED && tok != K_UNSIGNED) two = 1;
        switch (tok) {
        case K_CONST: con = 1; next(); continue;
        case K_VOLATILE: next(); continue;
        case K_SIGNED: case K_UNSIGNED: if (sign) two = 1; sign = tok; next(); continue;
        case K_SHORT: if (sh) two = 1; sh = 1; next(); continue;
        case K_INT: if (any) two = 1; any = 1; next(); continue;
        case K_CHAR: t = &tchar; next(); continue;
        case K_VOID: t = &tvoid; next(); continue;
        case K_STRUCT: sto = storage; t = structure(0); storage = sto; continue;
        case K_UNION: sto = storage; t = structure(1); storage = sto; continue;
        case K_ENUM: sto = storage; t = enumeration(); storage = sto; continue;
        case K_LONG: if (l) two = 1; l = 1; next(); continue;
        case K_FLOAT: t = &tfloat; next(); continue;
        case K_DOUBLE: t = &tdouble; next(); continue;
        }
        if (tok == T_ID && !t && !sign && !any && !sh && !l && symof(id) && symof(id)->kind == TYPEDEF) {
            t = symof(id)->type;
            next();
            continue;
        }
        break;
    }
    if (two || (sh && l) || (t && (any || sh || (l && t != &tdouble) || (sign && t != &tchar)))) fail("these words cannot be together", 0);
    if (sign == K_UNSIGNED) t = t ? &tuchar : l ? &tulong : &tuint;
    else if (!t) t = l ? &tlong : &tint;        /* (none at all is int) */
    return con ? constof(t) : t;
}

/* the parameters of a function, after its ( */
static struct type *parameters(struct type *result)
{
    struct type *f = (struct type *)temp(sizeof(struct type)), *base;
    struct sym *p, *last = 0;
    int old = tok == T_ID && !istype(), keep = storage;

    f->kind = FUNC; f->to = result;
    stay = 1;
    if (tok == ')') { next(); params = 0; return f; }
    f->known = !old;
    do {
        if (tok == T_DOTS) { next(); f->dots = 1; break; }
        p = (struct sym *)temp(sizeof(struct sym));
        if (old) {                              /* names only: their types come later */
            if (tok != T_ID) fail("a parameter's name is missing", 0);
            p->name = id;
            p->type = &tint;
            next();
        } else {
            if (!istype() && !isstorage()) fail("a type is missing", 0);
            base = specifier();
            p->type = declarator(base);
            p->name = declname;
            if (p->type->kind == VOID && !p->name && !last) break;
            if (p->type->kind == ARRAY) p->type = ptrto(p->type->to);
            else if (p->type->kind == FUNC) p->type = ptrto(p->type);
        }
        if (last) last->next = p; else f->list = p;
        last = p;
    } while (have(','));
    want(')');
    storage = keep;
    params = f->list;
    if (old) f->list = 0;
    return f;
}

/* what comes after a name: [n] and (parameters) */
static struct type *suffix(struct type *t)
{
    long many = 0;

    if (have('(')) {
        struct type *f = parameters(t);
        struct sym *p = params;

        f->to = suffix(t);
        params = p;
        if (f->to->kind == ARRAY || f->to->kind == FUNC) fail("a function cannot have this as its result", 0);
        return shared(f);
    }
    if (!have('[')) return t;
    if (tok != ']') {
        many = constant4();
        if (!many) fail("an array of 0 elements", 0);
    }
    want(']');
    t = suffix(t);
    if (!t->size) fail("the size of an element is not known", 0);
    if (many < 0 || many > 65535 / t->size) fail("this array is too large", 0);
    return mktype(ARRAY, t, (unsigned)many * t->size);
}

/* a name with *, [] and () around it: its type, if it begins with t */
static struct type *declarator(struct type *t)
{
    declname = 0;
    while (have('*')) {
        t = ptrto(t);
        for (; tok == K_CONST || tok == K_VOLATILE; next()) if (tok == K_CONST) t = constof(t);
    }
    if (tok == '(') {
        next();
        if (istype() || tok == ')') {           /* no name: a function */
            struct type *f = parameters(t);

            declname = 0;
            f->to = suffix(t);
            return shared(f);
        } else {                                /* what is in the brackets is about what comes after them */
            struct type *hole, *inner, *ptr;
            struct name *n;
            struct sym *p;
            int direct;

            stay = 1;
            hole = mktype(VOID, 0, 0);
            inner = declarator(hole);
            n = declname;
            p = params;
            direct = inner == hole;

            want(')');
            t = suffix(t);
            declname = n;
            if (direct) return t;
            params = p;
            ptr = hole->ptr;
            *hole = *t;
            hole->ptr = ptr;
            if (t->kind == STRUCT) hole->to = bare(t);
            return inner;
        }
    }
    if (tok == T_ID) { declname = id; next(); }
    {
        struct name *n = declname;

        t = suffix(t);
        declname = n;
    }
    return t;
}

static struct type *typename(void)
{
    int old = stay;
    struct type *t = declarator(specifier());

    stay = old;
    if (declname) fail("a name is not wanted here:", declname->s);
    return t;
}

/* ---------------------------------------------------------------- statements */
static int breakl, contl;       /* where break and continue go */
static int inswitch;            /* the switch's number of cases, -1 outside */
#define CASES 257
static struct { int val, l; } cases[CASES];      /* of a long there are two: the high word, with l 0, then the low one */
static char longcases;          /* the switch has a long */
static int ncases, defl;
static int frame, framemax;     /* how much the variables take */
static struct type *result;     /* of the function */
static struct sym *gotos;       /* labels */

static void block(void);
static struct sym *globalvar(struct name *n, struct type *t);

/* room for a variable: where it begins */
static int room(unsigned size)
{
    if ((unsigned)frame + size > 32000) fail("the variables are too large", 0);
    frame += size;
    if (frame > framemax) framemax = frame;
    return -frame;
}

/* The values after =, as data. An array without a size gets it from them: the type that t is then */
static struct type *initial(struct type *t)
{
    int open, k, more;
    unsigned n = 0, limit;
    unsigned word = 0;
    struct sym *f;
    struct node *v;
    struct type *whole;

    switch (t->kind) {
    case ARRAY:
        open = have('{');
        limit = t->size / t->to->size;                  /* 0: as many as there are */
        if (narrow(t->to) && tok == T_STR) {
            if (limit && (unsigned)slen > limit) fail("this string is too long", 0);
            if (!limit) limit = slen + 1;
            for (n = 0; n < (unsigned)slen; n++) databyte(str[n]);
            next();
        } else {
            if (!open && !limit) fail("missing: '{'", 0);
            while (tok != '}') {
                if (open && limit && n == limit) fail("too many values", 0);
                initial(t->to);
                n++;
                if ((!open && n == limit) || !have(',')) break;
            }
            if (!limit) limit = n;
        }
        zeros((limit - n) * t->to->size);
        if (open) want('}');
        return t->size ? t : mktype(ARRAY, t->to, limit * t->to->size);
    case STRUCT:
        open = have('{');
        whole = t;
        t = bare(t);
        f = t->list;
        while (tok != '}') {
            if (!f) fail("too many values", 0);
            n = f->val + f->type->size;
            if (f->given) {                             /* those of one word together */
                k = have('{');
                word |= (constant() & ((1 << (f->given & 15)) - 1)) << (f->given >> 4);
                if (k) want('}');
                k = f->val;
                f = t->isunion ? 0 : f->next;
                more = (open || f) && have(',') && tok != '}';
                if (!more || !f || !f->given || f->val != k) { databyte(word >> 8 & 255); databyte(word & 255); word = 0; }
                if (!more) break;
                continue;
            }
            initial(f->type);
            f = f->next;
            if (t->isunion) f = 0;
            if ((!open && !f) || !have(',')) break;
        }
        zeros(t->size - n);
        if (open) want('}');
        return whole;
    }
    open = have('{');
    v = convert(assign(), t);
    while (v->op == N_CAST && v->l->op == N_ADR && t->size == 2) v = v->l;
    if (v->op == N_REAL) {
        uchar b[8];

        inmemory(b, (int)t->size, real(v));
        for (k = 0; k < (int)t->size; k++) databyte(b[k]);
    } else if (v->op == N_CON) {
        if (t->size == 4) { databyte((int)(v->val >> 24) & 255); databyte((int)(v->val >> 16) & 255); }
        if (t->size > 1) databyte((int)(v->val >> 8) & 255);
        databyte((int)(v->val & 255));
    } else if (v->op == N_ADR && v->s && t->size == 2) {
        dataline();
        if (v->s->kind == FUNCT) { opf(O_wordp, funcno(v->s), 0); v->s->given |= 2; }
        else opa(O_word, v->s, (int)v->val, 0);
    } else fail("a constant is needed", 0);
    if (open) { have(','); want('}'); }
    return t;
}

/* the same for variable g: the type may be known better now */
static struct type *values(int g, struct type *t)
{
    char *m = tempp;
    struct type *old = t, *to;
    unsigned size;

    indata = g;
    if (!level) strings = 0;
#ifndef OS9
    if (text) fprintf(out, " data G%d\n", g); else
#endif
    op1(O_data, g);
    t = initial(t);
    dataline();
    if (!text) op0(O_end);
    indata = 0;
    to = t->to; size = t->size;
    release(m);
    return t == old ? t : mktype(ARRAY, to, size);
}

static void localdecl(void)
{
    struct type *base, *t;
    struct name *n;
    struct sym *s, *u;
    int sto;

    stay = 0;
    base = specifier();
    sto = storage;

    if (tok != ';') do {
        t = declarator(base);
        n = declname;
        if (!n) fail("a name is missing", 0);
        if (inblock(n, 0)) fail("declared twice:", n->s);
        if (sto == K_TYPEDEF) { declare(n, TYPEDEF, t); continue; }
        if (t->kind == FUNC || sto == K_EXTERN) {
            storage = K_EXTERN;
            s = globalvar(n, t);
            u = declare(n, s->kind, t);
            u->real = s;
            u->given = 16;
            continue;
        }
        if (!t->size && tok != '=') fail("the size is not known:", n->s);
        if (sto == K_STATIC) {
            s = declare(n, GLOBAL, t);
            s->val = newthing();
            if (have('=')) s->type = values(s->val, t);
            else opn(O_bss, 'G', s->val, 0, t->size);
            continue;
        }
        s = declare(n, LOCAL, t);
        if (sto == K_REGISTER) s->given = 32;
        if (t->size) s->val = room(t->size);
        if (have('=')) {
            struct node *l;

            codeline();
            if (t->kind == ARRAY || (t->kind == STRUCT && tok == '{')) {        /* copied from data */
                struct sym *g = (struct sym *)perm(SMALL);

                g->val = newthing();
                s->type = t = values(g->val, t);
                if (!s->val) s->val = room(t->size);
                op1(O_lal, s->val);
                opa(O_lag, g, 0, 0);
                op1(O_mov, (int)t->size);
                continue;
            }
            l = ind(adr(ptrto(t), 0, s->val));
            gen(node(N_ASG, l->t, l, convert(assign(), t)), 0);
        }
    } while (have(','));
    want(';');
}

static struct sym *gotolabel(struct name *n)
{
    struct sym *s;

    for (s = gotos; s; s = s->next) if (s->name == n) return s;
    s = (struct sym *)perm(SMALL);
    s->name = n; s->val = ++labels; s->next = gotos;
    return gotos = s;
}

static struct node *condition(void)
{
    struct node *n;

    want('(');
    n = operand(expr());
    want(')');
    return n;
}

/* is c a cheap test, that can be there twice: before a loop and at its end? */
static int cheap(struct node *c)
{
    if (c->op == N_CON || c->op == N_REAL || c->op == N_ADR) return 1;
    if (c->op == N_IND || c->op == N_CAST) return cheap(c->l);
    return c->op >= N_EQ && c->op <= N_GEU && cheap(c->l) && cheap(c->r);
}

static void statement(void);

static void loopbody(int b, int c)
{
    int oldb = breakl, oldc = contl;

    breakl = b; contl = c;
    statement();
    breakl = oldb; contl = oldc;
}

static void caseq(int k, int l)
{
#ifndef OS9
    if (text) { fprintf(out, " caseq %d,L%d\n", cases[k].val, l); return; }
#endif
    op1(O_caseq, cases[k].val);
    out2(l);
}

static void switches(void)
{
    char *t = tempp, oldw = longcases;
    int first = ncases, oldd = defl, olds = inswitch, oldb = breakl, l = ++labels, k, j;
    struct node *n = condition();

    integer(n);
    k = wide(n->t);
    gen(n, 1);
    release(t);
    jump(O_jmp, l);
    inswitch = first; defl = 0; longcases = k;
    breakl = ++labels;
    statement();
    jump(O_jmp, breakl);
    label(l);
    if (!defl) defl = breakl;
    if (longcases) {            /* its high word is on top: one label for each that there is, and there the low words. (l: 0, or that) */
        for (k = first; k < ncases; k += 2) {
            for (j = first; cases[j].val != cases[k].val; j += 2) ;
            if (j == k) caseq(k, cases[k].l = ++labels);
        }
        op0(O_drop); op0(O_drop);
        jump(O_jmp, defl);
        for (k = first; k < ncases; k += 2) {
            if (!cases[k].l) continue;
            label(cases[k].l);
            for (j = k; j < ncases; j += 2) if (cases[j].val == cases[k].val) caseq(j + 1, cases[j + 1].l);
            op0(O_drop);
            jump(O_jmp, defl);
        }
    } else {
        for (k = first; k < ncases; k++) caseq(k, cases[k].l);
        op0(O_drop);
        jump(O_jmp, defl);
    }
    label(breakl);
    ncases = first; defl = oldd; inswitch = olds; breakl = oldb; longcases = oldw;
}

/* the end of a function, or return alone */
static void noresult(void)
{
    if (result->kind == VOID || result->kind == DOUBLE) { op0(O_ret); return; }
    if (words(result) == 2) op1(O_con, 0);
    op1(O_con, 0);
    op0(words(result) == 2 ? O_retl : O_retf);
}

static void simple(void)
{
    struct node *n, *c = 0, *i = 0;
    struct sym *s;
    int l, m, k, at;
    long v;
    char *t = tempp;

    stay = 0;
    codeline();
    switch (tok) {
    case ';': next(); return;
    case '{': block(); return;
    case K_IF:
        next();
        n = condition();
        l = ++labels;
        cond(n, l, 0);
        release(t);                              /* (there may be a long chain of these) */
        statement();
        if (have(K_ELSE)) {
            m = ++labels;
            jump(O_jmp, m);
            label(l);
            statement();
            l = m;
        }
        label(l);
        return;
    case K_WHILE:
        next();
        c = condition();
        l = ++labels; m = ++labels; k = ++labels;
        if (cheap(c)) cond(c, k, 0);
        else jump(O_jmp, m);
        label(l);
        loopbody(k, m);
        label(m);
        cond(c, l, 1);
        label(k);
        return;
    case K_DO:
        next();
        l = ++labels; m = ++labels; k = ++labels;
        label(l);
        loopbody(k, m);
        if (!have(K_WHILE)) fail("while is missing", 0);
        label(m);
        codeline();
        cond(condition(), l, 1);
        want(';');
        label(k);
        return;
    case K_FOR:
        next();
        want('(');
        if (tok != ';') gen(expr(), 0);
        want(';');
        if (tok != ';') c = operand(expr());
        want(';');
        if (tok != ')') i = expr();
        want(')');
        l = ++labels; m = ++labels; k = ++labels; at = ++labels;
        if (c && cheap(c)) { cond(c, k, 0); at = 0; }
        else if (c) jump(O_jmp, at);
        label(l);
        loopbody(k, m);
        label(m);
        if (i) gen(i, 0);
        if (at) label(at);
        if (c) cond(c, l, 1);
        else jump(O_jmp, l);
        label(k);
        return;
    case K_SWITCH: next(); switches(); return;
    case K_CASE:
        next();
        if (inswitch < 0) fail("case without switch", 0);
        v = constant4();
        k = (int)fit(&tint, v); m = longcases ? (int)fit(&tint, v >> 16) : 0;
        want(':');
        for (l = inswitch + longcases; l < ncases; l += 1 + longcases)
            if (cases[l].val == k && (!longcases || cases[l - 1].val == m)) fail("this case is there twice", 0);
        if (ncases >= CASES - longcases) fail("too many cases", 0);
        if (longcases) { cases[ncases].val = m; cases[ncases++].l = 0; }
        cases[ncases].val = k;
        cases[ncases++].l = ++labels;
        label(labels);
        statement();
        return;
    case K_DEFAULT:
        next();
        if (inswitch < 0 || defl) fail("default is not wanted here", 0);
        want(':');
        label(defl = ++labels);
        statement();
        return;
    case K_BREAK:
        next();
        if (!breakl) fail("break without a loop", 0);
        jump(O_jmp, breakl);
        want(';');
        return;
    case K_CONTINUE:
        next();
        if (!contl) fail("continue without a loop", 0);
        jump(O_jmp, contl);
        want(';');
        return;
    case K_GOTO:
        next();
        if (tok != T_ID) fail("a label is missing", 0);
        jump(O_jmp, gotolabel(id)->val);
        next();
        want(';');
        return;
    case K_RETURN:
        next();
        if (tok != ';') {
            if (result->kind == VOID) fail("this function has no result", 0);
            n = convert(expr(), result);
            if (result->kind == STRUCT) {       /* to the place that the caller gave, and that is the result */
                op1(O_ldl, 6);
                gen(n->l, 1);
                op1(O_mov, (int)result->size);
                op1(O_ldl, 6);
            } else gen(n, 1);
            if (result->kind == DOUBLE) { op0(O_dst); op0(O_ret); }
            else op0(words(result) == 2 ? O_retl : O_retf);
        } else noresult();
        want(';');
        return;
    case T_ID:
        /* a label? only the scanner's next character can tell */
        while (ch == ' ' || ch == '\t' || ch == SEP) get();
        if (ch == ':') {
            s = gotolabel(id);
            if (s->given) fail("this label is there twice:", id->s);
            s->given = 1;
            next(); next();
            label(s->val);
            statement();
            return;
        }
    }
    gen(expr(), 0);
    want(';');
}

/* what a statement needs for its nodes is free again after it */
static void statement(void)
{
    char *t = tempp;

    simple();
    release(t);
}

static int inbody;

static void block(void)
{
    struct sym *old = scope, *before = outside;
    int f = frame;
    char *t = tempp;

    if (inbody) outside = old;                  /* (the function's own has the parameters, too) */
    inbody = 1;
    next();
    while (tok != '}') {
        if (tok == T_END) fail("the end of the file in a function", 0);
        if (istype() || isstorage()) localdecl();
        else statement();
    }
    next();
    undeclare(old);
    outside = before;
    frame = f;
    release(t);
}

/* ---------------------------------------------------------------- outside of functions */
static void function(struct sym *f, struct type *t)
{
    struct sym *p, *q, *old, *list = params;
    struct type *base;
    int at = 6;

    if (f->given & 1) fail("defined twice:", f->name->s);
    f->given |= 1;
    /* the old style: the parameters' types come now */
    while (tok != '{') {
        if (!istype() && !isstorage()) fail("{ is missing", 0);
        base = specifier();
        do {
            t = declarator(base);
            for (q = list; q && q->name != declname; q = q->next) ;
            if (!q) fail("this is not a parameter:", declname ? declname->s : 0);
            q->type = t->kind == ARRAY ? ptrto(t->to) : t->kind == FUNC ? ptrto(t) : t->kind == FLOAT ? &tdouble : t;    /* (that is how it comes) */
        } while (have(','));
        want(';');
    }
    level = 1;
    outside = old = scope;
    inbody = 0;
    frame = framemax = 0;
    breakl = contl = 0; inswitch = -1; ncases = 0; gotos = 0;
    result = bare(f->type->to);
    reals = 0;
    if (result->kind == STRUCT) at = 8;
    strings = 0;
    if (fname != procfile) outfile(procfile = fname);
    opn(O_proc, 'P', funcno(f), f->name->s, 0);
    codeline();
    for (q = list; q; q = q->next) {
        if (!q->name) fail("a parameter's name is missing", 0);
        if (inblock(q->name, 0)) fail("declared twice:", q->name->s);
        p = declare(q->name, LOCAL, q->type);
        p->val = narrow(q->type) ? at + 1 : at;
        at += argsize(q->type);
    }
    block();
    undeclare(old);
    outside = 0;
    noresult();
    if (reals) op0(O_flt);
    op1(O_endp, framemax);
    strings = 0;
    for (p = gotos; p; p = p->next) if (!p->given) fail("this label is not there:", p->name->s);
    level = 0;
}

/* a variable or a function that all may know: n, of type t */
static struct sym *globalvar(struct name *n, struct type *t)
{
    struct sym *s, *g = symof(n);

    for (s = funcs; s && s->name != n; s = s->next) ;
    if (!s) for (s = globals; s && s->name != n; s = s->next) ;
    if (s && (s->kind == FUNCT) != (t->kind == FUNC)) fail("this is something else already:", n->s);
    if (s) {
        if (!same(s->type, t)) fail("declared before with another type:", n->s);
        if (t->kind == FUNC ? t->known || !s->type->known : t->size != 0) s->type = t;
    } else if (t->kind == FUNC) s = newfunc(n, t);
    else {
        s = (struct sym *)perm(SMALL);
        s->name = n; s->kind = GLOBAL; s->type = t; s->val = newthing();
        s->next = globals; globals = s;
    }
    if (level) keep(n);
    else {
        if (g && g != s) fail("declared twice:", n->s);
        setsym(n, s);
    }
    if (storage != K_EXTERN && t->kind != FUNC) s->given |= 1;
    if (storage == K_STATIC) s->given |= 8;
    return s;
}

static void external(void)
{
    struct type *base, *t;
    struct name *n;
    int sto;

    if (have(';')) return;
    if (tok != T_ID && !istype() && !isstorage()) fail("a declaration is missing", 0);
    plain = 1;
    base = specifier();
    plain = 0;
    sto = storage;
    if (have(';')) return;
    do {
        t = declarator(base);
        n = declname;
        storage = sto;
        if (!n) fail("a name is missing", 0);
        if (symof(n) && (sto == K_TYPEDEF || symof(n)->kind == TYPEDEF || symof(n)->kind == ENUMC)) fail("declared twice:", n->s);
        if (sto == K_TYPEDEF) { declare(n, TYPEDEF, t); continue; }
        if (t->kind == FUNC) {
            struct sym *p = params;

            globalvar(n, t);
            params = p;
            if (tok != ',' && tok != ';') { function(symof(n), t); return; }
            continue;
        }
        if (t->kind == VOID) fail("a variable cannot be void:", n->s);
        globalvar(n, t);
        if (have('=')) {
            if (symof(n)->given & 4) fail("defined twice:", n->s);
            symof(n)->given |= 5;
            symof(n)->type = values(symof(n)->val, t);
        }
    } while (have(','));
    want(';');
}

static void base(struct type *t, int kind, unsigned size)
{
    t->kind = kind; t->size = size;
}

/* all tokens, one in a line: to compare the preprocessor with another one */
static void tokens(void)
{
    int k;

    for (next(); tok != T_END; next()) {
        fprintf(out, "%d", tok);
        if (tok == T_NUM && isreal(numtype)) fprintf(out, " %.17g %d", numreal, numtype->kind);
        else if (tok == T_NUM) fprintf(out, " %lu %d", numval, numtype->kind);
        else if (tok == T_ID || tok >= K_AUTO) fprintf(out, " %s", id->s);
        else if (tok == T_STR) for (k = 0; k < slen; k++) fprintf(out, " %d", str[k] & 255);
        fprintf(out, "\n");
    }
}

/* the name with which another file can use s; or that this one needs */
static void linkname(struct sym *s, int kind)
{
    if (s->given & 1) {
        if (!(s->given & 8)) opn(O_pub, kind, s->val, s->name->s, 0);
    } else if (s->given & 8) { line = 0; fail("not defined:", s->name->s); }
    else if (kind == 'G' || s->given & 2) opn(O_ext, kind, s->val, s->name->s, 0);
}

int main(int argc, char *argv[])
{
    struct sym *s;
    char *p, *q;
    int k, e = 0;
    long at;

    getpool();
    chars();
    base(&tvoid, VOID, 0); base(&tchar, CHAR, 1); base(&tuchar, UCHAR, 1);
    base(&tint, INT, 2); base(&tuint, UINT, 2);
    base(&tlong, LONG, 4); base(&tulong, ULONG, 4);
    base(&tfloat, FLOAT, 4); base(&tdouble, DOUBLE, 8);
    for (k = 0; keywords[k]; k++) word(keywords[k])->key = K_AUTO + k;
    fname = mainname = "c1"; line = 0;
    setmacro(word("__LINE__"), -2, "");
    setmacro(word("__FILE__"), -3, "");
    setmacro(word("__STDC__"), -1, "1");
    setmacro(word("__DATE__"), -4, "");
    setmacro(word("__TIME__"), -5, "");
    clocktime(when);
    setmacro(word("OS9"), -1, "1");
    for (k = 1; k < argc && argv[k][0] == '-'; k++) {
        p = argv[k] + 2;
        if (argv[k][1] == 'I' && ndirs < DIRS) dirs[ndirs++] = p;
        else if (argv[k][1] == 'D') {
            q = strchr(p, '=');
            if (q) *q++ = 0;
            setmacro(word(p), -1, q ? q : "1");
        } else if (argv[k][1] == 'E') e = 1;
        else if (argv[k][1] == 'g') checks = 1;
#ifndef OS9
        else if (argv[k][1] == 'S') text = 1;
#endif
        else break;
    }
    if (argc - k != 2) { fprintf(stderr, "Usage: c1 [-g] [-Ifolder] [-Dname=text] prog.c prog.p\n"); return 1; }
    src->f = fopen(argv[k], "r");
    if (!src->f) { fprintf(stderr, "c1: cannot open %s\n", argv[k]); return 1; }
    out = fopen(argv[k + 1], "wb");
    if (!out) { fprintf(stderr, "c1: cannot write %s\n", argv[k + 1]); return 1; }
    procfile = fname = mainname = argv[k];
    ch = '\n';                                  /* (as a # can be in the first line) */
    if (e) { tokens(); return 0; }
#ifndef OS9
    if (text) fprintf(out, "* file %s\n", fname); else
#endif
    fwrite("ccP1\0\0\0", 1, 8, out);           /* where the names begin, later */
    next();
    p = tempp;
    while (tok != T_END) { external(); release(p); bury(); }
    if (!text) op0(O_end);
    at = ftell(out);
    if (!text) { out2(things); outs(mainname); }
    for (s = funcs; s; s = s->next) linkname(s, 'P');
    for (s = globals; s; s = s->next) {
        linkname(s, 'G');
        if (!(s->given & 1)) continue;
        if (!s->type->size) { line = 0; fail("the size is not known:", s->name->s); }
        if (!(s->given & 4)) opn(O_bss, 'G', s->val, 0, s->type->size);
    }
#ifndef OS9
    if (text) fprintf(out, "* cc: 0 errors\n"); else
#endif
    {
        op0(O_end);
        fseek(out, 4L, SEEK_SET);
        out2((int)(at >> 16));
        out2((int)at);
    }
    if (fclose(out)) { fprintf(stderr, "c1: cannot write %s\n", argv[k + 1]); return 1; }
    return 0;
}
