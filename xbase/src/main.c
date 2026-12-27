/* xbase [program]: runs that; without one, the prompt */
#include "xb.h"
#include "table.h"
#include "prog.h"
#include "screen.h"
#include "text.h"

void typed(void) { column = -1; }

int main(int argc, char **argv)
{
    char line[LINE], file[80];
    jmp_buf now;
    int k;

    initos(); initscreen(); initdisk();
    if (argc > 1) {
        home = &now; theline = 0;
        if (setjmp(now)) { report(); cooked(); return 1; }
        theline = 0; p = argv[1]; filename(file, ".prg");
        k = runprogram(file, argc - 2, argv + 2);
        home = &now;
        if (setjmp(now)) { report(); cooked(); return 1; }
        theline = 0; closeall();
        if (column > 0) newline();
        closeothers(); cooked();
        return k == 2;
    }
    prompting = 1;
    outs("xBase 0.1 for NitrOS-9. QUIT ends it."); newline();
    do {
        if (column > 0) newline();
        outs(". ");
        k = getline1(line, LINE);
        typed(); if (k > 0) echoed(line);
        if (k == -2) k = 1;
        else if (k >= 0) k = command(line);
    } while (k > 0);
    home = &now;
    if (setjmp(now)) report(); else { theline = 0; closeall(); closeothers(); }
    if (column > 0) newline();
    cooked();
    return 0;
}
