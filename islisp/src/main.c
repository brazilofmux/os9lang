/* islisp [file ...]: runs the files; without any, the prompt */
#include "lisp.h"
#include <setjmp.h>

jmp_buf top;
#ifndef OS9
char *cstack;
#endif
void initread(void);
void forget(void);

int main(int argc, char **argv)
{
    int k, prompt = argc < 2;
    FILE *f;
#ifndef OS9
    cstack = (char *)(((size_t)&argv | 15) + 1);
#endif

    initmachine();
    initcells();
    initread();
    initprims();
    initobjects();
    initcompile();
    initnumbers();
    initstreams();
    if (setjmp(top)) {                  /* after an error */
        for (; in; in = in->old) if (in->f && in->f != stdin) fclose(in->f);
        if (!prompt) { freeblocks(); return 1; }
    }
    g.sp = stack + STACK; g.u = 0; g.blk = 0; g.marks = 0;
    forget();
    if (prompt) load(stdin, 1);
    else for (k = 1; k < argc; k++) {
        f = fopen(argv[k], "r");
        if (!f) { fprintf(stderr, "islisp: cannot open %s\n", argv[k]); return 1; }
        load(f, 0);
        fclose(f);
    }
    outend();
    freeblocks();
    return 0;
}
