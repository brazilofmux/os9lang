/* c1: compiles C to P-code for crun.   c1 prog.c prog.p
 *
 * It reads the source once. An expression becomes a tree of nodes, then code. All of it is
 * written so that c1 can compile itself: an int has 16 bits there, so what may need more is a
 * long. ../docs/design.md says more, ../engine/pcode.txt has the instructions.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef unsigned char uchar;

/* ---------------------------------------------------------------- types */
enum { VOID, CHAR, UCHAR, INT, UINT, PTR, ARRAY, FUNC, STRUCT };        /* in this order */

struct type {
    uchar kind;
    uchar known;                /* a struct whose fields were given; a function with parameters given */
    uchar dots;                 /* a function with ... */
    unsigned size;              /* 0: not known */
    struct type *to;            /* what a pointer points to, elements, a function's result */
    struct type *ptr;           /* the pointer to this type, once there is one */
    struct sym *list;           /* fields, or parameters */
};

/* --------------------------------------------------------------- names */
enum { GLOBAL, LOCAL, FUNCT, ENUMC, TYPEDEF, FIELD, TAG };

struct sym {
    struct name *name;
    struct sym *outer;          /* what the name was outside */
    struct sym *next;           /* the one declared before; a list's next */
    struct type *type;
    uchar kind;
    uchar given;                /* defined; a parameter's or a goto label's: used */
    uchar isextern;
    int val;                    /* a place in the frame or struct, a number, a constant */
};

struct name {                   /* every word in the source, once */
    struct name *next;
    struct sym *sym, *tag;
    uchar key;                  /* a keyword's token */
    char s[1];
};

/* ------------------------------------------------------------ expressions */
enum { N_CON, N_ADR, N_IND, N_HOLE,
    N_ADD, N_SUB, N_MUL, N_DIV, N_DIVU, N_MOD, N_MODU, N_AND, N_OR, N_XOR, N_SHL, N_SHR, N_SHRU,
    N_EQ, N_NE, N_LT, N_LE, N_GT, N_GE, N_LTU, N_LEU, N_GTU, N_GEU,
    N_NEG, N_COM, N_NOT, N_CAST,
    N_ANDAND, N_OROR, N_COND, N_COMMA, N_ASG, N_OPASG, N_PRE, N_POST, N_CALL, N_ARG };

struct node {
    uchar op;
    struct type *t;
    struct node *l, *r;
    struct sym *s;              /* an address: the variable's, 0 for one on the frame */
    int val;
};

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
#define POOL 1000000
#endif

static FILE *in, *out;
static int ch;                  /* the next character */
static int line = 1;
static int tok;
static unsigned long numval;
static int numuns;              /* the number is unsigned */
static struct name *id;
static char str[STRMAX + 1];    /* a string or a word */
static int slen;

static void fail(char *msg, char *what)
{
    fprintf(stderr, "c1: line %d: %s", line, msg);
    if (what) fprintf(stderr, " %s", what);
    fprintf(stderr, "\n");
    exit(1);
}

/* Memory: what stays grows up, what goes when a statement or a block ends grows down */
#define ALIGN (sizeof(char *))
static char pool[POOL];
static char *permp = pool, *tempp = pool + POOL;

static char *clear(char *p, unsigned n)
{
    char *q = p;

    while (n) { *q++ = 0; n--; }
    return p;
}

static char *perm(unsigned n)
{
    char *p = permp;

    n = (n + ALIGN - 1) / ALIGN * ALIGN;
    if ((unsigned long)(tempp - permp) < n) fail("the program is too large", 0);
    permp += n;
    return clear(p, n);
}

static char *temp(unsigned n)
{
    n = (n + ALIGN - 1) / ALIGN * ALIGN;
    if ((unsigned long)(tempp - permp) < n) fail("the program is too large", 0);
    tempp -= n;
    return clear(tempp, n);
}

/* ---------------------------------------------------------------- the scanner */
static struct name *names[HASH];

static struct name *word(char *s)
{
    unsigned h = 0;
    char *p;
    struct name *n;

    for (p = s; *p; p++) h = h * 5 + *p;
    h &= HASH - 1;
    for (n = names[h]; n; n = n->next)
        if (strcmp(n->s, s) == 0) return n;
    n = (struct name *)perm(sizeof(struct name) + (unsigned)strlen(s));
    strcpy(n->s, s);
    n->next = names[h];
    names[h] = n;
    return n;
}

static void get(void)
{
    ch = getc(in);
}

