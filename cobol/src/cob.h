/* cob1: a COBOL compiler. It writes what c2 and c2n read: see ../../c/src/c2.c. ../docs/design.md says how it works */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <ctype.h>
#include <setjmp.h>

typedef unsigned char uchar;

/* ---- text.c: the source, a word at a time */
enum { T_END, T_NAME, T_NUM, T_STR, T_POWER, T_GE, T_LE, T_NE, T_PSEUDO };     /* others are their characters, or a word of COBOL: */
#define W(id, s) W_##id,
enum { T_WORDS = 127,
#include "words.h"
    W_last };
#undef W
#define LONGEST 250                     /* characters of a word, a literal, a picture */
extern int tok;                         /* what is here */
extern char tbuf[LONGEST + 2];          /* its text; words in capitals */
extern int tlen;
extern int line;                        /* and where. 0 in a file of COPY */
extern int debugging;                   /* lines with D in column 7 count */
void source(char *name, int form, char *dir);
void next(void);
int have(int t);
void want(int t, char *what);
int notphrase(int t, char *a, char *b); /* NOT is here, and what follows is word t or one of these */
void skipto(int a, int b, int c, int d);        /* to one of these words, whatever is before it */
void picword(void);                     /* after PICTURE: the next one is a picture */
void error(char *s, char *w);           /* does not come back, but goes on after the next period */
void warn(char *s, char *w);            /* an error that does */
void fatal(char *s, char *w);
extern int errors;
extern int errorline;                   /* 0, or where the error is if that is not here */
extern jmp_buf again;

/* memory that is not in the 64K: texts of up to 255 characters. 0 is none */
unsigned keep(char *s, int n);
int fetch(unsigned h, char *s);         /* how many characters; and a 0 behind them */
void *room(unsigned n);                 /* near memory, for ever, with 0 in it */
void *temp(unsigned n);                 /* until the statement ends */
extern unsigned used;                   /* of temp's */

/* ---- data.c */
/* as in ../lib/cb.h */
enum { F_GROUP, F_ALPHA, F_ALNUM, F_ANED, F_NED, F_DISP, F_COMP, F_COMP5, F_PACK, F_COND, F_SCREEN };        /* SCREEN: at: its first line in the table desc, size: how many; value: what is to be called before it is used */
#define SIGNED 1
#define SEPARATE 2
#define LEADING 4
#define JUST 8
#define BLANKZERO 16
#define REDEF 32                        /* it, or a group that it is in, redefines */
#define INDEX 64                        /* INDEXED BY */
#define WRONG 128                       /* there was an error in it */

struct item {
    int link;                           /* the next one with this hash */
    unsigned name;                      /* 0: FILLER */
    uchar hash, level, type, flags;
    int parent;                         /* number of the group, 0: none */
    unsigned at, size;                  /* where in the storage, and one of them if there are more */
    unsigned occurs;                    /* 0: no OCCURS */
    uchar digits;
    signed char scale;
    unsigned pic;                       /* of an edited one */
    unsigned desc;                      /* the data with its description, 0: not yet written */
    unsigned value;                     /* VALUE: in keep's memory, a character for its kind before it */
};
struct item *item(int k);
extern int nitems;
int hashof(char *s);
int finditem(void);                     /* name [OF name ...]: its number; and past it */
int isitem(void);                       /* is there one with the name that is here? */
int itemnamed(unsigned name);
unsigned latername(void);
int laterfind(unsigned name);
int plain(char *name, int type, int size, int digits);
int newitem(void);
void nameit(int k);
void picture(struct item *i, int screen);
void aspicture(struct item *i);         /* when all of its clauses are known */
void endofitems(void);
void datadivision(void);
void initial(void);                     /* writes how the storage begins */

/* ---- gen.c */
#define O(name, what) O_##name,
enum { O_none,
#include "ops.h"
    O_count };
#undef O
extern FILE *out;
extern int things, ninstr;
extern int storage;                     /* the number of WORKING-STORAGE */
extern int beginning;                   /* and of the list of what is in it at first */
void op0(int op);
void op1(int op, int v);
void op2(int op, int a, int b);
void opg(int op, int g, int off);
void opb(int op, unsigned b);           /* with something that textdata or describe gave */
int newlabel(void);
void label(int l);
void jump(int op, int l);
void caseq(int v, int l);
void call(char *f, int words, int result);      /* a function of the runtime, or of C */
void number1(int op, int words, int result);     /* cb_n of ../lib/num.asm */
void begindata(int g);
void databyte(int c);
void dataword(int v);
void datafunction(int f);
void dataaddress(int g, int off);
void datablock(unsigned b);             /* of what textdata or describe gave */
void enddata(void);
int local(int bytes);                   /* place in the frame, until localend */
int localsave(void);
void localend(int k);
void beginproc(int f, char *name);
void endproc(void);
void finish(void);
extern long names1;                     /* where finish began */
int extvar(char *name);
int extfunction(char *name);

