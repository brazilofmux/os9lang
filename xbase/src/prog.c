/* Programs. A file is read once and becomes statements in blocks of memory outside the 64K: what is met often is there as codes,
 * a condition, an assignment, a call; every other command as its text, for command1. Then they run one after another.
 *
 * A statement: how long it is, 2 bytes; what it is; something small; where to go, 2 bytes; its line, 2 bytes; then its codes or text.
 * Where one is, is said in words of 2 bytes, so that 16 bits are enough for 128K. 0 is nowhere */
#include "xb.h"
#include "codes.h"
#include "table.h"
#include "prog.h"
#include "memo.h"
#include "screen.h"
#ifdef OS9
#include <far.h>
#else
int faralloc(void);
void farput(int b, unsigned at, const void *from, int n);
#endif

enum { S_END, S_TEXT, S_RAW, S_LET, S_LETA, S_SHOW, S_CALL, S_IF, S_JUMP, S_STEP, S_FOR, S_DO, S_RETURN, S_PARAM, S_DECLARE,
    S_SEQUENCE, S_ENDSEQUENCE, S_RECOVER, S_BREAK, S_SKIP, S_GO, S_APPEND, S_REPLACE };
#define ASTEXT 128                      /* in the small thing: the expression is text, as it has a macro, or an error */
#define HEAD 8

static byte cblocks[16];
static unsigned ctop = 2;
#define BLOCK(a) cblocks[(a) >> 12]
#define OFFSET(a) (((a) & 4095) << 1)

static struct { char *name; unsigned from, main; } units[16];        /* files */
static unsigned first;
static int nunits = 0, procunit = -1;
static char *procfile = 0;

static struct frame {
    struct sym *name;
    unsigned ret, line, retry;          /* retry: the statement that had the error for which this was called; or 0 */
    struct var *args;
    byte argc, nseq, area;
} frames[FRAMES + 1];
static struct { byte frame; unsigned to; } seqs[12];
static int nseq = 0;

int running = 0, pending = 1;
static unsigned pc, now1, line1;        /* the next statement, this one, its line */
static int unwindto;                    /* BREAK, RETURN TO MASTER: the frame, and where it goes on there; 0: after its call */
static unsigned unwindpc;
static struct value back, backs[4];
static int nback = 0;
static char *onerror = 0, *onescape = 0, *onkey = 0;
static byte handling = 0;
static int keying = 0;                  /* the level of what ON KEY calls, while that runs */
static int lasterror = 0;

/* ---------------------------------------------------------------- the store */
#define window (code + CODE)
static unsigned wat = 0;                /* what is in the window */
static int wn = 0;

static byte *fetch(unsigned a)
{
    byte *w;
    int n, k;

    for (;;) {
        if (a >= wat && a - wat < 300 && (n = (a - wat) << 1) + HEAD <= wn) {
            w = window + n;
            k = w[0] << 8 | w[1];
            if (k && n + k <= wn) { now1 = a; return w; }
            if (!k) { a = (a | 4095) + 1; continue; }
        }
        n = 8192 - OFFSET(a);
        if (n < HEAD) { a = (a | 4095) + 1; continue; }
        farget(BLOCK(a), OFFSET(a), window, 2);
        k = window[0] << 8 | window[1];
        if (k < 160) k = 160;           /* those behind it, too */
        if (k > n) k = n;
        farget(BLOCK(a), OFFSET(a), window, k);
        wat = a; wn = k;
        if (!(window[0] | window[1])) { wn = 0; a = (a | 4095) + 1; }
    }
}

static unsigned targetof(unsigned a) { byte b[2]; farget(BLOCK(a), OFFSET(a) + 4, b, 2); return b[0] << 8 | b[1]; }
static void aim(unsigned a, unsigned to) { byte b[2]; b[0] = to >> 8; b[1] = to; farput(BLOCK(a), OFFSET(a) + 4, b, 2); }

static unsigned codeline;

static unsigned emit(int what, int small, unsigned to, void *data, int n)
{
    byte h[HEAD];
    unsigned a;
    int all = (n + HEAD + 1) & ~1;

    if (all > WINDOW) error(E_LINE);
    if (OFFSET(ctop) + all > 8192 - HEAD) {     /* (there is always room for the 0) */
        if (OFFSET(ctop)) { h[0] = h[1] = 0; farput(BLOCK(ctop), OFFSET(ctop), h, 2); ctop = (ctop | 4095) + 1; }
        if (!(ctop & 0xffffu)) { ctop = 0xfffeu; error(E_BIG); }       /* (and again, if the line is tried in another way) */
    }
    if (!BLOCK(ctop) && !(BLOCK(ctop) = faralloc())) error(E_MEMORY);
    a = ctop;
    if (a >= wat && a - wat < 300 && (int)(a - wat) << 1 < wn) wn = (a - wat) << 1;        /* what was read there is old now */
    h[0] = all >> 8; h[1] = all; h[2] = what; h[3] = small; h[4] = to >> 8; h[5] = to; h[6] = codeline >> 8; h[7] = codeline;
    farput(BLOCK(a), OFFSET(a), h, HEAD);
    if (n) farput(BLOCK(a), OFFSET(a) + HEAD, data, n);
    ctop += all >> 1;
    return a;
}

/* ---------------------------------------------------------------- compiling a file */
byte compiling = 0;
static unsigned lineno;

