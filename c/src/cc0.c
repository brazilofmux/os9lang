/* c89 [-c] [-n] [-f list] [-Ifolder] [-Dname=text] [-p list] file.c file.o ... [-o prog]
 *
 * It runs c1 and c2 for each file.c, then c3 with all, and deletes what was only between them. With -c
 * the file.o stay and nothing is linked. With -n c2n takes c2's place, and makes native code; with -f, only of
 * the functions that the list names. The library and the headers are in the folder CC of /dd, /d0 or /d1.
 *
 * c89 [-n] [-p list] prog.pas [-o prog] compiles a Pascal program: p7n (../../pascal) takes c1's place, CC/p7lib clib's.
 * pc prog is the same as c89 -n prog.pas; the command pc gives us -pc before the rest.
 * cobol prog compiles a COBOL program in the same way: cob1 (../../cobol) and CC/coblib. The command gives us -cobol.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <os9.h>

#define FILES 20
#define LINE 126                /* what crun keeps of a command line */
#define MEMORY 160              /* in pages, for each of the three */
#define MORE 192                /* and for a long function: slower, as one page of the program less is there at a time */

static char *files[FILES];
static int nfiles = 0;
static char *prog = 0, *list = 0, *names = 0, *options[FILES];
static int noptions = 0;
static int only = 0, native = 0;        /* -c, -n */
static char folder[16], line[LINE + 2];
static int pascal = 0, cobol = 0;       /* only one file, and what it is */
static char *me = "c89";                /* or pc, or cobol */
static char *first = "@c1";             /* what reads the language */
static char *library = "/clib";

static void add(char *a, char *b)
{
    if (strlen(line) + strlen(a) + strlen(b) + 1 > LINE) { fprintf(stderr, "%s: the command line for one part is too long\n", me); exit(1); }
    if (*line) strcat(line, " ");
    strcat(line, a);
    strcat(line, b);
}

/* file name with its ending changed */
static char *with(char *name, int ending)
{
    char *s = malloc(strlen(name) + 1);

    strcpy(s, name);
    strrchr(s, '.')[1] = ending;
    strrchr(s, '.')[2] = 0;
    return s;
}

static int ends(char *name, char *with)
{
    int n = strlen(name), m = strlen(with);

    return n > m && strcmp(name + n - m, with) == 0;
}

/* crun with the command line: what it ends with */
static int run(int memory)
{
    struct registers r;
    int id;

    strcat(line, "\n");
    fflush(stdout);
    r.rg_a = 0x11; r.rg_b = memory; r.rg_x = (unsigned)"crun\n"; r.rg_y = strlen(line); r.rg_u = (unsigned)line;
    if (_os9(F_FORK, &r) < 0) { fprintf(stderr, "%s: cannot start crun, error %d\n", me, r.rg_b); return 1; }
    id = r.rg_a;
    do if (_os9(F_WAIT, &r) < 0) return 1; while (r.rg_a != id);
    *line = 0;
    return r.rg_b;
}

static void translator(char *option, char *p, char *o)
{
    add(native ? "@c2n" : "@c2", "");
    if (*option) add(option, "");
#ifdef M6809
    if (native) add("-9", "");              /* without the 6309's instructions */
#endif
    if (names) add("-f ", names);
    add(p, ""); add(o, "");
}

static void find(void)
{
    static char *places[] = { "/dd/CC", "/d0/CC", "/d1/CC" };
    FILE *f;
    int k;

    for (k = 0; k < 3; k++) {
        strcpy(line, places[k]);
        strcat(line, library);
        f = fopen(line, "r");
        if (!f) continue;
        fclose(f);
        strcpy(folder, places[k]);
        *line = 0;
        return;
    }
    fprintf(stderr, "%s: there is no CC%s on /dd, /d0 or /d1\n", me, library);
    exit(1);
}

static void usage(void)
{
    if (cobol) fputs("Usage: cobol [-c] [-free] [-fixed] [-Ifolder] [-p list] prog [other ...] [-o name]     compiles prog.cob into prog, for crun;\n"
        "            other.cob or other.o: programs that it CALLs. -c: makes only the .o of such ones\n"
        "       cobol -fd table.dbf [>file.cpy]     writes the FD and the record of a table\n", stderr);
    else if (*me == 'p') fputs("Usage: pc [-c] [-f list] [-p list] prog [-o name]     compiles prog.pas into prog, for crun\n", stderr);
    else fputs("Usage: c89 [-c] [-g] [-n] [-f list] [-Ifolder] [-Dname=text] [-p list] file.c file.o ... [-o prog]\n"
          "       c89 [-c] [-n] [-f list] [-p list] prog.pas [-o prog]\n", stderr);
    exit(1);
}

