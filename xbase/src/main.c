/* xbase [program]: runs that; without one, the prompt */
#include "xb.h"

void typed(void) { column = -1; }

int main(int argc, char **argv)
{
    char line[LINE], file[80];
    jmp_buf here;
    int k;

    initos();
    if (argc > 1) {
        home = &here; theline = 0;
        if (setjmp(here)) { report(); return 1; }
        theline = 0; p = argv[1]; filename(file, ".prg");
        k = runfile(file);
        if (column > 0) newline();
        return k == 2;
    }
    prompting = 1;
    outs("xBase 0.1 for NitrOS-9. QUIT ends it."); newline();
    do {
        if (column > 0) newline();
        outs(". ");
        k = getline1(line, LINE);
        typed();
        if (k == -2) k = 1;
        else if (k >= 0) k = command(line);
    } while (k > 0);
    if (column > 0) newline();
    return 0;
}
