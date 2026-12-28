/* xBase: what all files know. ../docs/design.md says how it works */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <ctype.h>
#include <setjmp.h>

typedef unsigned char byte;
#ifdef OS9
typedef long i32;
#else
typedef int i32;                        /* as large as on the CoCo, so that both do the same */
#endif
#define BIGGEST 2147483647L

#define LONGEST 254                     /* characters in a value */
#define LINE 512                        /* a line, with those it goes on in and with what macros put in */
#define NAME 10

/* a value. 'N': a number, l is it without its point, dec how many decimals; 'F': one that does not fit, d is it, dec how many to
 * show. For both len is how wide to show it, 0: as wide as usual. 'C': len characters at s; 'D': l is the day's number, 0 for none; 'L': l is 1 or 0;
 * 'A': an array; 'R': another variable, that is, a parameter that is the caller's; 'U': none yet */
/* ('M': a memo: see memo.c) */
struct value {
    byte t, dec, len, pad;
    union { i32 l; double d; char *s; struct array *a; struct var *v; } u;
};
struct array { int refs, rows, cols; struct value v[1]; };      /* cols is 0 if it has one dimension */
#define NUMERIC(v) ((v)->t == 'N' || (v)->t == 'F')

/* a name that was read once; v: the variable that has it now; which field it is in the table with that stamp (table.c); and
 * where the procedure of that name is (prog.c) */
struct sym { struct sym *next; struct var *v; byte stamp, field; unsigned proc; char name[NAME + 1]; };
/* saved: which one had the name before. A variable belongs to the call that made it; those of level 0 are PUBLIC */
struct var { struct var *next, *saved; struct sym *name; byte level, local; struct value v; };

/* ---- errors */
enum {
#define E(n, s, k) E_##n,
#include "errors.h"
#undef E
    ERRORS
};
void error(int e);                      /* does not return */
void wrong(int e, char *at);            /* the same, and where in the line */
extern jmp_buf *home;                   /* where an error goes */
extern int failed;
extern char *badat;
void report(void);                       /* says what it was */
int errornumber(int e);
char *errortext(int e);
void checkbreak(void);

/* ---- num.c */
void number(struct value *v, double d, int dec);
void whole(struct value *v, i32 l);
double real(struct value *v);
int integer(struct value *v);           /* for a length, a place: not more than 32000 */
void add(struct value *a, struct value *b, int minus);  /* the result is in a, as with the others */
void multiply(struct value *a, struct value *b);
void divide(struct value *a, struct value *b);
void power(struct value *a, struct value *b);
void remainder1(struct value *a, struct value *b);
void modulo(struct value *a, struct value *b);
void negate(struct value *a);
void rescale(struct value *v, int dec);
void truncate1(struct value *a);
void round1(struct value *a, int dec);
void function1(struct value *a, int what);
int compare(struct value *a, struct value *b);
int readnumber(char *s, int n, struct value *v);
void writenumber(struct value *v, int width, int dec, char *to);        /* and a 0 */
void fieldnumber(struct value *v, int width, int dec, char *to);        /* the same, but .5 if there is no room for 0.5 */
int width(struct value *v);

/* ---- date.c */
i32 daynumber(int y, int m, int d);     /* 0 if there is no such day */
void dayof(i32 n, int *ymd);
i32 readdate(char *s, int n);
int writedate(i32 day, char *to);
i32 today(void);
i32 seconds(void);

/* ---- expr.c */
extern char *p;                         /* where we are in the line */
extern byte code[];
void skip(void);
int word(char *w);                      /* is this word next? Four letters of it are enough */
int oneof(char **t);                    /* which of these is? -1: none */
int name(char *to);
struct sym *symbol(char *name);
struct sym *symbolno(int n);
extern int nsyms, codefloor, ncode;
extern struct sym *syms[];
#define SYMBOL(c) syms[(c)[0] << 8 | (c)[1]]   /* whose number is there */
extern byte compiling;                  /* a program's lines: its functions may come later */
#define CODE 900
#define WINDOW 540                      /* the statement of a program that runs is behind the codes */
void forgetfields(void);
int indexes(void);                      /* the codes for [i, j], without an end: how many */
int expression(void);                   /* compiles one: where its codes begin */
void forgetcode(void);
int mark(int at);                       /* the codes from at on are not needed any more; -1: how many there are */

/* ---- run.c */
extern struct value stack[], *sp, *base;       /* sp is the top, base where this command began */
#define STACK 64
struct value *run(int at);              /* the result is on the stack */
struct value *eval(int type);           /* an expression that is next in the line; type: 0 or what it must be */
void aschars(struct value *v);          /* a memo, if it is one and not too long */
void showmemo(struct value *v);
char *room(int n);                      /* for characters, until the command is done */
extern char *top, *topfloor;
void forgetchars(void);
char *room1(int n);                      /* the same, for what stays while records are gone through; 0: no room */
void forgetroom(void);
extern struct room *roomfloor, *rooms;
void result(char *s, int n);            /* sp becomes that */
void call(int f, int n);
void plus(struct value *a, struct value *b, int minus);
int order(struct value *a, struct value *b);
int same(struct value *a, struct value *b, int exactly);        /* characters: -1, 0, 1 */

/* ---- vars.c */
void assign(struct sym *s, struct value *v);
void variables(void), clearmemory(void);
void display(int stop), release(void), save(void), restore(void);
int privateall(void);

/* ---- out.c, os */
extern int column;                      /* -1: at the beginning of a line that is there already, as after Enter */
extern byte prompting, terminal1;
void out(char *s, int n);
void outs(char *s);
void newline(void);
void typed(void);
void show(struct value *v);             /* as ? does */
int text(struct value *v, char *to);
int getkey(void);                       /* one key, and shows it */
int getline1(char *to, int n);          /* -1 at the end, -2: Break */
void initos(void);
int setfolder(char *name);
void rest(int ticks);
extern char *theline;
char *filename(char *to, char *ext);    /* the name of a file that is next in the line */

/* ---- cmd.c */
int exists(char *file), mayreplace(char *file), asked(char *q);
int command(char *line), prompt1(char *line);           /* 0: that was QUIT */
int command1(char *line);
char *expand(char *from, char *to, int raw);
extern char macros[];                   /* a line with macros is there */

/* what SET says */
struct settings { byte exclusive, bell, confirm, delimiters, intensity, menu, scoreboard, status, unique, softseek, escape, deleted, heading, talk, fixed, exact, century, safety, wrap, memowidth, message, decimals, date; int epoch; };
extern struct settings set;
