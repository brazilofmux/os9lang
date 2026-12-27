/* islisp [file ...]: runs the files; without any, the prompt */
#include "lisp.h"
#include <setjmp.h>

jmp_buf top;
#ifndef OS9
char *cstack;
#endif
void forget(void);

static char **line;
val p_line(int n)                       /* the arguments behind those of ours */
{
    val v = NIL;
    int k;

    for (k = 0; line[k]; k++) ;
    while (k) { k--; v = cons(string(line[k], strlen(line[k])), v); }
    return v;
}

static void init(int step)
{
    initread(step); initprims(step); initobjects(step); initcompile(step); initnumbers(step); initseq(step); initstreams(step);
}

/* what there is before any program: from the image; without one it is made now */
static int begin(char *image)
{
    static char *why[] = { "is broken", "was made by another islisp", "is too large for this computer" };
    FILE *f;
    int k;

    init(0); roots(&startup, 1); roots(&symbols, 1);
    f = image ? fopen(image, "r") : beside("islisp.img");
    if (f) {
        k = loadimage(f);
        fclose(f);
        if (k) { fprintf(stderr, "islisp: the image %s %s\n", image ? image : "islisp.img", why[k - 1]); return 0; }
    } else if (image) { fprintf(stderr, "islisp: cannot open %s\n", image); return 0; }
    else { firstcells(); init(1); }
    init(2);
    return 1;
}

/* islisp [-i image] [file ...] */
byte prompting = 0;
int main(int argc, char **argv)
{
    int k, bad = 0;
    char *image = 0;
    FILE *f;
#ifndef OS9
    cstack = (char *)(((size_t)&argv | 15) + 1);
#endif

    if (argc > 2 && !strcmp(argv[1], "-i")) { image = argv[2]; argv += 2; argc -= 2; }
    prompting = argc < 2;
    line = argv + argc;
    initmachine();
    initcells();
    if (!begin(image)) { freeblocks(); return 1; }
    if (startup != NIL) { line = argv + 1; prompting = 0; }
    if (setjmp(top)) {                  /* after an error */
        for (; in; in = in->old) if (in->f && in->f != stdin) fclose(in->f);
        if (!prompting) { freeblocks(); return 1; }
    }
    g.sp = stack + STACK; g.u = 0; g.blk = 0; g.marks = 0;
    forget();
    if (startup != NIL) { now.urgent = 0; apply(startup, 0); }
    else if (prompting) load(stdin, 1);
    else for (k = 1; k < argc; k++) {
        f = fopen(argv[k], "r");
        if (!f) { fprintf(stderr, "islisp: cannot open %s\n", argv[k]); bad = 1; break; }
        load(f, 0);
        fclose(f);
    }
    outend();
    freeblocks();
    return bad;
}
