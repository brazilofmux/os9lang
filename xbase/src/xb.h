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
 * show. For both len is how wide to show it, 0: as wide as usual. 'C': len characters at s; 'D': l is the day's number, 0 for none; 'L': l is 1 or 0 */
struct value {
    byte t, dec, len, pad;
    union { i32 l; double d; char *s; } u;
};
#define NUMERIC(v) ((v)->t == 'N' || (v)->t == 'F')

/* a name that was read once; v: the variable that has it now */
/* and which field it is in the table with that stamp (table.c) */
struct sym { struct sym *next; struct var *v; byte stamp, field; char name[NAME + 1]; };
struct var { struct var *next; struct sym *name; byte scope; struct value v; };

/* ---- errors: E(name, text) */
enum {
#define E(n, s) E_##n,
#include "errors.h"
#undef E
    ERRORS
};
void error(int e);                      /* does not return */
void wrong(int e, char *at);            /* the same, and where in the line */
extern jmp_buf *home;                   /* where an error goes */
extern int failed;
extern char *badat;
void report(void);                      /* says what it was */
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
extern int nsyms;
void forgetfields(void);
int expression(void);                   /* compiles one: where its codes begin */
void forgetcode(void);
int mark(int at);                       /* the codes from at on are not needed any more; -1: how many there are */

/* ---- run.c */
extern struct value stack[], *sp;       /* sp is the top */
#define STACK 64
struct value *run(int at);              /* the result is on the stack */
struct value *eval(int type);           /* an expression that is next in the line; type: 0 or what it must be */
char *room(int n);                      /* for characters, until the command is done */
extern char *top;
void forgetchars(void);
char *room1(int n);                      /* the same, for what stays while records are gone through; 0: no room */
void forgetroom(void);
void result(char *s, int n);            /* sp becomes that */
void call(int f, int n);
void plus(struct value *a, struct value *b, int minus);
int same(struct value *a, struct value *b, int exactly);        /* characters: -1, 0, 1 */

/* ---- vars.c */
void assign(struct sym *s, struct value *v);
void variables(void), clearmemory(void);
void display(int stop), release(void), save(void), restore(void);
void drop(struct var *v);
extern struct var *first;
extern int nvars;

/* ---- out.c, os */
extern int column;                      /* -1: at the beginning of a line that is there already, as after Enter */
extern byte prompting, terminal1;
void out(char *s, int n);
void outs(char *s);
void newline(void);
void typed(void);
void show(struct value *v);             /* as ? does */
int text(struct value *v, char *to);
int getline1(char *to, int n);          /* -1 at the end, -2: Break */
int getkey(void);
void initos(void);
int setfolder(char *name);
extern char *theline;
char *filename(char *to, char *ext);    /* the name of a file that is next in the line */

/* ---- cmd.c */
int exists(char *file), mayreplace(char *file);
int command(char *line);                /* 0: that was QUIT */
int runfile(char *name);

/* what SET says */
struct settings { byte deleted, heading, talk, fixed, exact, century, safety, bell, decimals, date; int epoch; };
extern struct settings set;
