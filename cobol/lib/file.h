/* Files that are read from the beginning to the end. The compiler writes the first part of struct file: see ../src/files.c */
#include "cb.h"
#include <errno.h>
#include <os9.h>

struct file;
struct linage {                         /* a file with pages */
    void (*open)(struct file *f);
    int (*write)(struct file *f, int how, int n, word size);
    struct { word n; char *p; struct field *f; } v[4];  /* lines, footing, top, bottom: a number, or a field */
    word *counter;                      /* LINAGE-COUNTER */
    int lines, foot, top, bottom;       /* as they are for this page */
    uchar wrong, first, eop;            /* no such page; the top margin is still to come; END-OF-PAGE */
};

struct file {
    uchar org, flags;
    word size, least;                   /* of a record */
    char *rec;                          /* where they are */
    char *name; word nname;             /* ASSIGN: a literal, or a field */
    char *status;                       /* 0: there is none */
    int use[4];                         /* the sections of DECLARATIVES: for INPUT, OUTPUT, I-O, EXTEND */
    char *dep; struct field *depf;      /* RECORD VARYING DEPENDING ON */
    struct linage *lin;                 /* or its struct table */
    /* from here on it is 0 at the beginning */
    FILE *f;
    struct file *next;                  /* those that are open */
    uchar mode, tried;                  /* 0, or OPENs mode; the one of the last OPEN */
    uchar eof, locked;
    uchar at;                           /* of a printed one, where the next line goes: */
    word last;                          /* how long the record was that READ found; 0: none */
    word col;                           /* how much is printed on this line */
};
enum { SEQ, LINES, VARYING, INDEXED, RELATIVE };        /* org; the last two: see table.h */
#define OPTIONAL 1
#define STANDARD 2                      /* the standard input or output */
enum { INPUT = 1, OUTPUT, IO, EXTEND };
enum { ABOVE, FRESH, BEGUN, INK };        /* at: above the first line, at the beginning of one, on one without anything, on one with something */

int cb_result(struct file *f, int st, int how);
int cb_error(int st);
char *cb_filename(struct file *f);
extern void (*cb_idle)(void);             /* somebody is asked for something: what is changed goes to the disk */
void cb_ink(struct file *f, char *s, word n);
word cb_trim(char *s, word n);