/* a line as it is: how long, -1 at the end */
static int rawline(FILE *f, char *to, int room1)
{
    int k;

    if (!fgets(to, room1, f)) return -1;
    lineno++;
    if (*to == '\r') memmove(to, to + 1, strlen(to));       /* (CR and LF, from another computer) */
    k = strlen(to);
    if (k && (to[k - 1] == '\n' || to[k - 1] == '\r')) k--;
    else if (k == room1 - 1) { theline = 0; codeline = lineno; error(E_LINE); }
    while (k && (to[k - 1] == '\r' || to[k - 1] == 0x1a)) k--;
    to[k] = 0;
    return k;
}

/* a line without a comment and blanks around it, with those that it goes on in */
static int readline1(FILE *f, char *to)
{
    int n = 0, k;
    char *s, quote;

    for (;;) {
        k = rawline(f, to + n, LINE - n);
        if (!n) codeline = lineno;
        if (k < 0) return n ? n : -1;
        for (s = to + n; *s == ' ' || *s == '\t'; s++) ;
        if (*s == '*' && !n) { *to = 0; return 0; }
        if (!n && s > to) memmove(to, s, strlen(s) + 1);
        for (quote = 0, s = to + n; *s; s++) {
            if (quote) { if (*s == quote) quote = 0; }
            else if (*s == '"' || *s == '\'') quote = *s;
            else if (*s == '&' && s[1] == '&') { *s = 0; break; }
        }
        k = s - to;
        while (k > n && (to[k - 1] == ' ' || to[k - 1] == '\t')) k--;
        to[k] = 0;
        if (k == n || to[k - 1] != ';') return k;
        n = k - 1;
    }
}

static struct nest { char kind; byte state; unsigned at, exits, top; } nests[16], *nest;
/* 'I' IF, 'C' DO CASE, 'W' DO WHILE, 'F' FOR, 'Q' BEGIN SEQUENCE. at: the condition that must know where the next branch is; exits: the
 * jumps to the end, each has the one before it; top: where LOOP goes to */

static void begin1(int kind)
{
    if (nest == nests + 15) error(E_NEST);
    nest++;
    nest->kind = kind; nest->state = 0; nest->at = nest->exits = 0; nest->top = ctop;
}

static void land1(unsigned *a) { if (*a) aim(*a, ctop); *a = 0; }
static void end1(void)
{
    unsigned a, b;

    if (nest->kind == 'W' || nest->kind == 'F') emit(S_JUMP, 0, nest->top, 0, 0);
    if (nest->kind == 'Q') { if (!nest->state) emit(S_ENDSEQUENCE, 0, 0, 0, 0); }
    land1(&nest->at);
    for (a = nest->exits; a; a = b) { b = targetof(a); aim(a, ctop); }
    nest--;
}
static void check(int kind) { if (nest->kind != kind) error(E_NEST); }
static void leap(struct nest *q) { q->exits = emit(S_JUMP, 0, q->exits, 0, 0); }

static int macro(char *s)
{
    for (; *s; s++) if (*s == '&' && (isalpha(s[1] & 255) || s[1] == '_')) return 1;
    return 0;
}

/* a statement with the expression that is next, as codes or as text */
static unsigned withcodes(int what, int small, unsigned to)
{
    jmp_buf now, *old = home;
    char *was = p;
    int at = mark(-1), ok = 0;

    if (!macro(p)) {
        home = &now;
        if (!setjmp(now)) { expression(); skip(); ok = !*p; }
        home = old;
    }
    if (ok) return emit(what, small, to, code + at, mark(-1) - at);
    return emit(what, small | ASTEXT, to, was, strlen(was) + 1);
}

static char *statements[] = { "DO", "IF", "ELSE", "ELSEIF", "ENDIF", "WHILE", "ENDDO", "FOR", "NEXT", "LOOP", "EXIT", "CASE", "OTHERWISE",
    "ENDCASE", "BEGIN", "RECOVER", "END", "PROCEDURE", "FUNCTION", "RETURN", "PARAMETERS", "PRIVATE", "LOCAL", "TEXT", "BREAK", "NOTE", 0 };
enum { T_DO, T_IF, T_ELSE, T_ELSEIF, T_ENDIF, T_WHILE, T_ENDDO, T_FOR, T_NEXT, T_LOOP, T_EXIT, T_CASE, T_OTHERWISE,
    T_ENDCASE, T_BEGIN, T_RECOVER, T_END, T_PROCEDURE, T_FUNCTION, T_RETURN, T_PARAMETERS, T_PRIVATE, T_LOCAL, T_TEXT, T_BREAK, T_NOTE };

/* what may be tried: 0, and nothing is left of it, if it has an error or something behind it */
static int trying(int (*f)(char *line), char *line)
{
    jmp_buf now, *old = home;
    int at = mark(-1), ok = 0;

    home = &now;
    if (!setjmp(now)) ok = f(line);
    home = old;
    if (!ok) mark(at);
    return ok;
}

