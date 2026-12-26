/* words file ...: counts lines, words and characters */
#include <stdio.h>
#include <ctype.h>

struct count { long lines, words, chars; };

static void show(struct count *c, char *name)
{
    printf("%7ld %7ld %7ld  %s\n", c->lines, c->words, c->chars, name);
}

static struct count count(FILE *f)
{
    struct count n = { 0, 0, 0 };
    int c, in = 0;

    while ((c = getc(f)) != EOF) {
        n.chars++;
        if (c == '\n') n.lines++;
        if (isspace(c)) in = 0;
        else if (!in) { in = 1; n.words++; }
    }
    return n;
}

int main(int argc, char **argv)
{
    struct count n, all = { 0, 0, 0 };
    FILE *f;
    int k;

    if (argc < 2) { n = count(stdin); show(&n, ""); return 0; }
    for (k = 1; k < argc; k++) {
        f = fopen(argv[k], "r");
        if (!f) { fprintf(stderr, "words: cannot open %s\n", argv[k]); continue; }
        n = count(f);
        fclose(f);
        show(&n, argv[k]);
        all.lines += n.lines; all.words += n.words; all.chars += n.chars;
    }
    if (argc > 2) show(&all, "in all");
    return 0;
}