/* an operand */
struct sub { int item, add; unsigned stride, max; };    /* item 0: only add */
struct opnd {
    uchar kind, type, flags, digits;
    signed char scale;
    uchar nsub;
    int item;
    unsigned at, size;
    unsigned desc;
    char *text;                         /* of a literal: size characters; of a number its digits, neg */
    uchar neg, fig;                     /* fig: the character of a figurative constant */
    struct sub sub[3];
    int tmp;                            /* the local variable with its address, 0: none */
};
enum { K_ITEM, K_STR, K_NUM, K_FIG, K_ALL };
#define NUMBER(o) ((o)->type >= F_DISP && (o)->type <= F_PACK)
void address(struct opnd *o);           /* of an item, or a literal */
void once(struct opnd *o);              /* finds the address now, for more than one use */
int overlap(struct opnd *a, struct opnd *b);    /* can they have bytes in common? */
unsigned describe(struct opnd *o);           /* its description's number */
void both(struct opnd *o);              /* pushes the description, then the address */
int small(struct opnd *o);              /* an int will do */
void loadint(struct opnd *o);
void storeint(struct opnd *o);          /* what is on top */
unsigned textdata(char *s, unsigned n);
void move(struct opnd *to, struct opnd *from);

/* ---- expr.c */
struct node { uchar op, rel; struct node *l, *r; struct opnd *o; };
enum { N_OPND, N_ADD, N_SUB, N_MUL, N_DIV, N_POW, N_NEG, N_COND, /* from here on true or false */
    N_REL, N_CLASS, N_SIGN, N_TRUE, N_FALSE, N_AND, N_OR, N_NOT };
enum { R_EQ, R_NE, R_LT, R_LE, R_GT, R_GE };
struct opnd *operand(void);             /* a field with its subscripts, a literal, a figurative constant */
struct opnd *receiver(void);            /* a field that can be changed */
struct opnd *number(long v);
struct opnd *itemopnd(int k);
struct opnd *named(int k);
void subscripts(struct opnd *o, int k); /* what follows the name of item k */
struct node *expression(void);          /* also a condition */
struct node *condition(void);
struct node *node(int op, struct node *l, struct node *r);
struct node *leaf(struct opnd *o);
struct node *relation(struct node *l, int rel, struct node *r);
struct node *condname(int k, struct opnd *o);   /* item k has level 88 */
void branch(struct node *n, int l, int sense);  /* goes to l if n is sense */
void load(struct node *n);              /* on the runtime's stack */
int intable(struct node *n, int *neg);  /* the largest that its value can be, if an int is enough for all of it; else 0. neg: or below 0 */
void loadnode(struct node *n);          /* as an int */

/* ---- screen.c */
struct looks { uchar how, look, fore, back, clear, prompt; };
void screens(void);                     /* SCREEN SECTION */
int is(char *w);                        /* a word that is not reserved is here */
int displayat(struct opnd **o, int n);  /* the place and looks behind DISPLAY's operands. 0: there is none */
int isplace(void);
void showscreen(int k);
void acceptscreen(int k);
void acceptat(struct opnd *o);
extern unsigned crtname, cursorname, pagename;  /* SPECIAL-NAMES; the last is for ADVANCING */

/* ---- files.c */
struct afile {
    unsigned name;
    int line, thing;                    /* where SELECT is; the number of its struct file for ../lib/file.h */
    uchar org, flags;
    int same;                           /* SAME RECORD AREA: the first one of them */
    int first, last;                    /* its records. 0: there was no FD */
    unsigned at, size, least;           /* of a record; where they are */
    unsigned assign;                    /* text; or an item's name, that */
    uchar isname;
    unsigned status, depending;         /* names */
    int linage, counter;                /* the number of its struct linage, and the item LINAGE-COUNTER */
    unsigned lines[4];                  /* a number, or 32768 + the place of the name in later */
    int use[4];
    uchar access, nkeys, prime;         /* of a table: SEQUENTIAL, RANDOM, DYNAMIC; keys; is there a RECORD KEY */
    unsigned relkey;                    /* RELATIVE KEY, a name */
    int table;                          /* the number of its struct table for ../lib/table.h */
};
enum { SEQ, LINES, VARYING, INDEXED, RELATIVE };        /* org */
#define FILES 15
extern struct afile files[FILES + 1];    /* from 1 on */
extern int nfiles;
extern int uses[4];                     /* USE for all files of a kind */
int filewith(int k);                    /* the file that item k belongs to, or 0 */
void inputoutput(void);                 /* INPUT-OUTPUT SECTION */
int filedescription(void);              /* FD: which one */
int sharing(int k);
void endfile(int k);                    /* all of its records are there */
void filesknown(void);                  /* the names of items can be asked for */
void use(int k);                        /* USE, in section k */
void openfiles(void);
void closefiles(void);
void readfile(void);
void writefile(int again);
void writefiles(void);                  /* what the runtime must know of them */
void deletefile(void);
void startfile(void);

/* ---- tables.c */
struct akey { uchar file, dups; unsigned name, at, size; };     /* where it is in the record */
#define KEYS 40
extern struct akey akeys[KEYS + 1];     /* from 1 on; of a file, RECORD KEY is the first one */
extern int nakeys;
void keysknown(void);
int keywith(int f, int k, int part);
void writetable(int k, struct opnd *rel);

int reserved(char *w);                  /* a word of COBOL? (text.c) */
int describetable(char *name);          /* fd.c: what main returns */

/* ---- verbs.c */
void procedures(void);
void statements(void);
