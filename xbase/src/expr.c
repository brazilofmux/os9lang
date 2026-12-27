/* Expressions become codes for the machine in run.c. There is no pass before: the line is read where p is */
#include "xb.h"
#include "codes.h"
#include "table.h"
#include "prog.h"

#define DEEP 24
char *p;
byte code[CODE + WINDOW];
int codefloor = 0;
int ncode;
static int depth;

void forgetcode(void) { ncode = codefloor; }
int mark(int at) { if (at >= 0) ncode = at; return ncode; }

#define BLANKS while (*p == ' ') p++
void skip(void) { while (*p == ' ' || *p == '\t') p++; }

int word(char *w)
{
    char *q;
    int n = 0;

    skip();
    for (q = p; *w && toupper(*q & 255) == *w; q++, w++) n++;
    if (*w && n < 4) return 0;
    if (isalnum(*q & 255) || *q == '_') return 0;
    p = q;
    skip();
    return 1;
}

/* the word that is next, among those of a table: which one, or -1. p is behind it */
int oneof(char **t)
{
    int k, c;

    skip();
    c = toupper(*p & 255);
    for (k = 0; t[k]; k++) if (*t[k] == c && word(t[k])) return k;
    return -1;
}

/* a name: to gets 10 characters of it */
int name(char *to)
{
    int n = 0;

    skip();
    if (!isalpha(*p & 255) && *p != '_') return 0;
    for (; isalnum(*p & 255) || *p == '_'; p++) if (n < NAME) to[n++] = toupper(*p & 255);
    to[n] = 0;
    return n;
}

/* ---------------------------------------------------------------- names */
#define SYMS 600
struct sym *syms[SYMS];
static struct sym *hash[32];
int nsyms = 0;
/* the number of each is behind it, so that codes can have it */
struct numbered { struct sym s; int no; };

struct sym *symbol(char *n)
{
    struct sym *s;
    unsigned h = 0;
    char *q;

    for (q = n; *q; q++) h = h * 3 + *q;
    h &= 31;
    for (s = hash[h]; s; s = s->next) if (!strcmp(s->name, n)) return s;
    if (nsyms == SYMS || !(s = malloc(sizeof(struct numbered)))) error(E_MEMORY);
    strcpy(s->name, n); s->v = 0; s->stamp = 0; s->proc = 0; s->next = hash[h]; hash[h] = s;
    ((struct numbered *)s)->no = nsyms;
    syms[nsyms++] = s;
    return s;
}
struct sym *symbolno(int n) { return syms[n]; }
void forgetfields(void) { int k; for (k = 0; k < nsyms; k++) syms[k]->stamp = 0; }

/* ---------------------------------------------------------------- codes */
void put(int c)
{
    if (ncode == CODE) wrong(E_DEEP, p);
    code[ncode++] = c;
}
static void puts2(char *s, int n)
{
    if (ncode + n > CODE) wrong(E_DEEP, p);
    memcpy((char *)code + ncode, s, n);
    ncode += n;
}
static void put2(int k) { put(k >> 8); put(k); }
void putsym(struct sym *s) { put2(((struct numbered *)s)->no); }
void unput(int n) { ncode -= n; }
static void land(int at) { int n = ncode - at; code[at] = n >> 8; code[at + 1] = n; }        /* (from there: codes may be moved) */
static int jump(int c) { put(c); put2(0); return ncode - 2; }

static void either(void);
static void unary(void);

static void constant(struct value *v)
{
    if (v->t == 'N') { put(K_NUM); put(v->dec); put(v->len); puts2((char *)&v->u.l, sizeof v->u.l); }
    else { put(K_DBL); put(v->dec); put(v->len); puts2((char *)&v->u.d, sizeof v->u.d); }
}

static void closing(void)
{
    BLANKS;
    if (*p != ')') wrong(E_PAREN, p);
    p++;
}

static void function(char *n, char *at)
{
    int f = findfunction(n, compiling || symbol(n)->proc), k = 0, a, b, most, least;
    char *s;

    p++;
    if (f == F_IIF) {                   /* only one of the two is worked out */
        either(); skip(); if (*p++ != ',') wrong(E_SYNTAX, p - 1);
        a = jump(K_ELSE);
        either(); skip(); if (*p++ != ',') wrong(E_SYNTAX, p - 1);
        b = jump(K_JUMP); land(a);
        either(); land(b);
        closing();
        return;
    }
    BLANKS;
    if (*p != ')') for (;;) {
        either(); k++; skip();
        if (*p != ',') break;
        p++;
    }
    closing();
    if (f == F_NONE) {
        if (!compiling && !find1(symbol(n), 1)) wrong(E_FUNCTION, at);
        put(K_USER); put2(((struct numbered *)symbol(n))->no); put(k);
        return;
    }
    for (s = fargs[f], most = least = 0; *s; s++) { most++; if (isupper(*s)) least++; }
    if (k < least || k > most) wrong(E_COUNT, p);
    put(K_CALL); put(f); put(k);
}

/* what is between [ and ]: K_INDEX and how many */
static int subscripts(void)
{
    int k = 0;

    do { if (k) p++; either(); k++; skip(); } while (*p == ',' && k < 2);
    if (*p != ']') wrong(E_SUBSCRIPT, p);
    p++;
    return K_INDEX << 8 | k;
}
int indexes(void) { depth = 0; p++; return subscripts() & 255; }