/* name = ..., name[...] = ..., also := += -= *= /= ++ -- */
static int let(char *line)
{
    char n[NAME + 1], op = 0;
    int at = mark(-1), k = 0;
    struct sym *s;

    p = line;
    if (toupper(*p & 255) == 'M' && p[1] == '-' && p[2] == '>') p += 3;
    if (!name(n)) return 0;
    skip();
    if (*p != '[' && *p != '=' && !(*p && strchr("+-*/:", *p) && (p[1] == '=' || (p[1] == *p && *p != '/')))) return 0;
    s = symbol(n);
    putsym(s);
    if (*p == '[') { k = indexes(); put(K_END); skip(); }
    if (*p != '=') {
        op = *p;
        if (op != ':' && k) return 0;
        if (op != ':') { put(K_VAR); putsym(s); }
        p++;
    }
    if (op && *p == op) {               /* ++ */
        p++; skip(); if (*p) return 0;
        p = "1"; expression(); p = "";
    } else {
        if (*p++ != '=' || *p == '=') return 0;
        expression();
        if (*p) return 0;
    }
    if (op && op != ':') unput(1);
    if (op && op != ':') { put(op == '+' ? K_ADD : op == '-' ? K_SUB : op == '*' ? K_MUL : K_DIV); put(K_END); }
    emit(k ? S_LETA : S_LET, k, 0, code + at, mark(-1) - at);
    return 1;
}

static int showing(char *line)
{
    int at = mark(-1), n = 0, fresh = 1;

    p = line + 1;
    if (*p == '?') { p++; fresh = 0; }
    skip();
    if (*p) for (;;) {
        expression(); n++;
        if (*p != ',') break;
        p++;
    }
    if (*p || n > 60) return 0;
    emit(S_SHOW, n << 1 | fresh, 0, code + at, mark(-1) - at);
    return 1;
}

static int calling(char *line)          /* DO name WITH ...: p is at the name */
{
    char n[NAME + 1], *was;
    int at = mark(-1), k = 0;

    skip(); was = p;
    if (!name(n)) return 0;
    if (p - was > NAME || (*p && *p != ' ')) return 0;  /* (the name of a file) */
    putsym(symbol(n));
    if (word("WITH")) for (;;) {
        expression(); k++;
        if (*p != ',') break;
        p++;
    }
    if (*p) return 0;
    emit(S_DO, k, 0, code + at, mark(-1) - at);
    return 1;
}

static int plain(char *line)            /* name(...), for what it does */
{
    char n[NAME + 1];
    int at = mark(-1);

    p = line;
    if (!name(n) || *p != '(') return 0;
    p = line;
    expression();
    if (*p) return 0;
    emit(S_CALL, 0, 0, code + at, mark(-1) - at);
    return 1;
}

/* commands of programs that go through a table, in their plainest form */
static int often(char *line)
{
    char n[NAME + 1];
    int at = mark(-1), k = 0, what = S_GO;

    p = line;
    if (word("SKIP")) { what = S_SKIP; if (*p) { expression(); k = 1; } }
    else if (word("GO") || word("GOTO")) { if (word("BOTTOM")) k = 1; else if (!word("TOP")) return 0; }
    else if (word("APPEND")) { what = S_APPEND; if (!word("BLANK")) return 0; }
    else if (word("REPLACE")) for (what = S_REPLACE; ; p++) {
        if (!name(n) || !word("WITH")) return 0;
        putsym(symbol(n)); expression(); k++;
        if (*p != ',') break;
    } else return 0;
    if (*p) return 0;
    emit(what, k, 0, code + at, mark(-1) - at);
    return 1;
}

/* a, b, c: how many. The rest of the line, if a ] or = is there, is another matter: -1 */
static int names(int close)
{
    char n[NAME + 1];
    int k = 0;

    do {
        if (*p == ',') p++;
        if (!name(n)) return -1;
        putsym(symbol(n)); k++;
        skip();
    } while (*p == ',');
    if (close) { if (*p++ != ')') return -1; skip(); }
    return *p ? -1 : k;
}

static int forward(char *line)          /* FOR name = a TO b STEP c */
{
    char n[NAME + 1];
    struct sym *s;
    int at = mark(-1), step = 0;
    unsigned jump;
    char *from, *limit;

    if (!name(n)) return 0;
    s = symbol(n); skip();
    if (*p == ':') p++;
    if (*p++ != '=') return 0;
    from = p; expression(); limit = p;
    if (!word("TO")) return 0;
    limit = p; expression();
    if (word("STEP")) { step = p - line; expression(); }
    if (*p) return 0;
    mark(at);                           /* no error in it. Now once more, in three statements */
    p = from; putsym(s); expression(); emit(S_LET, 0, 0, code + at, mark(-1) - at); mark(at);
    jump = emit(S_JUMP, 0, 0, 0, 0);
    begin1('F');
    putsym(s);
    if (step) { p = line + step; expression(); }
    emit(S_STEP, step != 0, 0, code + at, mark(-1) - at); mark(at);
    aim(jump, ctop);
    p = limit; putsym(s); expression();
    if (step) { p = line + step; expression(); }
    nest->exits = emit(S_FOR, step != 0, 0, code + at, mark(-1) - at);
    return 1;
}