static int letter(int c)
{
    return (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || c == '_';
}

static int digit(int c)
{
    return c >= '0' && c <= '9';
}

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

static void number(void)
{
    int base = 10, d;

    numval = 0; numuns = 0;
    if (ch == '0') {
        base = 8;
        get();
        if (ch == 'x' || ch == 'X') { base = 16; get(); }
    }
    for (;;) {
        if (digit(ch)) d = ch - '0';
        else if (base == 16 && ch >= 'a' && ch <= 'f') d = ch - 'a' + 10;
        else if (base == 16 && ch >= 'A' && ch <= 'F') d = ch - 'A' + 10;
        else break;
        if (d >= base) fail("a bad digit in a number", 0);
        numval = numval * base + d;
        if (numval > 65535) fail("long numbers are not supported yet", 0);
        get();
    }
    if (ch == 'u' || ch == 'U') { numuns = 1; get(); }
    if (ch == 'l' || ch == 'L' || ch == '.' || letter(ch)) fail("this number is not supported yet", 0);
    if (numval > 32767) {
        if (base == 10 && !numuns) fail("long numbers are not supported yet", 0);
        numuns = 1;
    }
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
    int c;

again:
    while (ch == ' ' || ch == '\t' || ch == '\n' || ch == '\r' || ch == '\f') {
        if (ch == '\n') {
            line++;
            get();
            while (ch == ' ' || ch == '\t') get();
            if (ch == '#') while (ch != '\n' && ch != EOF) get();     /* no preprocessor yet */
        } else get();
    }
    if (ch == EOF) return T_END;
    if (letter(ch)) {
        slen = 0;
        while (letter(ch) || digit(ch)) {
            if (slen < STRMAX) str[slen++] = ch;
            get();
        }
        str[slen] = 0;
        id = word(str);
        return id->key ? id->key : T_ID;
    }
    if (digit(ch)) { number(); return T_NUM; }
    c = ch;
    get();
    switch (c) {
    case '"':
        slen = 0;
        for (;;) {
            while (ch != '"') {
                if (slen == STRMAX) fail("a string is too long", 0);
                c = charc();
                str[slen++] = c;
            }
            get();
            while (ch == ' ' || ch == '\t' || ch == '\n' || ch == '\r') { if (ch == '\n') line++; get(); }
            if (ch != '"') break;
            get();
        }
        str[slen] = 0;
        return T_STR;
    case '\'':
        c = charc();
        numval = c > 127 ? c + 65280 : c;               /* a char has a sign */
        numuns = 0;
        if (ch != '\'') fail("a quote is missing", 0);
        get();
        return T_NUM;
    case '/':
        if (ch == '/') { while (ch != '\n' && ch != EOF) get(); goto again; }
        if (ch != '*') return two(c, '=', T_DIVA);
        get();
        for (;;) {
            if (ch == EOF) fail("a comment does not end", 0);
            if (ch == '\n') line++;
            c = ch;
            get();
            if (c == '*' && ch == '/') break;
        }
        get();
        goto again;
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
        if (ch != '.') return c;
        get();
        if (ch != '.') fail("this cannot be:", "..");
        get();
        return T_DOTS;
    case '(': case ')': case '[': case ']': case '{': case '}':
    case ';': case ',': case ':': case '?': case '~':
        return c;
    }
    str[0] = c; str[1] = 0;
    fail("this cannot be:", str);
    return 0;
}

static void next(void)
{
    tok = scan();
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

static void op0(char *op)
{
    fprintf(out, " %s\n", op);
}

static void op1(char *op, int v)
{
    fprintf(out, " %s %d\n", op, v);
}

/* with an address of variable s, or without one on the frame; then a number if k is not 0 */
static void opa(char *op, struct sym *s, int off, int k)
{
    fprintf(out, " %s ", op);
    if (!s) fprintf(out, "%d", off);
    else if (off) fprintf(out, "G%d+%d", s->val, off);
    else fprintf(out, "G%d", s->val);
    if (k) fprintf(out, ",%d", k);
    fprintf(out, "\n");
}

static void jump(char *op, int l)
{
    fprintf(out, " %s L%d\n", op, l);
}

static void label(int l)
{
    fprintf(out, "L%d:\n", l);
}

static void codeline(void)
{
    if (line != outline) op1("line", outline = line);
}

/* ------------------------------------------------------------------- types */
static struct type tvoid, tchar, tuchar, tint, tuint;

static struct type *mktype(int kind, struct type *to, unsigned size)
{
    struct type *t = (struct type *)perm(sizeof(struct type));

    t->kind = kind; t->to = to; t->size = size;
    return t;
}

static struct type *ptrto(struct type *t)
{
    if (!t->ptr) t->ptr = mktype(PTR, t, 2);
    return t->ptr;
}

static int isint(struct type *t) { return t->kind >= CHAR && t->kind <= UINT; }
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
    case STRUCT: return 0;
    }
    return 1;
}

/* v as a value of type t has it */
static int fit(struct type *t, long v)
{
    v &= 65535;
    if (t->kind == CHAR) { v &= 255; if (v > 127) v -= 256; }
    else if (t->kind == UCHAR) v &= 255;
    else if (v > 32767) v -= 65536;
    return (int)v;
}

/* --------------------------------------------------------------- symbols */
static struct sym *scope;       /* the last one declared */
static struct sym *globals;
static int level;               /* 0: outside of functions */
static struct sym *funcs;       /* functions, by next */

static struct sym *declare(struct name *n, int kind, struct type *t)
{
    struct sym *s = (struct sym *)(level ? temp(sizeof(struct sym)) : perm(sizeof(struct sym)));

    s->name = n; s->kind = kind; s->type = t;
    s->next = scope; scope = s;
    if (kind == TAG) { s->outer = n->tag; n->tag = s; }
    else { s->outer = n->sym; n->sym = s; }
    return s;
}

/* the end of a block: what was declared after "old" goes */
static void undeclare(struct sym *old)
{
    while (scope != old) {
        if (scope->kind == TAG) scope->name->tag = scope->outer;
        else scope->name->sym = scope->outer;
        scope = scope->next;
    }
}

/* is n declared in this block already? */
static struct sym *inblock(struct name *n, struct sym *start)
{
    struct sym *s;

    for (s = scope; s != start; s = s->next)
        if (s->name == n && s->kind != TAG) return s;
    return 0;
}

/* ------------------------------------------------------------- expressions: nodes */
static struct node *expr(void);
static struct node *assign(void);
static struct node *unary(void);
static struct type *typename(void);
static int istype(void);

static struct node *node(int op, struct type *t, struct node *l, struct node *r)
{
    struct node *n = (struct node *)temp(sizeof(struct node));

    n->op = op; n->t = t; n->l = l; n->r = r;
    return n;
}

static struct node *con(struct type *t, long v)
{
    struct node *n = node(N_CON, t, 0, 0);

    n->val = fit(t, v);
    return n;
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
    return node(N_IND, a->t->to, a, 0);
}

/* as a value: an array is its first element's address, a function its own */
static struct node *value(struct node *n)
{
    if (n->t->kind == ARRAY) { n = n->l; n->t = ptrto(n->t->to->to); }
    else if (n->t->kind == FUNC) n = n->l;
    return n;
}

