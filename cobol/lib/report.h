/* What the compiler writes of a report: see ../src/report.c */
#include "file.h"

enum { G_RH = 1, G_PH, G_CH, G_DE, G_CF, G_PF, G_RF };          /* type */
enum { N_NONE, N_LINE, N_PLUS, N_PAGE };                        /* next: NEXT GROUP */
struct rline { void (*fields)(void); word n; uchar fixed, none; };      /* fixed: n is a line of the page, else so many after the one before */
struct rgroup {
    uchar type, level;                  /* level: of its control, 1 is the most major one, 0: FINAL */
    uchar next, page;                   /* page: LINE ... NEXT PAGE */
    word nextn, sum;                    /* sum: of the n of all lines */
    int nlines; struct rline *lines;
    word seen;                          /* GROUP INDICATE: the turn in which it was last printed */
};
struct report {
    struct file *f;
    word *line;                         /* LINE-COUNTER, and behind it PAGE-COUNTER */
    char *code; word ncode;
    word limit, heading, first, last, foot;     /* limit 0: no PAGE */
    struct rgroup *groups; int ngroups;
    int controls, final;
    int (*sense)(void);                 /* the level of the control that has changed, or 0 */
    void (*keep)(void), (*add)(void), (*roll)(void), (*reset)(void);    /* or 0; what cb_rwhich means to them: see ../src/report.c */
    int *uses;                          /* of each group: its section of DECLARATIVES, or 0 */
    /* from here on it is 0 at the beginning */
    uchar active, begun;                /* INITIATE, GENERATE */
    uchar body, rh, pf;                 /* is there one on this page */
    uchar brk;                          /* the level of the control break */
    word saved;                         /* NEXT GROUP's line, for the next page */
    word paper;                         /* how many lines of the page are written: LINE-COUNTER can be before it */
    word turn;                          /* another one for each page and each break */
};