static void statement(char *line)
{
    int k, at = mark(-1);
    struct nest *q;
    char *was;
    char n[NAME + 1];

    if (nest->kind == 'C' && !nest->state) {            /* before the first CASE nothing is done */
        p = line; k = oneof(statements);
        if (k != T_CASE && k != T_OTHERWISE && k != T_ENDCASE && k != T_END) return;
    }
    if (!macro(line)) {
        if (trying(let, line)) return;
        if (*line == '?' && trying(showing, line)) return;
        if (strchr("SGARsgar", *line) && trying(often, line)) return;
    }
    mark(at);
    p = line; k = oneof(statements);
    if (k == T_LOCAL && p - line < 5) k = -1;           /* LOCA is LOCATE */
    was = p;
    switch (k) {
    case T_DO:
        if (word("CASE")) { begin1('C'); return; }
        if (!word("WHILE")) { if (!macro(line) && trying(calling, line)) return; break; }
    case T_WHILE: begin1('W'); nest->exits = withcodes(S_IF, 0, 0); return;
    case T_ENDDO: check('W'); end1(); return;
    case T_IF: begin1('I'); nest->at = withcodes(S_IF, 0, 0); return;
    case T_ELSE: case T_ELSEIF:
        check('I'); if (nest->state) error(E_NEST);
        leap(nest); land1(&nest->at);
        if (k == T_ELSE) nest->state = 1; else nest->at = withcodes(S_IF, 0, 0);
        return;
    case T_ENDIF: check('I'); end1(); return;
    case T_CASE: case T_OTHERWISE:
        check('C'); if (nest->state == 2) error(E_NEST);
        if (nest->state) leap(nest);
        land1(&nest->at);
        nest->state = 1;
        if (k == T_CASE) nest->at = withcodes(S_IF, 0, 0); else nest->state = 2;
        return;
    case T_ENDCASE: check('C'); end1(); return;
    case T_FOR: if (!macro(line) && trying(forward, line)) return; error(E_SYNTAX);
    case T_NEXT: check('F'); end1(); return;
    case T_LOOP: case T_EXIT:
        for (q = nest; q->kind != 'W' && q->kind != 'F'; q--) if (!q->kind) error(E_NEST);
        for (q = nest; q->kind != 'W' && q->kind != 'F'; q--) if (q->kind == 'Q' && !q->state) emit(S_ENDSEQUENCE, 0, 0, 0, 0);
        if (k == T_LOOP) emit(S_JUMP, 0, q->top, 0, 0); else leap(q);
        return;
    case T_BEGIN:
        if (!word("SEQUENCE")) break;
        begin1('Q'); nest->at = emit(S_SEQUENCE, 0, 0, 0, 0); return;
    case T_RECOVER:
        check('Q'); if (nest->state) error(E_NEST);
        emit(S_ENDSEQUENCE, 0, 0, 0, 0); leap(nest); land1(&nest->at); nest->state = 1;
        if (word("USING")) { if (!name(n)) error(E_SYNTAX); putsym(symbol(n)); emit(S_RECOVER, 0, 0, code + at, 2); }
        return;
    case T_END: if (!nest->kind) error(E_NEST); end1(); return;
    case T_PARAMETERS: case T_PRIVATE: case T_LOCAL:
        if (k == T_PRIVATE && word("ALL") && !*p) break;
        p = was; k = names(0);
        if (k < 0) break;               /* with values or arrays: command1 */
        p = line;
        emit(word("PARAMETERS") ? S_PARAM : S_DECLARE, k << 1 | (toupper(*line & 255) == 'L'), 0, code + at, k * 2);
        return;
    case T_RETURN:
        if (!*p) emit(S_RETURN, 0, 0, 0, 0);
        else if (word("TO") && word("MASTER")) emit(S_RETURN, 2, 0, 0, 0);
        else { p = was; withcodes(S_RETURN, 1, 0); }
        return;
    case T_BREAK: if (*p) withcodes(S_BREAK, 1, 0); else emit(S_BREAK, 0, 0, 0, 0); return;
    case T_NOTE: return;
    case -1:
        p = line; if (!name(n)) break;
        if (*p == '(' && !macro(line) && !isverb(line) && trying(plain, line)) return;
    }
    emit(S_TEXT, 0, 0, line, strlen(line) + 1);
}

static void openends(void) { if (nest != nests) { codeline = lineno; error(E_NEST); } }

/* what begins at a or behind it is not there any more */
static void forgetfrom(unsigned a)
{
    int k;

    if (ctop == a) return;
    forgetstatics(a);
    for (k = 0; k < nsyms; k++) if (symbolno(k)->proc >= a) symbolno(k)->proc = 0;
    while (nunits && units[nunits - 1].from >= a) { free(units[--nunits].name); if (procunit == nunits) procunit = -1; }
    ctop = a; wn = 0;
}

/* a line of a file that is read: 0 at the end */
static int fileline(FILE *f, char *line, int at)
{
    static byte intext, begun, headed;
    static char n[NAME + 1];
    int k;

    if (!f) { intext = begun = headed = 0; return 1; }
    mark(at);
    if (intext) {
        if (rawline(f, line, LINE) < 0) return 0;
        codeline = lineno; p = line;
        if (word("ENDTEXT")) intext = 0; else emit(S_RAW, 0, 0, line, strlen(line) + 1);
        return 1;
    }
    if (readline1(f, line) < 0) return 0;
    if (!*line) return 1;
    checkbreak();
    p = line;
    if (word("STATIC")) {               /* STATIC FUNCTION: as if it were not there */
        char *was = p;
        skip(); k = oneof(statements);
        if ((k == T_PROCEDURE || k == T_FUNCTION) && *p != '=') p = was; else p = line;
    }
    k = oneof(statements);
    if (k == T_TEXT && !*p) { intext = begun = 1; return 1; }
    if ((k == T_PROCEDURE || k == T_FUNCTION) && *p != '=') {
        openends();
        emit(S_RETURN, 0, 0, 0, 0);
        if (!name(n)) error(E_SYNTAX);
        symbol(n)->proc = ctop;
        if (!begun && !headed) first = ctop;            /* nothing before it: that is where the program begins */
        headed = 1;
        skip();
        if (*p == '(' && (p++, skip(), *p != ')')) {
            k = names(1); if (k < 0) error(E_SYNTAX);
            emit(S_PARAM, k << 1 | 1, 0, code + at, k * 2);
        }
        return 1;
    }
    begun = 1;
    statement(line);
    return 1;
}