static struct node *cast(struct node *n, struct type *t)
{
    if (n->op == N_CON) return con(t, n->val);
    if (n->t == t) return n;
    if ((t->kind == CHAR || t->kind == UCHAR) && n->t->kind != t->kind) {
        if (n->op == N_CAST) n = n->l;
        return node(N_CAST, t, n, 0);
    }
    if (n->op == N_ADR) return adr(t, n->s, n->val);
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
    } else if (isint(t) && isptr(n->t)) fail("a number is needed, not a pointer", 0);
    return cast(n, t);
}

/* an operand: a char becomes an int */
static struct node *operand(struct node *n)
{
    n = value(n);
    if (n->t->kind == CHAR || n->t->kind == UCHAR) return cast(n, &tint);
    if (!isint(n->t) && !isptr(n->t)) fail("a number or a pointer is needed", 0);
    return n;
}

static void numeric(struct node *n)
{
    if (!isint(n->t)) fail("a number is needed", 0);
}

static int constop(int op, int x, int y)
{
    unsigned a = x & 65535, b = y & 65535;
    long r = 0;

    switch (op) {
    case N_ADD: r = (long)x + y; break;
    case N_SUB: r = (long)x - y; break;
    case N_MUL: r = (long)a * b; break;
    case N_DIV: case N_MOD: case N_DIVU: case N_MODU:
        if (op == N_DIV) r = (long)x / y;
        else if (op == N_MOD) r = (long)x % y;
        else if (op == N_DIVU) r = a / b;
        else r = a % b;
        break;
    case N_AND: r = a & b; break;
    case N_OR: r = a | b; break;
    case N_XOR: r = a ^ b; break;
    case N_SHL: r = b < 16 ? (long)((unsigned long)a << b) : 0; break;
    case N_SHRU: r = b < 16 ? a >> b : 0; break;
    case N_SHR: r = b < 16 ? (long)x >> b : x < 0 ? -1 : 0; break;
    case N_EQ: r = a == b; break;
    case N_NE: r = a != b; break;
    case N_LT: r = x < y; break;
    case N_LE: r = x <= y; break;
    case N_GT: r = x > y; break;
    case N_GE: r = x >= y; break;
    case N_LTU: r = a < b; break;
    case N_LEU: r = a <= b; break;
    case N_GTU: r = a > b; break;
    case N_GEU: r = a >= b; break;
    }
    return fit(&tint, r);
}

/* v is 2 to the power that is returned, or -1 */
static int power(int v)
{
    int k;

    for (k = 1; k < 15; k++) if (v == 1 << k) return k;
    return -1;
}

/* l op r, of type t: constants are worked out, and go to the right */
static struct node *make(int op, struct type *t, struct node *l, struct node *r)
{
    struct node *n;
    int k;

    if (l->op == N_CON && r->op == N_CON && (r->val != 0 || op < N_DIV || op > N_MODU)) return con(t, constop(op, l->val, r->val));
    if (l->op == N_CON && op >= N_LT && op <= N_GEU) {
        n = l; l = r; r = n;
        if (op == N_LT || op == N_LE || op == N_LTU || op == N_LEU) op += 2; else op -= 2;
    }
    if (op == N_ADD || op == N_MUL || op == N_AND || op == N_OR || op == N_XOR || op == N_EQ || op == N_NE)
        if (l->op == N_CON || (l->op == N_ADR && r->op != N_CON)) { n = l; l = r; r = n; }
    if (r->op == N_CON) {
        if (op == N_SUB) { op = N_ADD; r = con(&tint, -(long)r->val); }
        if (op == N_ADD) {
            if (r->val == 0) return cast(l, t);
            if (l->op == N_ADR) return adr(t, l->s, constop(N_ADD, l->val, r->val));
            if (l->op == N_ADD && l->r->op == N_CON)
                return node(N_ADD, t, l->l, con(&tint, (long)l->r->val + r->val));
            if (l->op == N_ADD && l->r->op == N_ADR)
                return node(N_ADD, t, l->l, adr(l->r->t, l->r->s, constop(N_ADD, l->r->val, r->val)));
        }
        if (op == N_MUL || op == N_DIVU || op == N_MODU) {
            if (r->val == 1) return op == N_MODU ? make(N_MUL, t, l, con(&tint, 0)) : cast(l, t);
            k = power(r->val);
            if (k > 0) {
                if (op == N_MODU) { op = N_AND; r = con(&tint, r->val - 1L); }
                else { op = op == N_MUL ? N_SHL : N_SHRU; r = con(&tint, k); }
            }
        }
    }
    return node(op, t, l, r);
}

/* p + n * the size of what p points to */
static struct node *element(int op, struct node *p, struct node *n)
{
    if (!p->t->to->size) fail("the size of what this points to is not known", 0);
    return make(op, p->t, p, make(N_MUL, &tint, n, con(&tint, (long)p->t->to->size)));
}

/* the operator with the numbers l and r, or pointers */
static struct node *binary(int op, struct node *l, struct node *r)
{
    struct type *t;
    int uns;

