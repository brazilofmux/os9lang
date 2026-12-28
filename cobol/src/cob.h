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
extern int pointis;                     /* '.', or ',' with DECIMAL-POINT IS COMMA */
extern int comma;                       /* 1: there was a comma before it. 2: it is a sign that stands at what follows, but not at what was before */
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
enum { F_GROUP, F_ALPHA, F_ALNUM, F_ANED, F_NED, F_DISP, F_COMP, F_COMP5, F_PACK, F_COND, F_SCREEN, F_REPORT };        /* SCREEN: at: its first line in the table desc, size: how many; value: what is to be called before it is used. REPORT: see report.c */
#define SIGNED 1
#define SEPARATE 2
#define LEADING 4
#define JUST 8
#define BLANKZERO 16
#define REDEF 32                        /* it, or a group that it is in, redefines */
#define INDEX 64                        /* INDEXED BY */
#define WRONG 128                       /* there was an error in it */

#define SWITCH 78                       /* the level of one of SPECIAL-NAMES */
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
    int odo;                            /* of a table with DEPENDING ON: that item; of the groups that it is in: the table */
    uchar base;                         /* in LINKAGE SECTION: the number of the 01's address in linkage; at is counted from there */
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
unsigned shortest(int k);               /* its size when a table with DEPENDING in it has as few as it can */
struct tkey { int table; unsigned name; uchar down; };
#define TKEYS 60
extern struct tkey tkeys[TKEYS];         /* ASCENDING KEY, DESCENDING KEY */
extern int ntkeys;
void nameit(int k);
unsigned valueof(void);                 /* a literal, kept */
unsigned newplace(unsigned n);          /* so many bytes at the end of the storage */
int additem(unsigned name, int parent); /* one that no level number declares */
void picture(struct item *i, int screen);
void aspicture(struct item *i);         /* when all of its clauses are known */
void endofitems(void);
void datadivision(void);
void newdata(int level);                /* another program begins, in so many others */
int needslinks(void);
int usesrc(void);                       /* does this program know RETURN-CODE? */
int external1(int n);                   /* the item for SWITCH-n */
void setlinks(void);                    /* what is GLOBAL or EXTERNAL: writes how it gets its addresses */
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
extern int linkage, nlinks;             /* the number of the addresses that the caller gives, and how many there are */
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
void call(char *f, int words, int result);
void callstatus(char *f, int words);      /* a function of the runtime, or of C */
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
#define DIMS 7
struct sub { int item, add; unsigned stride, max;       /* item 0: only add */
    int loc;                            /* a local variable has it */
    struct node *n; };                  /* or it must be worked out */
#define VARIES(s) ((s)->item || (s)->loc || (s)->n)
struct opnd {
    uchar kind, type, flags, digits;
    signed char scale;
    uchar nsub;
    uchar base;
    int item;
    unsigned at, size;
    unsigned desc;
    char *text;                         /* of a literal: size characters; of a number its digits, neg */
    uchar zeros;                        /* and how many 0 were before them */
    uchar neg, fig;                     /* fig: the character of a figurative constant */
    struct sub sub[DIMS];
    int tmp;                            /* the local variable with its address, 0: none */
    struct node *ofs, *len;             /* of a part: where it begins, how long it is, if that is not known now */
    unsigned most;                      /* how long all of it is from where it begins */
    uchar dyn;                          /* its description is only known when the program runs */
    int slot;                           /* and is there then, in the frame */
    uchar fn, nargs, how;               /* of a function: see func.c */
    struct node **args;
};
enum { K_ITEM, K_STR, K_NUM, K_FIG, K_ALL, K_FUNC };
enum { D_NOT, D_PART, D_UPTO, D_FUNC };         /* dyn: a part of a field; a group whose table has not always the same length; a function's result */
#define SLOT 8                          /* the size of struct field */
#define NUMBER(o) ((o)->type >= F_DISP && (o)->type <= F_PACK)
void address(struct opnd *o);           /* of an item, or a literal */
void once(struct opnd *o);              /* finds the address now, for more than one use */
int overlap(struct opnd *a, struct opnd *b);    /* can they have bytes in common? */
unsigned describe(struct opnd *o);           /* its description's number */
void both(struct opnd *o);              /* pushes the description, then the address */
void sized(struct opnd *o);             /* pushes the size, then the address */
int small(struct opnd *o);              /* an int will do */
void loadint(struct opnd *o);
void storeint(struct opnd *o);          /* what is on top */
unsigned textdata(char *s, unsigned n);
void move(struct opnd *to, struct opnd *from);

