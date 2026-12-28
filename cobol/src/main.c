/* cob1 [-free | -fixed] [-Ifolder] prog.cob prog.p
 * cob1 -fd table.dbf */
#include "cob.h"

static void put4(long v) { putc((int)(v >> 24), out); putc((int)(v >> 16), out); putc((int)(v >> 8), out); putc((int)v, out); }

static unsigned aname(void)
{
    unsigned n;

    have(W_IS);
    if (tok != T_NAME) error("a name is missing", tbuf);
    n = keep(tbuf, tlen);
    next();
    return n;
}

static void special(void)
{
    next(); want('.', "a period is missing");
    while (tok != W_DATA && tok != W_PROCEDURE && tok != W_INPUT_OUTPUT && tok != T_END) {
        if (is("CRT")) { next(); want(W_STATUS, "STATUS is missing"); crtname = aname(); }
        else if (is("C01") || is("FORMFEED")) { next(); pagename = aname(); }
        else if (is("CURSOR")) { next(); cursorname = aname(); }
        else if (!have('.')) fatal("this is not known yet in SPECIAL-NAMES", tbuf);
    }
}

/* what is before DATA DIVISION */
static void divisions(void)
{
    skipto(W_ENVIRONMENT, W_DATA, W_PROCEDURE, W_SPECIAL_NAMES);
    if (tok == W_ENVIRONMENT) {
        next(); want(W_DIVISION, "DIVISION is missing"); want('.', "a period is missing");
        for (;;) {
            if (tok == W_CONFIGURATION) { next(); want(W_SECTION, "SECTION is missing"); want('.', "a period is missing"); }
            else if (tok == W_SOURCE_COMPUTER || tok == W_OBJECT_COMPUTER) {
                next(); want('.', "a period is missing");
                if (tok != T_NAME) continue;
                while (tok != '.' && tok != T_END) { if (strcmp(tbuf, "DEBUGGING") == 0) debugging = 1; next(); }
                next();
            } else if (tok == W_SPECIAL_NAMES) { special(); }
            else if (tok == W_INPUT_OUTPUT) inputoutput();
            else break;
        }
    }
    if (tok == W_DATA) { next(); want(W_DIVISION, "DIVISION is missing"); want('.', "a period is missing"); }
}

int main(int argc, char *argv[])
{
    int form = 0, k;
    char *dir = 0;

    for (k = 1; k < argc && argv[k][0] == '-'; k++) {
        if (strcmp(argv[k], "-free") == 0) form = 2;
        else if (strcmp(argv[k], "-fixed") == 0) form = 1;
        else if (argv[k][1] == 'I') dir = argv[k] + 2;
        else break;
    }
    if (argc == 3 && strcmp(argv[1], "-fd") == 0) return describetable(argv[2]);
    if (argc - k != 2) { fprintf(stderr, "Usage: cob1 [-free | -fixed] [-Ifolder] prog.cob prog.p\n"); return 1; }
    source(argv[k], form, dir);
    out = fopen(argv[k + 1], "wb");
    if (!out) { fprintf(stderr, "cobol: cannot write %s\n", argv[k + 1]); return 1; }
    fwrite("ccP1", 1, 4, out);
    put4(0x7fffffffL);
    if (setjmp(again)) return 1;                /* (before the data: no way to go on) */
    next();
    divisions();
    storage = ++things;
    datadivision();
    if (setjmp(again)) return 1;
    initial();
    procedures();
    if (setjmp(again)) return 1;
    putc(O_end, out);
    put4(names1);
    if (fclose(out)) { fprintf(stderr, "cobol: cannot write %s\n", argv[k + 1]); return 1; }
    if (errors) { fprintf(stderr, "%d error%s\n", errors, errors == 1 ? "" : "s"); return 1; }
    return 0;
}