    l = operand(l); r = operand(r);
    if (op == N_ADD && isptr(r->t)) { struct node *n = l; l = r; r = n; }
    if (isptr(l->t) && op == N_ADD) { numeric(r); return element(op, l, r); }
    if (isptr(l->t) && op == N_SUB) {
        if (!isptr(r->t)) return element(op, l, r);
        if (!same(l->t->to, r->t->to)) fail("pointers to different types", 0);
        if (!l->t->to->size) fail("the size of what this points to is not known", 0);
        t = l->t->to;
        l = make(N_SUB, &tint, cast(l, &tint), cast(r, &tint));
        if (t->size == 1) return l;
        uns = power((int)t->size);
        return uns > 0 ? make(N_SHR, &tint, l, con(&tint, uns)) : make(N_DIV, &tint, l, con(&tint, (long)t->size));
    }
    if (op >= N_EQ && op <= N_GEU && (isptr(l->t) || isptr(r->t))) {
        if (!isptr(l->t) && !isnull(l)) fail("a pointer and a number", 0);
        if (!isptr(r->t) && !isnull(r)) fail("a pointer and a number", 0);
        if (isptr(l->t) && isptr(r->t) && l->t->to->kind != VOID && r->t->to->kind != VOID
            && !same(l->t->to, r->t->to)) fail("pointers to different types", 0);
        uns = 1;
    } else {
        numeric(l); numeric(r);
        uns = l->t->kind == UINT || (r->t->kind == UINT && op != N_SHL && op != N_SHR);
    }
    t = uns ? &tuint : &tint;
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
    return make(op, t, l, r);
}

/* ---------------------------------------------------------- expressions: reading */
static struct node *place(struct node *n)
{
    if (n->op != N_IND || n->t->kind == ARRAY || n->t->kind == FUNC) fail("this cannot be changed", 0);
    return n;
}

static struct node *change(int op, struct node *n, int down)
{
    int k = 1;

    place(n);
    if (isptr(n->t)) {
        k = n->t->to->size;
        if (!k) fail("the size of what this points to is not known", 0);
    } else numeric(n);
    n = node(op, n->t, n, 0);
    n->val = down ? -k : k;
    return n;
}

static int newthing(void)
{
    return ++things;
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

    next();
    if (!isptr(a->t) || a->t->to->kind != STRUCT) fail("this is not a struct", 0);
    if (tok != T_ID) fail("a field's name is missing", 0);
    f = findfield(a->t->to, id);
    next();
    return ind(make(N_ADD, ptrto(f->type), a, con(&tint, f->val)));
}

static struct sym *newfunc(struct name *n, struct type *t)
{
    struct sym *s = (struct sym *)perm(sizeof(struct sym));

    s->name = n; s->kind = FUNCT; s->type = t; s->val = newthing();
    s->next = funcs; funcs = s;
    return s;
}

static struct node *call(struct node *f)
{
    struct type *t;
    struct sym *p;
    struct node *n, *a, *list = 0;
    int size = 0;

    f = value(f);
    if (!isptr(f->t) || f->t->to->kind != FUNC) fail("this is not a function", 0);
    t = f->t->to;
    p = t->list;
    next();
    if (tok != ')') do {
        a = assign();
        if (p) { a = convert(a, p->type); p = p->next; }
        else {
            if (t->known && !t->dots) fail("too many arguments", 0);
            a = operand(a);
        }
        if (a->t->kind == STRUCT) fail("a struct as an argument is not supported yet", 0);
        list = node(N_ARG, a->t, a, list);              /* the last one first */
        size += 2;
    } while (have(','));
    want(')');
    if (p) fail("too few arguments", 0);
    if (t->to->kind == STRUCT) fail("a struct as a result is not supported yet", 0);
    n = node(N_CALL, t->to, f, list);
    n->val = size;
    return n;
}

static void string(int g)
{
    int k;

    fprintf(out, " data G%d\n", g);
    for (k = 0; k <= slen; k++) {
        if (k % 20 == 0) fprintf(out, " byte ");
        fprintf(out, "%d%c", str[k] & 255, k == slen || k % 20 == 19 ? '\n' : ',');
    }
}

