/* Programs: more than one in a file, one in another; CALL and CANCEL. What ../lib/prog.c does with it */
#include "cob.h"

#define PROGRAMS 60
#define DEEP 8
static struct { unsigned name; int thing; } done[PROGRAMS + 1];       /* all of this file, from 1 on; thing: the number of its struct prog */
static int ndone = 0;
static int around[DEEP + 1], level;     /* those that we are in */
static int flags;                       /* 1: INITIAL */

#define ARGS 40
static int usings[ARGS];                /* PROCEDURE DIVISION USING: these items */
static int nusing = 0;
static int area = 0;                    /* where BY CONTENT copies to, 0: not needed */
static unsigned largest;                /* and how much of it */

#define ASKED 40
static struct { unsigned name; int line; } asked[ASKED];        /* programs that must be in this file */
static int nasked = 0, others;          /* others: it can also be in another file */

static void capitals(char *s) { for (; *s; s++) *s = toupper(*s & 255); }

static void programid(void)
{
    int k;
    char s[256];

    if (tok == W_IDENTIFICATION || tok == W_ID) next();
    if (have(W_DIVISION)) want('.', "a period is missing");
    if (ndone == PROGRAMS) fatal("there are too many programs in this file", 0);
    flags = 0;
    k = ++ndone;
    done[k].name = keep("", 0); done[k].thing = ++things;
    around[level] = k;
    if (tok != W_PROGRAM_ID) return;
    next(); have('.');
    if (tok == T_END || tok == '.') error("the name of the program is missing", 0);
    if (tlen > 60) error("this name is too long", tbuf);
    strcpy(s, tbuf); capitals(s);
    done[k].name = keep(s, strlen(s));
    next();
    have(W_IS);
    for (;; next()) if (tok == W_INITIAL) flags |= 1; else if (is("RECURSIVE")) error("a program cannot call itself", 0); else if (!is("COMMON") && tok != W_PROGRAM) break;
}

/* USING ... RETURNING ... behind PROCEDURE DIVISION */
void using(void)
{
    int k, ret = 0;

    nusing = 0;
    while (tok == W_USING || tok == W_RETURNING) {
        ret = tok == W_RETURNING;
        next();
        do {
            if (have(W_BY) && !is("REFERENCE") && !is("VALUE") && tok != W_VALUE) error("REFERENCE is missing", tbuf);
            if (tok == W_VALUE) error("BY VALUE is not known", 0);
            if (is("REFERENCE")) next();
            if (tok != T_NAME) error("the name of an item is missing", tbuf);
            k = finditem();
            if (!item(k)->base || item(k)->parent) error("this must be an item of level 01 or 77 in LINKAGE SECTION", 0);
            if (nusing == ARGS) error("there are too many items", 0);
            usings[nusing++] = k;
        } while (!ret && tok != '.' && tok != W_RETURNING);
    }
}

/* struct prog, when all of it is compiled */
static void block(int begin, int table, int files)
{
    int k = around[level], setup = 0, u = 0, j;
    char s[256];
    unsigned name;

    if (needslinks()) {
        beginproc(setup = ++things, "setup");
        setlinks();
        op1(O_con, 0); op0(O_retf);
        endproc();
    }
    putc(O_bss, out); putc(linkage >> 8, out); putc(linkage, out); putc(0, out); putc(2 * nlinks + 2, out);
    if (nlinks > 126) fatal("there are too many items that come from elsewhere", 0);
    if (area) { putc(O_bss, out); putc(area >> 8, out); putc(area, out); putc(largest >> 8, out); putc(largest, out); }
    j = fetch(done[k].name, s);
    name = textdata(s, j ? j : 1);
    if (nusing) {
        begindata(u = ++things);
        for (j = 0; j < nusing; j++) { dataword(item(usings[j])->base - 1); dataword(item(usings[j])->size); }
        enddata();
    }
    begindata(done[k].thing);
    if (k > 1) dataaddress(done[k - 1].thing, 0); else dataword(0);
    datablock(name); dataword(fetch(done[k].name, s));
    if (level) dataaddress(done[around[level - 1]].thing, 0); else dataword(0);
    dataaddress(storage, 0); dataaddress(beginning, 0); dataaddress(table, 0); dataword(begin);
    if (setup) datafunction(setup); else dataword(0);
    dataaddress(linkage, 0);
    if (u) dataaddress(u, 0); else dataword(0);
    dataword(nusing);
    if (files) dataaddress(files, 0); else dataword(0);
    databyte(flags | (pointis == ',' ? 2 : 0) | (usesrc() ? 4 : 0)); databyte(0);
    enddata();
    area = nusing = 0; largest = 0;
}

/* the name of a file without its folder and what is behind the period: other files know its programs by that */
static char *fname(char *path)
{
    static char s[70];
    char *p = strrchr(path, '/');

    strcpy(s, "f:");
    strncat(s, p ? p + 1 : path, 60);
    p = strrchr(s, '.');
    if (p) *p = 0;
    capitals(s + 2);
    return s;
}