/* pc's program: name or name.pas, also in capitals; cobol's in the same way, or name.cbl */
static char *source(char *name)
{
    int n = strlen(name);
    char *s = malloc(n + 5), *p;

    strcpy(s, name);
    p = s + n - 4;
    if (cobol) return (n > 4 && *p == '.') || ends(s, ".o") ? s : strcat(s, ".cob");
    if (n > 4 && p[0] == '.' && (p[1] & 0xdf) == 'P' && (p[2] & 0xdf) == 'A' && (p[3] & 0xdf) == 'S') *p = 0;
    return strcat(s, ".pas");
}

int main(int argc, char *argv[])
{
    int k, j, bad = 0;
    char *a, *o, *p, *table = 0;

    if (argc > 1 && strcmp(argv[1], "-pc") == 0) { me = "pc"; pascal = native = 1; library = "/p7lib"; first = "@p7n"; }
    if (argc > 1 && strcmp(argv[1], "-cobol") == 0) { me = "cobol"; pascal = native = cobol = 1; library = "/coblib"; first = "@cob1"; }
    for (k = 1 + pascal; k < argc; k++) {
        a = argv[k];
        if (strcmp(a, "-c") == 0) only = 1;
        else if (strcmp(a, "-g") == 0 && noptions < FILES) options[noptions++] = a;
        else if (strcmp(a, "-n") == 0) native = 1;
        else if (strcmp(a, "-f") == 0 && k + 1 < argc) { native = 1; names = argv[++k]; }
        else if (strcmp(a, "-o") == 0 && k + 1 < argc) prog = argv[++k];
        else if (strcmp(a, "-p") == 0 && k + 1 < argc) list = argv[++k];
        else if (a[0] == '-' && (a[1] == 'I' || a[1] == 'D') && noptions < FILES) options[noptions++] = a;
        else if (cobol && (strcmp(a, "-free") == 0 || strcmp(a, "-fixed") == 0) && noptions < FILES) options[noptions++] = a;
        else if (cobol && strcmp(a, "-fd") == 0 && k + 1 < argc) table = argv[++k];
        else if (*me != 'c' || cobol) { if (*a == '-' || (nfiles && !cobol) || nfiles == FILES) usage(); files[nfiles++] = source(a); }
        else if ((ends(a, ".c") || ends(a, ".o")) && nfiles < FILES) files[nfiles++] = a;
        else if (ends(a, ".pas") && !nfiles) { files[nfiles++] = a; pascal = 1; library = "/p7lib"; first = "@p7n"; }
        else usage();
    }
    if (table) {                                /* cobol -fd: cob1 does all of it */
        find();
        add(first, " -fd"); add(table, "");
        return run(MEMORY);
    }
    if (!nfiles || (pascal && !cobol && (nfiles > 1 || noptions)) || (cobol && ends(*files, ".o"))) usage();       /* a Pascal program is one file */
    if (!prog) {
        prog = with(files[0], 0);
        prog[strlen(prog) - 1] = 0;             /* the . too */
    }
    find();
    if (pascal) for (k = 0; k < nfiles; k++) {  /* p7n or cob1 would only say that it cannot open a file */
        FILE *f = fopen(files[k], "r");

        if (!f) { fprintf(stderr, "%s: cannot open %s\n", me, files[k]); return 1; }
        fclose(f);
    }
    for (k = 0; k < nfiles && !bad; k++) {
        if (ends(files[k], ".o")) continue;
        if (nfiles > 1) printf("%s\n", files[k]);
        p = with(files[k], 'p');
        o = with(files[k], 'o');
        add(first, "");
        for (j = 0; j < noptions; j++) add(options[j], "");
        if (!pascal) add("-I", folder);
        if (cobol && (k || only)) add("-called", "");         /* the first one begins, and must know the others */
        else if (cobol) for (j = 1; j < nfiles; j++) add("-with=", files[j]);
        add(files[k], ""); add(p, "");
        bad = run(MEMORY);
        if (!bad) {
            translator("-r", p, o);
            bad = run(MEMORY);
            if (bad == 3) { translator("", p, o); bad = run(MORE); }        /* a function was too long */
            if (bad) remove(o);
        }
        remove(p);
        free(p);
        free(o);
    }
    if (!bad && !only) {
        add("@c3", "");
        if (list) add("-p ", list);
        for (j = 0; j < nfiles; j++) {
            o = with(files[j], 'o');
            add(o, "");
            free(o);
        }
        add(folder, library); add(prog, "");
        bad = run(MEMORY);
        if (bad) remove(prog);
    }
    if (!only) for (j = 0; j < k; j++) if (!ends(files[j], ".o")) {
        o = with(files[j], 'o');
        remove(o);
        free(o);
    }
    return bad;
}