/* what can follow an operand */
static struct node *after(struct node *n)
{
    for (;;)
        switch (tok) {
        case '[':
            next();
            n = binary(N_ADD, n, expr());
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
        n = con(numuns ? &tuint : &tint, (long)numval);
        next();
        break;
    case T_STR:
        s = (struct sym *)temp(sizeof(struct sym));
        s->val = newthing();
        string(s->val);
        n = ind(adr(ptrto(mktype(ARRAY, &tchar, slen + 1)), s, 0));
        next();
        break;
    case T_ID:
        s = id->sym;
        if (!s) {
            struct name *nm = id;

            next();
            if (tok != '(') fail("not declared:", nm->s);
            t = mktype(FUNC, &tint, 0);
            s = newfunc(nm, t);
            nm->sym = s;                /* (for the rest of the program) */
        } else next();
        if (s->kind == ENUMC) n = con(&tint, s->val);
        else if (s->kind == LOCAL) n = ind(adr(ptrto(s->type), 0, s->val));
        else if (s->kind == TYPEDEF) fail("this is a type:", s->name->s);
        else n = ind(adr(ptrto(s->type), s, 0));
        break;
    default:
        fail("an expression is missing", 0);
    }
    return after(n);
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
        n = unary();
        if (n->op != N_IND) fail("this has no address", 0);
        return n->l;
    case '+': case '-': case '~':
        next();
        n = operand(unary());
        numeric(n);
        if (k == '+') return n;
        if (n->op == N_CON) return con(n->t, k == '-' ? -(long)n->val : ~(long)n->val);
        return node(k == '-' ? N_NEG : N_COM, n->t, n, 0);
    case '!':
        next();
        n = operand(unary());
        if (n->op == N_CON) return con(&tint, !n->val);
        return node(N_NOT, &tint, n, 0);
    case K_SIZEOF:
        next();
        if (tok == '(') {
            next();
            if (istype()) t = typename();
            else t = expr()->t;
            want(')');
        } else t = unary()->t;
        if (!t->size) fail("this size is not known", 0);
        return con(&tuint, (long)t->size);
    case '(':
        next();
        if (istype()) {
            t = typename();
            want(')');
            n = value(unary());
            if (t->kind == VOID) return node(N_CAST, t, n, 0);
            if (n->t->kind == VOID || n->t->kind == STRUCT || t->kind == STRUCT || t->kind == ARRAY || t->kind == FUNC)
                fail("this type cannot be converted", 0);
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
                if ((op == N_ANDAND) == (l->val == 0)) l = con(&tint, op == N_OROR);
                else l = r->op == N_CON ? con(&tint, r->val != 0) : node(N_NOT, &tint, node(N_NOT, &tint, r, 0), 0);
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
    if (isint(a->t) && isint(b->t)) {
        a = operand(a); b = operand(b);
        t = a->t->kind == UINT || b->t->kind == UINT ? &tuint : &tint;
    } else if (isptr(a->t) && (isnull(b) || (isptr(b->t) && b->t->to->kind == VOID))) t = isnull(b) ? a->t : b->t;
    else if (isptr(b->t) && isnull(a)) t = b->t;
    else {
        t = a->t;
        if (t->kind != VOID || b->t->kind != VOID) b = convert(b, t);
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

static int constant(void)
{
    struct node *n = value(conditional());

    if (n->op != N_CON) fail("a constant is needed", 0);
    return n->val;
}

/* ----------------------------------------------------------- expressions: code */
static char *opnames[] = { 0, 0, 0, 0,
    "addp", "sub", "mul", "div", "divu", "mod", "modu", "and", "or", "xor", "shl", "shr", "shru",
    "eq", "ne", "lt", "le", "gt", "ge", "ltu", "leu", "gtu", "geu", "neg", "com", "not" };

static void gen(struct node *n, int used);
static void cond(struct node *n, int l, int sense);

static int isbyte(int v) { return v >= -128 && v < 128; }

/* variables in the frame that an instruction with a byte reaches */
static int near(struct node *a) { return a->op == N_ADR && !a->s && isbyte(a->val); }

static int narrow(struct type *t) { return t->kind == CHAR || t->kind == UCHAR; }

static void load(struct node *a, struct type *t)
{
    if (a->op == N_ADR && a->s && a->s->kind != FUNCT) {
        opa(narrow(t) ? "ldgc" : "ldg", a->s, a->val, 0);
        if (t->kind == UCHAR) op0("zxt");
    } else if (near(a) || (a->op == N_ADR && !a->s && !narrow(t))) {
        op1(narrow(t) ? "ldlc" : "ldl", a->val);
        if (t->kind == UCHAR) op0("zxt");
    } else {
        gen(a, 1);
        op0(t->kind == CHAR ? "ldc" : t->kind == UCHAR ? "ldu" : "ldi");
    }
}

/* what is on top goes to address a */
static void store(struct node *a, struct type *t)
{
    if (a->op == N_ADR && a->s) opa(narrow(t) ? "stgc" : "stg", a->s, a->val, 0);
    else if (near(a) || (a->op == N_ADR && !narrow(t))) op1(narrow(t) ? "stlc" : "stl", a->val);
    else {
        gen(a, 1);
        op0(narrow(t) ? "sac" : "sai");
    }
}

/* n, whose low byte is all that is wanted */
static struct node *lowbyte(struct node *n)
{
    while (n->op == N_CAST) n = n->l;
    return n;
}

static void genasg(struct node *n, int used)
{
    struct node *a = n->l->l, *r = n->r;
    struct type *t = n->t;

    if (t->kind == STRUCT) {
        if (used) { gen(a, 1); op0("dup"); }
        else gen(a, 1);
        gen(r->l, 1);
        op1("mov", (int)t->size);
        return;
    }
    if (narrow(t) && !used) r = lowbyte(r);
    gen(r, 1);
    if (used) op0("dup");
    store(a, t);
}

static void genchange(struct node *n, int used)
{
    struct node *a = n->l->l;
    struct type *t = n->t;
    int c = narrow(t), local = near(a) && !c;

    if (local || (a->op == N_ADR && a->s && !c)) {
        if (used && n->op == N_POST) load(a, t);
        opa(local ? "incl" : "incg", a->s, a->val, n->val);
        if (used && n->op == N_PRE) load(a, t);
        return;
    }
    gen(a, 1);
    if (n->op == N_POST && used) op1(c ? "pincc" : "pinc", n->val);
    else op1(c ? "incmc" : "incm", n->val);
    if (!used) op0("drop");
    else if (t->kind == UCHAR) op0("zxt");
}

static void gencall(struct node *n, int used)
{
    struct node *a;

    for (a = n->r; a; a = a->r) gen(a->l, 1);
    a = n->l;
    if (a->op == N_ADR && a->s && a->s->kind == FUNCT) {
        fprintf(out, " call P%d,%d\n", a->s->val, n->val);
        a->s->given |= 2;
    } else { gen(a, 1); op1("calli", n->val); }
    if (!used && n->t->kind != VOID) op0("drop");
}

/* code for n; its value stays on top if it is used */
static void gen(struct node *n, int used)
{
    int l, m;

    switch (n->op) {
    case N_HOLE:
        return;
    case N_CON:
        if (used) op1("con", n->val);
        return;
    case N_ADR:
        if (!used) return;
        if (n->s && n->s->kind == FUNCT) { fprintf(out, " lap P%d\n", n->s->val); n->s->given |= 2; }
        else opa(n->s ? "lag" : "lal", n->s, n->val, 0);
        return;
    case N_IND:
        if (!used) gen(n->l, 0);
        else if (n->t->kind == STRUCT) gen(n->l, 1);
        else load(n->l, n->t);
        return;
    case N_ASG: genasg(n, used); return;
    case N_OPASG:
        gen(n->l->l, 1);
        op0("dup");
        op0(n->t->kind == CHAR ? "ldc" : n->t->kind == UCHAR ? "ldu" : "ldi");
        gen(n->r, 1);
        op0(narrow(n->t) ? used ? "tec" : "stc" : used ? "tei" : "sti");
        return;
    case N_PRE: case N_POST: genchange(n, used); return;
    case N_CALL: gencall(n, used); return;
    case N_COMMA:
        gen(n->l, 0);
        gen(n->r, used);
        return;
    case N_CAST:
        if (used && n->t->kind == CHAR) { gen(lowbyte(n), 1); op0("sxt"); }
        else if (used && n->t->kind == UCHAR) { gen(lowbyte(n), 1); op0("zxt"); }
        else gen(n->l, used);
        return;
    case N_COND:
        l = ++labels; m = ++labels;
        cond(n->l, l, 0);
        gen(n->r->l, used);
        jump("jmp", m);
        label(l);
        gen(n->r->r, used);
        label(m);
        return;
    case N_NEG: case N_COM: case N_NOT:
        gen(n->l, used);
        if (used) op0(opnames[n->op]);
        return;
    }
    if (n->op == N_ANDAND || n->op == N_OROR || (used && n->op >= N_EQ && n->op <= N_GEU)) {
        l = ++labels; m = ++labels;             /* 1 or 0 */
        cond(n, l, 0);
        if (used) op0("c1");
        jump("jmp", m);
        label(l);
        if (used) op0("c0");
        label(m);
        return;
    }
    if (!used) { gen(n->l, 0); gen(n->r, 0); return; }
    gen(n->l, 1);
    if (n->op == N_ADD) {
        if (n->r->op == N_CON) { op1("adi", n->r->val); return; }
        if (n->r->op == N_ADR && n->r->s && n->r->s->kind != FUNCT) { opa("adp", n->r->s, n->r->val, 0); return; }
        if (n->r->op == N_ADR && !n->r->s) { op1("adl", n->r->val); return; }
    }
    if (n->op == N_SHL && n->r->op == N_CON && n->r->val == 1) { op0("lsl1"); return; }
    gen(n->r, 1);
    op0(opnames[n->op]);
}

/* to l if n is true (sense 1) or false (0), or else on */
static void cond(struct node *n, int l, int sense)
{
    int m;

    switch (n->op) {
    case N_CON:
        if ((n->val != 0) == sense) jump("jmp", l);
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
        op0(opnames[n->op]);
    } else gen(n, 1);
    jump(sense ? "jt" : "jf", l);
}

/* ------------------------------------------------------------- declarations */
static int storage;             /* K_EXTERN and the like, 0 for none */
static struct name *declname;   /* what declarator() found */
static struct sym *params;      /* and the parameters, if it is a function */

static int istype(void)
{
    if (tok == T_ID) return id->sym && id->sym->kind == TYPEDEF;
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
    unsigned size = 0;

    next();
    if (tok == T_ID) { tag = id; s = id->tag; next(); }
    if (s && tok != '{') {
        if (s->type->kind != STRUCT) fail("this is an enum:", tag->s);
        return s->type;
    }
    if (s && !s->type->known) t = s->type;
    else {
        t = mktype(STRUCT, 0, 0);
        if (tag) declare(tag, TAG, t);
    }
    if (!have('{')) return t;
    while (tok != '}') {
        base = specifier();
        do {
            f = (struct sym *)perm(sizeof(struct sym));
            f->kind = FIELD;
            f->type = declarator(base);
            f->name = declname;
            if (!declname) fail("a field's name is missing", 0);
            if (!f->type->size) fail("the size of this field is not known:", declname->s);
            f->val = isunion ? 0 : (int)size;
            if (!isunion) size += f->type->size;
            else if (f->type->size > size) size = f->type->size;
            if (last) last->next = f; else t->list = f;
            last = f;
        } while (have(','));
        want(';');
    }
    next();
    t->size = size;
    t->known = 1;
    return t;
}

static struct type *enumeration(void)
{
    int v = 0;
    struct sym *s;
    struct name *n;

    next();
    if (tok == T_ID) {
        if (!id->tag) declare(id, TAG, &tint);
        next();
    }
    if (have('{')) {
        while (tok != '}') {
            if (tok != T_ID) fail("a name is missing", 0);
            n = id;
            next();
            if (have('=')) v = constant();
            s = declare(n, ENUMC, &tint);
            s->val = v++;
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
    int sign = 0, any = 0;

    storage = 0;
    for (;;) {
        if (isstorage()) {
            storage = tok;
            next();
            continue;
        }
        switch (tok) {
        case K_CONST: case K_VOLATILE: next(); continue;
        case K_SIGNED: case K_UNSIGNED: sign = tok; next(); continue;
        case K_SHORT: any = 1; next(); continue;
        case K_INT: any = 1; next(); continue;
        case K_CHAR: t = &tchar; next(); continue;
        case K_VOID: t = &tvoid; next(); continue;
        case K_STRUCT: t = structure(0); continue;
        case K_UNION: t = structure(1); continue;
        case K_ENUM: t = enumeration(); continue;
        case K_LONG: case K_FLOAT: case K_DOUBLE: fail("this type is not supported yet", 0);
        }
        if (tok == T_ID && !t && !sign && !any && id->sym && id->sym->kind == TYPEDEF) {
            t = id->sym->type;
            next();
            continue;
        }
        break;
    }
    if (sign == K_UNSIGNED) t = t == &tchar ? &tuchar : &tuint;
    return t ? t : &tint;                       /* (none at all is int) */
}

/* the parameters of a function, after its ( */
static struct type *parameters(struct type *result)
{
    struct type *f = mktype(FUNC, result, 0), *base;
    struct sym *p, *last = 0;
    int old = tok == T_ID && !istype(), keep = storage;

    if (tok == ')') { next(); params = 0; return f; }
    f->known = !old;
    do {
        if (tok == T_DOTS) { next(); f->dots = 1; break; }
        p = (struct sym *)perm(sizeof(struct sym));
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
    unsigned n = 0;

    if (have('(')) {
        struct type *f = parameters(t);
        struct sym *p = params;

        f->to = suffix(t);
        params = p;
        if (f->to->kind == ARRAY || f->to->kind == FUNC) fail("a function cannot have this as its result", 0);
        return f;
    }
    if (!have('[')) return t;
    if (tok != ']') {
        n = constant();
        if (!n) fail("an array of 0 elements", 0);
    }
    want(']');
    t = suffix(t);
    if (!t->size) fail("the size of an element is not known", 0);
    if (n && n > 65535 / t->size) fail("this array is too large", 0);
    return mktype(ARRAY, t, n * t->size);
}

/* a name with *, [] and () around it: its type, if it begins with t */
static struct type *declarator(struct type *t)
{
    declname = 0;
    while (have('*')) {
        t = ptrto(t);
        while (tok == K_CONST || tok == K_VOLATILE) next();
    }
    if (tok == '(') {
        next();
        if (istype() || tok == ')') {           /* no name: a function */
            struct type *f = parameters(t);

            declname = 0;
            f->to = suffix(t);
            return f;
        } else {                                /* what is in the brackets is about what comes after them */
            struct type *hole = mktype(VOID, 0, 0), *inner = declarator(hole), *ptr;
            struct name *n = declname;
            struct sym *p = params;
            int direct = inner == hole;

            want(')');
            t = suffix(t);
            declname = n;
            if (direct) return t;
            params = p;
            ptr = hole->ptr;
            *hole = *t;
            hole->ptr = ptr;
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
    struct type *t = declarator(specifier());

    if (declname) fail("a name is not wanted here:", declname->s);
    return t;
}

/* ---------------------------------------------------------------- statements */
static int breakl, contl;       /* where break and continue go */
static int inswitch;            /* the switch's number of cases, -1 outside */
static struct { int val, l; } cases[256];
static int ncases, defl;
static int frame, framemax;     /* how much the variables take */
static struct type *result;     /* of the function */
static struct sym *gotos;       /* labels */

static void block(void);
static void globalvar(struct name *n, struct type *t);

/* room for a variable: where it begins */
static int room(unsigned size)
{
    if ((unsigned)frame + size > 32000) fail("the variables are too large", 0);
    frame += size;
    if (frame > framemax) framemax = frame;
    return -frame;
}

static void localdecl(struct sym *start)
{
    struct type *base = specifier(), *t;
    struct name *n;
    struct sym *s;
    int sto = storage;

    if (tok != ';') do {
        t = declarator(base);
        n = declname;
        if (!n) fail("a name is missing", 0);
        if (inblock(n, start)) fail("declared twice:", n->s);
        if (sto == K_TYPEDEF) { declare(n, TYPEDEF, t); continue; }
        if (t->kind == FUNC || sto == K_EXTERN) { globalvar(n, t); continue; }
        if (!t->size) fail("the size is not known:", n->s);
        if (sto == K_STATIC) {
            s = declare(n, GLOBAL, t);
            s->val = newthing();
            if (tok == '=') fail("a value for a static variable is not supported yet", 0);
            fprintf(out, " bss G%d,%u\n", s->val, t->size);
            continue;
        }
        s = declare(n, LOCAL, t);
        s->val = room(t->size);
        if (have('=')) {
            struct node *l = ind(adr(ptrto(t), 0, s->val));

            if (t->kind == ARRAY || t->kind == STRUCT) fail("such values are not supported yet", 0);
            codeline();
            gen(node(N_ASG, t, l, convert(assign(), t)), 0);
        }
    } while (have(','));
    want(';');
}

static struct sym *gotolabel(struct name *n)
{
    struct sym *s;

    for (s = gotos; s; s = s->next) if (s->name == n) return s;
    s = (struct sym *)perm(sizeof(struct sym));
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
    if (c->op == N_CON || c->op == N_ADR) return 1;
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

static void switches(void)
{
    int first = ncases, oldd = defl, olds = inswitch, oldb = breakl, l = ++labels, k;
    struct node *n = condition();

    numeric(n);
    gen(n, 1);
    jump("jmp", l);
    inswitch = first; defl = 0;
    breakl = ++labels;
    statement();
    jump("jmp", breakl);
    label(l);
    for (k = first; k < ncases; k++) fprintf(out, " caseq %d,L%d\n", cases[k].val, cases[k].l);
    op0("drop");
    jump("jmp", defl ? defl : breakl);
    label(breakl);
    ncases = first; defl = oldd; inswitch = olds; breakl = oldb;
}

static void simple(void)
{
    struct node *n, *c = 0, *i = 0;
    struct sym *s;
    int l, m, k, at;

    codeline();
    switch (tok) {
    case ';': next(); return;
    case '{': block(); return;
    case K_IF:
        next();
        n = condition();
        l = ++labels;
        cond(n, l, 0);
        statement();
        if (have(K_ELSE)) {
            m = ++labels;
            jump("jmp", m);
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
        else jump("jmp", m);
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
        else if (c) jump("jmp", at);
        label(l);
        loopbody(k, m);
        label(m);
        if (i) gen(i, 0);
        if (at) label(at);
        if (c) cond(c, l, 1);
        else jump("jmp", l);
        label(k);
        return;
    case K_SWITCH: next(); switches(); return;
    case K_CASE:
        next();
        if (inswitch < 0) fail("case without switch", 0);
        k = constant();
        want(':');
        for (l = inswitch; l < ncases; l++) if (cases[l].val == k) fail("this case is there twice", 0);
        if (ncases == 256) fail("too many cases", 0);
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
        jump("jmp", breakl);
        want(';');
        return;
    case K_CONTINUE:
        next();
        if (!contl) fail("continue without a loop", 0);
        jump("jmp", contl);
        want(';');
        return;
    case K_GOTO:
        next();
        if (tok != T_ID) fail("a label is missing", 0);
        jump("jmp", gotolabel(id)->val);
        next();
        want(';');
        return;
    case K_RETURN:
        next();
        if (tok != ';') {
            if (result->kind == VOID) fail("this function has no result", 0);
            gen(convert(expr(), result), 1);
            op0("retf");
        } else if (result->kind == VOID) op0("ret");
        else { op0("c0"); op0("retf"); }
        want(';');
        return;
    case T_ID:
        /* a label? only the scanner's next character can tell */
        while (ch == ' ' || ch == '\t') get();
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
    tempp = t;
}

static void block(void)
{
    struct sym *old = scope;
    int f = frame;
    char *t = tempp;

    next();
    while (tok != '}') {
        if (tok == T_END) fail("the end of the file in a function", 0);
        if (istype() || isstorage()) localdecl(old);
        else statement();
    }
    next();
    undeclare(old);
    frame = f;
    tempp = t;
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
            q->type = t->kind == ARRAY ? ptrto(t->to) : t->kind == FUNC ? ptrto(t) : t;
        } while (have(','));
        want(';');
    }
    level = 1;
    old = scope;
    frame = framemax = 0;
    breakl = contl = 0; inswitch = -1; ncases = 0; gotos = 0;
    result = f->type->to;
    fprintf(out, " proc P%d,%s\n", f->val, f->name->s);
    codeline();
    for (q = list; q; q = q->next) {
        if (!q->name) fail("a parameter's name is missing", 0);
        if (q->type->kind == STRUCT) fail("a struct as an argument is not supported yet", 0);
        p = declare(q->name, LOCAL, q->type);
        p->val = narrow(q->type) ? at + 1 : at;
        at += 2;
    }
    block();
    undeclare(old);
    if (result->kind == VOID) op0("ret");
    else { op0("c0"); op0("retf"); }
    fprintf(out, " endp %d\n", framemax);
    for (p = gotos; p; p = p->next) if (!p->given) fail("this label is not there:", p->name->s);
    level = 0;
}

/* a variable or a function that all may know: n, of type t */
static void globalvar(struct name *n, struct type *t)
{
    struct sym *s = n->sym, *g;

    while (s && s->kind != GLOBAL && s->kind != FUNCT) s = s->outer;
    if (s && (s->kind == FUNCT) != (t->kind == FUNC)) fail("this is something else already:", n->s);
    if (s) {
        if (!same(s->type, t)) fail("declared before with another type:", n->s);
        if (t->kind == FUNC ? t->known || !s->type->known : t->size != 0) s->type = t;
    } else if (t->kind == FUNC) {
        s = newfunc(n, t);
        if (!level) n->sym = s;
    } else {
        s = (struct sym *)perm(sizeof(struct sym));
        s->name = n; s->kind = GLOBAL; s->type = t; s->val = newthing();
        s->next = globals; globals = s;
        if (!level) n->sym = s;
    }
    if (level) {                /* the name goes at the block's end, the thing stays */
        if (n->sym != s) {
            g = declare(n, s->kind, s->type);
            fail("a function or extern variable that is declared only in a block is not supported yet:", g->name->s);
        }
    }
    if (storage != K_EXTERN && t->kind != FUNC) s->given |= 1;
}

static void external(void)
{
    struct type *base, *t;
    struct name *n;
    int sto;

    if (have(';')) return;
    if (tok != T_ID && !istype() && !isstorage()) fail("a declaration is missing", 0);
    base = specifier();
    sto = storage;
    if (have(';')) return;
    do {
        t = declarator(base);
        n = declname;
        storage = sto;
        if (!n) fail("a name is missing", 0);
        if (sto == K_TYPEDEF) { declare(n, TYPEDEF, t); continue; }
        if (n->sym && (n->sym->kind == TYPEDEF || n->sym->kind == ENUMC)) fail("declared twice:", n->s);
        if (t->kind == FUNC) {
            struct sym *p = params;

            globalvar(n, t);
            params = p;
            if (tok != ',' && tok != ';') { function(n->sym, t); return; }
            continue;
        }
        if (t->kind == VOID) fail("a variable cannot be void:", n->s);
        globalvar(n, t);
        if (tok == '=') fail("a value for a variable outside of functions is not supported yet", 0);
    } while (have(','));
    want(';');
}

static void base(struct type *t, int kind, unsigned size)
{
    t->kind = kind; t->size = size;
}

int main(int argc, char *argv[])
{
    struct sym *s;
    struct name *n;
    int k;

    if (argc != 3) { fprintf(stderr, "Usage: c1 prog.c prog.p\n"); return 1; }
    in = fopen(argv[1], "r");
    if (!in) { fprintf(stderr, "c1: cannot open %s\n", argv[1]); return 1; }
    out = fopen(argv[2], "w");
    if (!out) { fprintf(stderr, "c1: cannot write %s\n", argv[2]); return 1; }
    base(&tvoid, VOID, 0); base(&tchar, CHAR, 1); base(&tuchar, UCHAR, 1);
    base(&tint, INT, 2); base(&tuint, UINT, 2);
    for (k = 0; keywords[k]; k++) word(keywords[k])->key = K_AUTO + k;
    ch = '\n'; line = 0;                        /* (as a # can be in the first line) */
    next();
    while (tok != T_END) external();
    n = word("main");
    s = n->sym;
    if (!s || s->kind != FUNCT || !(s->given & 1)) { line = 0; fail("there is no main", 0); }
    fprintf(out, " proc P0,program\n call P%d,0\n rt exit,2\n endp 0\n", s->val);
    for (s = funcs; s; s = s->next)
        if (s->given == 2) fprintf(out, " native P%d,%s\n", s->val, s->name->s);
    for (s = globals; s; s = s->next) {
        if (!(s->given & 1)) fail("this variable is not defined:", s->name->s);
        if (!s->type->size) fail("the size is not known:", s->name->s);
        fprintf(out, " bss G%d,%u\n", s->val, s->type->size);
    }
    fprintf(out, "* cc: 0 errors\n");
    if (fclose(out)) { fprintf(stderr, "c1: cannot write %s\n", argv[2]); return 1; }
    return 0;
}