static void primary(void)
{
    struct value v;
    char n[NAME + 1], *q, end;
    int c, k;

    BLANKS;
    if (++depth > DEEP) wrong(E_DEEP, p);
    c = *p;
    if (isdigit(c & 255) || (c == '.' && isdigit(p[1] & 255))) {
        q = p;
        while (isdigit(*p & 255)) p++;
        if (*p == '.' && isdigit(p[1] & 255)) { p++; while (isdigit(*p & 255)) p++; }
        readnumber(q, p - q, &v);
        for (c = 0; isdigit(q[c] & 255); c++) ;
        if (c > (v.dec ? 10 : 9)) v.len = c + 1 + (v.dec ? v.dec + 1 : 0);    /* one that is written so long is shown so */
        constant(&v);
    } else if (c == '"' || c == '\'' || c == '[') {
        end = c == '[' ? ']' : c;
        for (q = ++p; *p && *p != end; p++) ;
        if (!*p) wrong(E_STRING, p);
        if (p - q > LONGEST) wrong(E_LONG, p);
        put(K_STR); put(p - q); puts2(q, p - q);
        p++;
    } else if (c == '(') {
        k = ncode; p++; either(); closing();
        if (ncode == k + 3 && (code[k] == K_NAME || code[k] == K_VAR)) put(K_VALUE);        /* DO f WITH (x) does not give x itself */
    }
    else if (c == '@') {
        p++;
        if (!name(n)) wrong(E_SYNTAX, p);
        put(K_REF); put2(((struct numbered *)symbol(n))->no);
    }
    else if (c == '.') {
        c = toupper(p[1] & 255);
        if (p[2] != '.' || !(c == 'T' || c == 'F' || c == 'Y' || c == 'N')) wrong(E_SYNTAX, p);
        put(c == 'T' || c == 'Y' ? K_TRUE : K_FALSE);
        p += 3;
    } else {
        q = p;
        if (!name(n)) wrong(E_SYNTAX, p);
        c = K_NAME;
        if (*p == '-' && p[1] == '>') {
            p += 2;
            if (!strcmp(n, "M") || !strcmp(n, "MEMVAR")) c = K_VAR;
            else { put(c = K_FIELD); put2(((struct numbered *)symbol(n))->no); }
            if (!name(n)) wrong(E_SYNTAX, p);
        }
        BLANKS;
        if (*p == '(' && c == K_NAME) function(n, q);
        else {
            if (c != K_FIELD) put(*p == '[' ? K_VAR : c);
            put2(((struct numbered *)symbol(n))->no);
            if (*p == '[' && c != K_FIELD) { p++; put2(subscripts()); }
        }
    }
    depth--;
}

static void unary(void)
{
    char *q;

    BLANKS;
    if (*p == '-' || *p == '+') {
        q = p++;
        if (++depth > DEEP) wrong(E_DEEP, p);
        unary();
        depth--;
        put(*q == '-' ? K_NEG : K_PLUS);
    } else primary();
}

/* the operator that is next: its code, and how long it is; or 0 */
static int operator(int *length)
{
    register char *q;
    int k, n = 1, b;

    BLANKS;
    q = p; b = *q ? q[1] : 0;
    switch (*q) {
    case '+': k = K_ADD; break;
    case '-': k = K_SUB; break;
    case '*': k = K_MUL; if (b == '*') { k = K_POW; n = 2; } break;
    case '/': k = K_DIV; break;
    case '%': k = K_MOD; break;
    case '^': k = K_POW; break;
    case '=': k = K_EQ; if (b == '=') { k = K_SAME; n = 2; } break;
    case '<': k = K_LT; if (b == '=') { k = K_LE; n = 2; } else if (b == '>') { k = K_NE; n = 2; } break;
    case '>': k = K_GT; if (b == '=') { k = K_GE; n = 2; } break;
    case '#': k = K_NE; break;
    case '!': k = 0; if (b == '=') { k = K_NE; n = 2; } break;
    case '$': k = K_IN; break;
    default: k = 0;
    }
    *length = n;
    return k;
}

/* an expression whose operators bind at least as tight as level: 1 comparisons, 2 sums, 3 products, 4 powers */
static void binary(int level)
{
    int k, n, tight;

    unary();
    while ((k = operator(&n)) != 0) {
        tight = k >= K_EQ ? 1 : k <= K_SUB ? 2 : k == K_POW ? 4 : 3;
        if (tight < level) return;
        p += n;
        binary(tight + 1);
        put(k);
    }
}

static int dotted(char *w)              /* .AND. and the like */
{
    char *q;

    if (*p != '.') return 0;            /* (blanks are behind us) */
    for (q = p; *w; q++, w++) if (toupper(*q & 255) != *w) return 0;
    p = q;
    return 1;
}

static void negation(void)
{
    BLANKS;
    if ((*p == '!' && p[1] != '=' && p++) || dotted(".NOT.")) {
        if (++depth > DEEP) wrong(E_DEEP, p);
        negation();
        depth--;
        put(K_NOT);
    } else binary(1);
}

static void both(void)
{
    int at;

    negation();
    while (dotted(".AND.")) { at = jump(K_AND); negation(); put(K_LOGICAL); land(at); }
}

static void either(void)
{
    int at;

    both();
    while (dotted(".OR.")) { at = jump(K_OR); both(); put(K_LOGICAL); land(at); }
}

int expression(void)
{
    int at = ncode;

    depth = 0;
    BLANKS;
    if (!*p) wrong(E_SYNTAX, p);
    either();
    put(K_END);
    BLANKS;
    return at;
}
