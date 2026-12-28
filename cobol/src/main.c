/* cob1 [-free | -fixed] [-Ifolder] [-called | -with=other.cob ...] prog.cob prog.p
 * cob1 -fd table.dbf
 * -called: nothing begins in this file, others CALL its programs. -with: those that the first file can CALL */
#include "cob.h"
#define WITH 40

static void put4(long v) { putc((int)(v >> 24), out); putc((int)(v >> 16), out); putc((int)(v >> 8), out); putc((int)v, out); }

/* what is before DATA DIVISION */
void divisions(void)
{
    int t;

    do {                                /* (what somebody writes behind AUTHOR and so on can have these words, too) */
        skipto(W_ENVIRONMENT, W_DATA, W_PROCEDURE, W_SPECIAL_NAMES);
        t = tok;
        if (t == W_ENVIRONMENT || t == W_DATA) next();
    } while (tok != t && tok != W_DIVISION && tok != T_END);
    if (tok != t) next();
    if (t == W_DATA) { want('.', "a period is missing"); return; }
    if (t == W_ENVIRONMENT || t == W_SPECIAL_NAMES) {
        if (t == W_ENVIRONMENT) want('.', "a period is missing");
        for (;;) {
            if (tok == W_CONFIGURATION) { next(); want(W_SECTION, "SECTION is missing"); want('.', "a period is missing"); }
            else if (tok == W_SOURCE_COMPUTER || tok == W_OBJECT_COMPUTER) {
                next(); want('.', "a period is missing");
                if (tok != T_NAME) continue;
                while (tok != '.' && tok != T_END) { if (strcmp(tbuf, "DEBUGGING") == 0) debugging = 1; if (strcmp(tbuf, "SEQUENCE") == 0) collating(); else next(); }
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
    int form = 0, k, called = 0, nwith = 0;
    char *with[WITH];
    char *dir = 0;

    for (k = 1; k < argc && argv[k][0] == '-'; k++) {
        if (strcmp(argv[k], "-free") == 0) form = 2;
        else if (strcmp(argv[k], "-fixed") == 0) form = 1;
        else if (argv[k][1] == 'I') dir = argv[k] + 2;
        else if (strcmp(argv[k], "-called") == 0) called = 1;
        else if (strncmp(argv[k], "-with=", 6) == 0 && nwith < WITH) with[nwith++] = argv[k] + 6;
        else break;
    }
    if (argc == 3 && strcmp(argv[1], "-fd") == 0) return describetable(argv[2]);
    if (argc - k != 2) { fprintf(stderr, "Usage: cob1 [-free | -fixed] [-Ifolder] [-called | -with=other.cob ...] prog.cob prog.p\n"); return 1; }
    source(argv[k], form, dir);
    out = fopen(argv[k + 1], "wb");
    if (!out) { fprintf(stderr, "cobol: cannot write %s\n", argv[k + 1]); return 1; }
    fwrite("ccP1", 1, 4, out);
    put4(0x7fffffffL);
    if (setjmp(again)) return 1;                /* (before the data: no way to go on) */
    next();
    programs(argv[k], called, with, nwith);
    if (tok != T_END) return 1;                 /* an error, and no way to go on */
    putc(O_end, out);
    put4(names1);
    if (fclose(out)) { fprintf(stderr, "cobol: cannot write %s\n", argv[k + 1]); return 1; }
    if (errors) { fprintf(stderr, "%d error%s\n", errors, errors == 1 ? "" : "s"); return 1; }
    return 0;
}