/* the file becomes statements. The result: where the first one is */
int compile(char *file)
{
    jmp_buf now, *old = home;
    FILE *f;
    char *line, *wasp = p, *wasline = theline;
    unsigned top0 = ctop;
    int at = mark(-1), bad = 0;

    if (nunits == 16) error(E_BIG);
    if (!(f = fopen(file, "r"))) error(E_NOFILE);
    line = malloc(LINE);
    if (!line || !(units[nunits].name = malloc(strlen(file) + 1))) { if (line) free(line); fclose(f); error(E_MEMORY); }
    strcpy(units[nunits].name, file); units[nunits++].from = first = ctop;
    nest = nests; nest->kind = 0; lineno = 0;
    compiling = 1;
    home = &now;
    if (setjmp(now)) {
        bad = failed;
        sprintf(macros, "%.60s, line %u: %.300s", file, codeline, theline ? line : "");
    } else {
        fileline((FILE *)0, line, 0);
        for (theline = line; fileline(f, line, at); ) ;
        theline = 0; p = 0;
        openends();
        emit(S_RETURN, 0, 0, 0, 0);
    }
    home = old; fclose(f); free(line); mark(at);
    compiling = 0;
    if (bad) {                          /* nothing is left of it */
        forgetfrom(top0);
        theline = macros; p = 0;
        error(bad);
    }
    theline = wasline; p = wasp;
    return first;
}

/* ---------------------------------------------------------------- calls */
static void freeargs(struct var *v) { struct var *w; for (; v; v = w) { w = v->next; freevalue(&v->v); free(v); } }

static void enter(struct sym *s, unsigned at, struct var *args, int argc)
{
    struct frame *f;

    if (level == FRAMES) { freeargs(args); error(E_NESTED); }
    hide(0);
    f = &frames[++level];
    f->name = s; f->ret = pc; f->line = line1; f->retry = 0; f->args = args; f->argc = argc; f->nseq = nseq;
    pc = at;
}


static void leaveframe(void)
{
    struct frame *f = &frames[level];

    leave();
    freeargs(f->args);
    pc = f->ret; line1 = f->line; nseq = f->nseq;
    if (f->retry) handling = 0;
    level--;
    hide(1);
}

static struct var *newarg(struct var **list)
{
    struct var *v = malloc(sizeof *v), **q;

    if (!v) error(E_MEMORY);
    v->next = 0; v->v.t = 'U'; v->v.len = v->v.dec = v->v.pad = 0;
    for (q = list; *q; q = &(*q)->next) ;
    *q = v;
    return v;
}
static struct var *making = 0;          /* arguments: they are nobody's while the next one is worked out */

static unsigned given = 0;              /* where it is, if it is a file */
void forgetunits(void) { if (!running && nunits) forgetfrom(units[0].from); }     /* a file has changed */

static unsigned loadfile(char *file)
{
    int k;

    for (k = 0; k < nunits; k++) if (!strcmp(units[k].name, file)) return units[k].main;
    k = nunits;
    first = compile(file);
    return units[k].main = first;
}

/* an argument of DO: a variable is given itself, so that it can be changed; of all else the value */
static void argument(int at)
{
    struct sym *s;
    struct var *v, *a;

    if ((code[at] == K_NAME || code[at] == K_VAR) && code[at + 3] == K_END) {
        s = symbolno(code[at + 1] << 8 | code[at + 2]);
        v = s->v;
        if (v && v->v.t != 'U' && !(code[at] == K_NAME && here && !v->local && fieldno(here, s) >= 0)) {
            ended = at + 4;
            a = newarg(&making); a->v.t = 'R'; a->v.u.v = v;
            return;
        }
    }
    run(at);
    if (sp->t == 'R') { v = newarg(&making); v->v.t = 'R'; v->v.u.v = sp->u.v; }
    else setvalue(&newarg(&making)->v, sp);
    sp--;
}

/* where the procedure is: 0 if there is none. It may be in SET PROCEDURE's file or have a file of its own */
unsigned find1(struct sym *s, int files)
{
    char f[NAME + 6], *q;

    if (s->proc) return s->proc;
    if (procfile && procunit < 0) {
        procunit = nunits;              /* (also if it does not work: once is enough) */
        compile(procfile);
        if (s->proc) return s->proc;
    }
    if (files) {
        for (q = f, strcpy(f, s->name); *q; q++) *q = tolower(*q & 255);
        strcpy(q, ".prg");
        if (exists(f)) { files = loadfile(f); if (!s->proc) s->proc = files; }
    }
    return s->proc;
}

void setprocedure(char *file)
{
    int k;

    if (procfile) { free(procfile); procfile = 0; }
    if (procunit >= 0 && procunit < nunits) {           /* its names go; its place only when all programs are done */
        unsigned a = units[procunit].from, b = procunit + 1 < nunits ? units[procunit + 1].from : ctop;
        for (k = 0; k < nsyms; k++) if (symbolno(k)->proc >= a && symbolno(k)->proc < b) symbolno(k)->proc = 0;
    }
    procunit = -1;
    if (!file) return;
    k = nunits;
    compile(file);
    if (!(procfile = malloc(strlen(file) + 1))) error(E_MEMORY);
    strcpy(procfile, file);
    procunit = k;
}