/* ---- expr.c */
struct node { uchar op, rel; struct node *l, *r; struct opnd *o; int data; };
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
struct opnd *kept(unsigned h);           /* what valueof kept */
struct node *condname(int k, struct opnd *o);   /* item k has level 88 */
void branch(struct node *n, int l, int sense);  /* goes to l if n is sense */
extern int waiting;                     /* numbers that are there already */
void load(struct node *n);              /* on the runtime's stack */
int intable(struct node *n, int *neg);  /* the largest that its value can be, if an int is enough for all of it; else 0. neg: or below 0 */
void loadnode(struct node *n);          /* as an int */
void intof(struct node *n);             /* any number as an int; 0 if it is too large for one */
struct node *arithmetic(int stop);          /* what can be a function's argument, or a subscript */
int isnumeric(struct node *n);
void partof(struct opnd *o);            /* (from:length) of a function's result */
int figure(int t);                      /* the character of a figurative constant, or 0. LOW-VALUE is 256 */
extern int currency;                    /* '$', or what CURRENCY SIGN says */
struct opnd *astext(struct opnd *o);    /* a number with the 0s before it */
extern int allok;                       /* ALL can be a subscript here */

/* ---- special.c */
void special(void);
void newspecial(void);
extern int symbols;                     /* is something named there that finditem does not know: symbolic characters, classes */
int symbolic(void);                     /* the character that this name stands for, + 1; or 0 */
int classnamed(void);                   /* the number of the data for the CLASS of this name, or 0 */
int mnemonic(void);                     /* is this the name of a device? */
void collating(void);                   /* PROGRAM COLLATING SEQUENCE is here */
int ordernamed(void);                   /* and of the alphabet that is named here */
int order(void);                        /* the number of its table, 0: as the characters are */
extern int highest, lowest;             /* HIGH-VALUE and LOW-VALUE of that */

/* ---- func.c */
struct opnd *function(void);            /* FUNCTION is here */
void funcvalue(struct opnd *o);         /* a number's: on the runtime's stack */
void funcresult(struct opnd *o);        /* pushes its address, and fills its slot */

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
    uchar sharing;                      /* SHARING and LOCK MODE: S_, M_ of ../lib/table.h */
    int table;                          /* the number of its struct table for ../lib/table.h */
};
#define FIXED 16                        /* in flags, and not for the runtime: RECORD CONTAINS n */
#define SORTFILE 32                     /* it has an SD */
enum { SEQ, LINES, VARYING, INDEXED, RELATIVE };        /* org */
#define FILES 15
extern struct afile files[FILES + 1];    /* from 1 on */
extern int nfiles;
extern int uses[4];                     /* USE for all files of a kind */
int maybe(char *w);                     /* a word that is not reserved, and past it */
unsigned integer(void);
int filewith(int k);                    /* the file that item k belongs to, or 0 */
void inputoutput(void);                 /* INPUT-OUTPUT SECTION */
int filedescription(int sort);          /* FD, or SD: which one */
int filenamed(void);                    /* the name of a file is here: its number, or 0 */
int thefile(void);                      /* and past it */
void filething(int k);                  /* pushes the address of its struct file */
void reads(char *f, int words, int k, struct opnd *to, int word, int key);
void movefrom(struct opnd *rec, struct opnd *from);
void checkmove(struct opnd *to, struct opnd *from);
int sharing(int k);
void endfile(int k);                    /* all of its records are there */
void filesknown(void);                  /* the names of items can be asked for */
void use(int k);                        /* USE, in section k */
void openfiles(void);
void closefiles(void);
void readfile(void);
void writefile(int again);
int writefiles(void);                   /* what the runtime must know of them; the number of a list of them, or 0 */
void newfiles(void);
void deletefile(void);
void startfile(void);
void unlockfile(void);

/* ---- report.c */
void reportof(int k);                   /* FD: REPORT IS */
int hasreport(int k);
void rd(void);
void reportentry(void);
void endreports(void);
void newreports(void);
void writereports(void);
void usebegins(void);
int beforereport(int k);                /* USE BEFORE REPORTING */
void initiates(int end);                /* INITIATE, TERMINATE */
void generate(void);
void suppress(void);

/* ---- sort.c */
void sorting(int merge);                /* SORT, MERGE */
void release(void);
void returns(void);

/* ---- tables.c */
struct akey { uchar file, dups; unsigned name, at, size; };     /* where it is in the record */
#define KEYS 40
extern struct akey akeys[KEYS + 1];     /* from 1 on; of a file, RECORD KEY is the first one */
extern int nakeys;
void keysknown(void);
void newtables(void);
int keywith(int f, int k, int part);
void writetable(int k, struct opnd *rel);

int reserved(char *w);                  /* a word of COBOL? (text.c) */
int describetable(char *name);          /* fd.c: what main returns */

/* ---- more.c */
void onphrase(int t, char *name);
void strings(void);
void unstring(void);
void inspect(void);
void initialize(void);
void corresponding(struct opnd *a, struct opnd *b, int op, int how);
void search(void);
struct node *upto1(int t);              /* how many elements the table has */

void divisions(void);                   /* main.c: what is before DATA DIVISION */

/* ---- calls.c */
void programs(char *file, int called, char **with, int nwith);      /* all that are in the file */
void using(void);
void callprogram(void);
void cancel(void);

/* ---- verbs.c */
int isoperand(void);
int findpara(void);                     /* the name of a paragraph or section, and past it */
void addto(struct opnd *o, struct opnd *from, int how, int sub);
int procedures(int *table);
void statements(void);