static void public(int kind, int thing, char *name) { putc(O_pub, out); putc(kind, out); putc(thing >> 8, out); putc(thing, out); fputs(name, out); putc(0, out); }

/* called: the program does not begin here. with: the other files */
void programs(char *file, int called, char **with, int nwith)
{
    int k, j, begin, table, list, known;
    char s[256], t[256];

    others = called || nwith;
    level = 0;
    for (;;) {
        newdata(level); newfiles();
        if (!level) newspecial();
        programid();
        divisions();
        storage = ++things; linkage = ++things;
        datadivision();
        if (setjmp(again)) return;
        initial();
        begin = procedures(&table);
        if (setjmp(again)) return;
        writereports();
        list = writefiles();
        if (setjmp(again)) return;
        block(begin, table, list);
        while (tok == W_PROGRAM) {              /* END PROGRAM name. */
            next();
            strcpy(s, tbuf); capitals(s);
            fetch(done[around[level]].name, t);
            if (strcmp(s, t)) warn("this is not the program that ends here", s);
            next(); have('.');
            level--;
            if (tok == T_END) break;
            if (level >= 0 && have(W_END)) { if (tok != W_PROGRAM) error("PROGRAM is missing", tbuf); continue; }
            break;
        }
        if (tok == T_END) break;
        if (tok != W_IDENTIFICATION && tok != W_ID && tok != W_DIVISION) error("something is behind the program's end", tbuf);
        if (++level == DEEP) fatal("too many programs in programs", 0);
    }
    for (k = 0; k < nasked; k++) {
        fetch(asked[k].name, s);
        for (j = 1; j <= ndone; j++) { fetch(done[j].name, t); if (strcmp(s, t) == 0) break; }
        errorline = asked[k].line;
        if (j > ndone) warn("there is no program of this name", s);
    }
    errorline = 0;
    known = 0;
    if (!called) {
        for (k = 0; k < nwith; k++) extvar(fname(with[k]));
        begindata(known = ++things);
        dataaddress(done[ndone].thing, 0);
        for (k = 0; k < nwith; k++) dataaddress(extvar(fname(with[k])), 0);
        dataword(0);
        enddata();
    }
    finish();
    if (known) { public('G', known, "cb_known"); public('G', done[1].thing, "cb_first"); }
    else public('G', done[ndone].thing, fname(file));
}

/* ---- the statements */
void callprogram(void)
{
    struct opnd *name, *o[ARGS];
    uchar how[ARGS];                    /* 0: its address, 1: that of a copy, 2: OMITTED */
    int n = 0, now = 0, k, has;
    unsigned at = 0;
    char s[256];

    next();
    name = operand();
    if (name->kind != K_STR && name->kind != K_ITEM) error("the name of a program is missing", 0);
    if (name->type >= F_DISP) error("this must be a text", 0);
    if (have(W_USING)) for (;;) {
        if (have(W_BY) && !is("REFERENCE") && !is("CONTENT") && tok != W_VALUE) error("REFERENCE or CONTENT is missing", tbuf);
        if (tok == W_VALUE) error("BY VALUE is not known", 0);
        if (is("REFERENCE")) { next(); now = 0; continue; }
        if (is("CONTENT")) { next(); now = 1; continue; }
        if (!is("OMITTED") && !isoperand()) break;
        if (n >= ARGS - 1) error("there are too many fields", 0);
        if (is("OMITTED")) { next(); how[n++] = 2; continue; }
        o[n] = operand();
        how[n] = now;
        if (o[n]->kind == K_FUNC || o[n]->kind == K_FIG) error("this cannot be given to a program", 0);
        if (o[n]->kind != K_ITEM) { how[n] = 1; o[n] = astext(o[n]); }
        n++;
    }
    if (tok == W_RETURNING || tok == W_GIVING) { next(); o[n] = receiver(); how[n++] = 0; }
    has = tok == W_ON || tok == W_OVERFLOW || is("EXCEPTION") || notphrase(W_OVERFLOW, "EXCEPTION", 0);
    if (name->kind == K_STR && !has && !others) {
        memcpy(s, name->text, name->size); s[name->size] = 0; capitals(s);
        if (nasked < ASKED) { asked[nasked].name = keep(s, strlen(s)); asked[nasked++].line = line; }
    }
    for (k = n - 1; k >= 0; k--) {
        if (how[k] == 2) op1(O_con, 0);
        else if (how[k]) {
            if (!area) area = ++things;
            opg(O_lag, area, at);
            at += o[k]->dyn ? o[k]->most : o[k]->size;
            sized(o[k]);
            call("cb_copy", 3, 1);
        } else address(o[k]);
    }
    if (at > largest) largest = at;
    op1(O_con, n); op1(O_con, has); sized(name);
    call("cb_call", 4 + n, 1);
    onphrase(W_OVERFLOW, "EXCEPTION");
    have(W_END_CALL);
}

void cancel(void)
{
    struct opnd *o;

    next();
    do {
        o = operand();
        if (o->kind == K_NUM || o->type >= F_DISP) error("this must be a text", 0);
        sized(o); call("cb_cancel", 2, 0);
    } while (isoperand());
}