/* at the prompt: only SET PROCEDURE's file stays, if it was the first */
void forgetprograms(void)
{
    int k = procunit == 0 ? 1 : 0;

    if (running) return;
    if (nunits > k) forgetfrom(units[k].from);
    if (level) return;
    sweep();
}

/* a file's statements, now (SET FORMAT) */
void callfile(char *file)
{
    char *wasp = p, *wasline = theline;

    given = loadfile(file);
    p = wasp; theline = wasline;
    callf(symbol("FORMAT"), 0);
    sp--;
}

int dofile(void)
{
    char f[80], n[NAME + 1], *was, *q;
    struct sym *s;
    struct var *args;
    unsigned a = 0;
    int k = 0;

    skip(); was = p;
    freeargs(making); making = 0;
    if (name(n) && p - was <= NAME && (!*p || *p == ' ')) a = find1(symbol(n), 0);
    if (!a) {
        p = was; filename(f, ".prg");
        for (q = was = f; *q; q++) if (*q == '/') was = q + 1;
        for (; k < NAME && (isalnum(was[k] & 255) || was[k] == '_'); k++) n[k] = toupper(was[k] & 255);
        n[k] = 0;
        a = loadfile(f);
    }
    s = symbol(n);
    k = 0;
    if (word("WITH")) for (;;) {
        argument(expression()); k++;
        if (*p != ',') break;
        p++;
    }
    skip(); if (*p) wrong(E_PHRASE, p);
    args = making; making = 0;
    enter(s, a, args, k);
    return running && !prompting ? 1 : execute(level - 1);
}

int runprogram(char *file, int argc, char **argv)
{
    char n[NAME + 1];
    struct value v;
    struct var *args;
    unsigned a = loadfile(file);
    int k;

    for (k = 0; k < argc; k++) { v.t = 'C'; v.dec = 0; v.len = strlen(argv[k]) > LONGEST ? LONGEST : strlen(argv[k]); v.u.s = argv[k]; setvalue(&newarg(&making)->v, &v); }
    p = file; for (; strchr(p, '/'); p = strchr(p, '/') + 1) ;
    if (!name(n)) strcpy(n, "MAIN");
    args = making; making = 0;
    enter(symbol(n), a, args, argc);
    return execute(level - 1);
}

/* what is on the stack may be a variable's characters, or a field's, or codes: a function may change them */
static void safe(void)
{
    struct value *v;
    char *t;

    for (v = base + 1; v <= sp; v++)
        if (v->t == 'C' && !(v->u.s >= topfloor && v->u.s < top)) { t = room(v->len); memcpy(t, v->u.s, v->len); v->u.s = t; }
        else if (v->t == 'A') v->u.a->refs++;
}

void callf(struct sym *s, int n)
{
    unsigned a = given ? given : find1(s, 1), wat0 = wat, line0 = line1, now0 = now1;
    int k, wn0 = wn, st;
    struct var *args, *outer = making;
    struct value *v;
    char *scan, *wasp = p, *wasline = theline, *kept = 0;

    given = 0;
    if (!a) {                           /* one of ours, with fewer letters */
        k = findfunction(s->name, 0);
        if (k == F_NONE) error(E_FUNCTION);
        for (scan = fargs[k], st = 0; isupper(scan[st] & 255); st++) ;
        if (k == F_IIF || n < st || n > (int)strlen(scan)) error(E_COUNT);
        call(k, n);
        return;
    }
    if (deep()) error(E_MEMORY);
    if (!n && sp == stack + STACK - 1) error(E_NESTED);
    safe();
    making = 0;
    for (k = 0, v = sp - n + 1; k < n; k++, v++) {
        args = newarg(&making);
        if (v->t == 'R') args->v = *v; else setvalue(&args->v, v);
        if (v->t == 'A') v->u.a->refs--;
    }
    sp -= n;
    if (theline >= macros && theline < macros + LINE) kept = strcpy(room1(strlen(macros) + 1), macros);
    scan = scansave();
    args = making; making = 0;
    freevalue(&back); back.t = 'L'; back.len = back.dec = 0; back.u.l = 0;
    enter(s, a, args, n);
    st = execute(level - 1);
    line1 = line0; now1 = now0;
    if (st != 1) { pending = st; error(E_UNWIND); }
    scanback(scan); making = outer;
    if (kept) strcpy(macros, kept);
    p = wasp; theline = wasline;
    wat = wat0; wn = wn0;
    if (wn) farget(BLOCK(wat), OFFSET(wat), window, wn);
    for (v = base + 1; v <= sp; v++) if (v->t == 'A') v->u.a->refs--;
    *++sp = back;
    if (back.t == 'C') { sp->u.s = room(back.len); memcpy(sp->u.s, back.u.s, back.len); }
    else if (back.t == 'A') { nback = (nback + 1) & 3; freevalue(&backs[nback]); backs[nback] = back; back.t = 'U'; }
}

/* ---------------------------------------------------------------- statements */
static struct value *astext(char *s)
{
    struct value *v;

    theline = p = expand(s, macros, 0);
    v = run(expression());
    if (*p) wrong(E_PHRASE, p);
    return v;
}

static int arrive(int floor1)           /* 3: the rest is for those that called us */
{
    while (level > unwindto && level > floor1) leaveframe();
    if (unwindto <= floor1) return 3;
    if (unwindpc) { pc = unwindpc; nseq--; }
    return 1;
}

static int retry(int floor1)
{
    int k;
    unsigned a;

    for (k = level; k > floor1 && !frames[k].retry; k--) ;
    if (k <= floor1) error(E_NORETRY);
    a = frames[k].retry;
    while (level >= k) leaveframe();
    pc = a;
    return 1;
}

/* SUSPEND: the prompt, until RESUME; the program waits. The answer is as execute's */
static int suspend(int floor1)
{
    char *line;
    int k;
    byte was = prompting;

    if (deep()) error(E_MEMORY);
    if (!(line = malloc(LINE))) error(E_MEMORY);
    if (column > 0) newline();
    outs("Do suspended"); newline();
    prompting = 1;
    do k = prompt1(line); while (k == 1 || k > 5);      /* (one is enough) */
    prompting = was; free(line);
    return k == 5 ? 1 : k < 0 ? 0 : k == 3 ? arrive(floor1) : k == 4 ? retry(floor1) : k;
}

static int command2(char *t, int floor1)
{
    int k = command1(t);

    return k == 4 ? retry(floor1) : k == 6 ? suspend(floor1) : k == 5 ? (error(E_NOTSUSPENDED), 1) : k;
}

void staticvars(void) { if (!running || prompting) error(E_PHRASE); static1(now1); }

/* 1: go on */
static int step(int floor1)
{
    byte *w = fetch(pc);
    int small = w[3], at = w + HEAD - code, k, n;
    unsigned to = w[4] << 8 | w[5];
    char *t = (char *)w + HEAD;
    struct sym *s;
    struct value *v, x;
    struct var *q, *args;

    pc = now1 + (((unsigned)w[0] << 8 | w[1]) >> 1);
    line1 = w[6] << 8 | w[7];
    sp = base; top = topfloor; ncode = codefloor;
    if (rooms != roomfloor) forgetroom();
    theline = p = badat = 0;
    frames[level].area = current;
    checkbreak();
    if (gates && !--gates) { gates = 1; settle(); rest(1); }
    if (level < keying) keying = 0;
    if (onkey && !keying && waiting()) {                /* it stays there until the program reads it, and this statement comes when that is done */
        pc = now1; keying = level + 1;
        return command2(onkey, floor1);
    }
    if (w[2] == S_LET || w[2] == S_STEP || w[2] == S_FOR) { s = symbolno(w[HEAD] << 8 | w[HEAD + 1]); at += 2; }
    switch (w[2]) {
    case S_TEXT: return command2(t, floor1);
    case S_RAW:
        newline(); outs(expand(t, macros, 1));
        break;
    case S_LET: assign(s, run(at)); break;
    case S_LETA:
        s = symbolno(w[HEAD] << 8 | w[HEAD + 1]);
        run(at + 2); v = sp;
        run(ended);
        setvalue(element(&known(s)->v, v - small + 1, small), sp);
        break;
    case S_SHOW:
        for (n = small >> 1, k = 0; k < n; k++) { run(at); at = ended; }
        if (small & 1) newline();
        for (v = sp - n + 1; v <= sp; v++) { show(v); if (v < sp) out(" ", 1); }
        restmemo();
        break;
    case S_CALL: run(at); break;
    case S_IF:
        v = small ? astext(t) : run(at);
        if (v->t != 'L') error(E_NOTLOGICAL);
        if (!v->u.l) pc = to;
        break;
    case S_JUMP: pc = to; break;
    case S_STEP:
        if (small) run(at); else { ++sp; whole(sp, 1L); }
        q = known(s);
        x = q->v;
        plus(&x, sp, 0);
        setvalue(&q->v, &x);
        break;
    case S_FOR:
        v = run(at); n = 1;
        if (small) { run(ended); if (!NUMERIC(sp)) error(E_NOTNUMERIC); n = sp->t == 'N' ? sp->u.l < 0 ? -1 : 1 : sp->u.d < 0.0 ? -1 : 1; }
        k = order(&known(s)->v, v);
        if (n > 0 ? k > 0 : k < 0) pc = to;
        break;
    case S_DO:
        s = symbolno(w[HEAD] << 8 | w[HEAD + 1]); at += 2;
        freeargs(making); making = 0;
        to = find1(s, 1);
        if (!to) error(E_NOFILE);
        for (k = 0; k < small; k++) { argument(at); at = ended; }
        args = making; making = 0;
        enter(s, to, args, small);
        break;
    case S_RETURN:
        if (small & 1) { v = small & ASTEXT ? astext(t) : run(at); setvalue(&back, v); }
        if (small == 2 && level > 1) { unwindto = 1; unwindpc = 0; return arrive(floor1); }
        leaveframe();
        break;
    case S_PARAM: case S_DECLARE:
        for (n = small >> 1, k = 0; k < n; k++, at += 2) {
            s = symbolno(code[at] << 8 | code[at + 1]);
            if (w[2] == S_PARAM && (q = frames[level].args) != 0) { frames[level].args = q->next; parameter(s, q, small & 1); }
            else { q = bind(s, small & 1); freevalue(&q->v); }
        }
        break;
    case S_SKIP:
        needed();
        if (!small) nextrecord(here);
        else { run(at); if (!NUMERIC(sp)) error(E_NOTNUMERIC); truncate1(sp); skiprecords(needed(), sp->t == 'N' ? sp->u.l : 0L); }
        break;
    case S_GO: if (small) gobottom(needed()); else gotop(needed()); break;
    case S_APPEND: needed(); neterr = 0; soft = 1; appendblank(here); soft = 0; break;
    case S_REPLACE: replace1(at, small); break;
    case S_SEQUENCE:
        if (nseq == 12) error(E_NESTED);
        seqs[nseq].frame = level; seqs[nseq++].to = to;
        break;
    case S_ENDSEQUENCE: nseq--; break;
    case S_RECOVER: assign(symbolno(w[HEAD] << 8 | w[HEAD + 1]), &back); break;
    case S_BREAK:
        freevalue(&back); back.t = 'L'; back.len = back.dec = 0; back.u.l = 0;
        if (small) { v = small & ASTEXT ? astext(t) : run(at); setvalue(&back, v); }
        if (!nseq) error(E_NOSEQUENCE);
        unwindto = seqs[nseq - 1].frame; unwindpc = seqs[nseq - 1].to;
        return arrive(floor1);
    }
    return 1;
}

/* where it was: the line, if it was not said yet, and who called whom */
static void callers(void)
{
    int k;
    unsigned l;
    FILE *f;

    if (!theline) {
        for (k = nunits; k && units[k - 1].from > now1; k--) ;
        if (k && (f = fopen(units[k - 1].name, "r")) != 0) {
            for (l = line1; l && fgets(macros, LINE, f); ) l--;
            if (!l) { macros[strcspn(macros, "\r\n")] = 0; for (theline = macros; *theline == ' ' || *theline == '\t'; ) theline++; outs(theline); newline(); }
            fclose(f);
        }
    }
    for (l = line1, k = level; k; k--) {
        if (level > 10 && k == level - 5) outs("...");
        if (level > 10 && k <= level - 5 && k > 2) { if (k == level - 5) newline(); l = frames[k].line; continue; }
        sprintf(macros, "%s %s, line %u", k == level ? "In" : "Called from", frames[k].name->name, l); outs(macros); newline();
        l = frames[k].line;
    }
}

/* after an error: 1: go on, or what execute has to answer */
static int caught(int floor1)
{
    char *t;
    int k, k1;

    letgo(running + 1);
    if (failed == E_UNWIND) {
        k = pending; pending = 1;
        return k == 3 ? arrive(floor1) : k;
    }
    t = failed == E_BREAK ? onescape : onerror;
    k = soft; soft = 0;
    if (failed == E_INUSE && k) {       /* USE, APPEND BLANK: the program asks NETERR() */
        neterr = 1;
        if (!t) { tidy(frames[level].area); return 1; }
    }
    if (t && !handling && failed != E_NESTED) {
        lasterror = failed; handling = 1;
        tidy(frames[level].area);
        k = level;
        theline = p = t;
        switch (k1 = command1(t)) {
        case 0: case 2: return k1;
        case 4: handling = 0; pc = now1; return 1;
        case 5: error(E_NOTSUSPENDED);
        case 6: handling = 0; return suspend(floor1);
        }
        if (level > k) frames[level].retry = now1; else handling = 0;
        return 1;
    }
    lasterror = failed;
    report(); callers();
    tidy(frames[level].area);
    if (terminal1) {
        outs("Cancel, Ignore, or Suspend? (C, I, or S) ");
        do k = toupper(getkey()); while (k != 'C' && k != 'I' && k != 'S' && k > 0);
        newline();
        if (k == 'I') return 1;
        if (k == 'S') return suspend(floor1);
    }
    return 2;
}

/* until the call that is on top is done: 1, or 0: QUIT, 2: cancelled, 3: away to someone further up */
int execute(int floor1)
{
    jmp_buf now, *old = home;
    struct value *sp0 = sp, *base0 = base;
    char *topfloor0 = topfloor;
    struct room *roomfloor0 = roomfloor;
    int codefloor0 = codefloor, st = 1;
    byte prompting0 = prompting;

    base = sp; topfloor = top; codefloor = mark(-1); roomfloor = rooms;
    running++; prompting = 0;
    home = &now;
    if (setjmp(now)) st = caught(floor1); else st = 1;
    while (st == 1 && level > floor1) st = step(floor1);
    while (level > floor1) leaveframe();
    forgetroom();
    base = base0; topfloor = topfloor0; codefloor = codefloor0; roomfloor = roomfloor0;
    sp = sp0; prompting = prompting0;
    home = old;
    if (!--running) handling = keying = 0;
    return st;
}

void onwhat(void)
{
    char **t, *s = 0;

    if (word("ERROR")) t = &onerror; else if (word("ESCAPE")) t = &onescape; else if (word("KEY")) t = &onkey; else { wrong(E_PHRASE, p); return; }
    skip();
    if (*p) { if (!(s = malloc(strlen(p) + 1))) error(E_MEMORY); strcpy(s, p); }
    if (*t) free(*t);                   /* (not before: p may be in it) */
    *t = s;
}

int progfunction(int f, struct value *a, int n)
{
    char *s;

    switch (f) {
    case F_ERROR: whole(a, (i32)errornumber(lasterror)); break;
    case F_LINENO: case F_PROCLINE: whole(a, level ? (i32)line1 : 0L); break;
    case F_PCOUNT: whole(a, level ? (i32)frames[level].argc : 0L); break;
    case F_MESSAGE: s = errortext(lasterror); result(s, strlen(s)); break;
    case F_PROCNAME: case F_PROGRAM: s = level ? frames[level].name->name : ""; result(s, strlen(s)); break;
    default: return 0;
    }
    return 1;
}
