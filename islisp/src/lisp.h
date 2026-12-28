/* ISLISP for NitrOS-9: see ../docs/design.md. A value has 16 bits: a small integer * 2 + 1, or the number of a cell * 2 */
#include <setjmp.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef unsigned short val;
typedef unsigned char byte;
#ifdef OS9
typedef long int32;                     /* 32 bits */
#else
typedef int int32;
#endif

#define NIL ((val)0)                    /* the first symbols */
#define T ((val)8)
#define UNBOUND ((val)16)
#define ISNUM(v) ((v) & 1)
#define NUM(n) ((val)((n) * 2 + 1))
#define INT(v) ((int)(short)(v) >> 1)
#define FITS(n) ((n) >= -16384 && (n) <= 16383)

enum { K_NONE, K_PAIR, K_SYM, K_OBJ, K_FLO, KINDS };    /* what a block has */
extern byte kind[16];
#define KIND(v) kind[(v) >> 12]
#define ISPAIR(v) (!ISNUM(v) && KIND(v) == K_PAIR)
#define ISSYM(v) (!((v) & 7) && KIND(v) == K_SYM)
#define ISCHAR(v) (((v) & 0xf807) == 2) /* inside of a symbol: see seq.c */
#define CHARACTER(c) ((val)((c) << 3 | 2))
#define CODEOF(v) ((v) >> 3)
#define ISOBJ(v) (!ISNUM(v) && KIND(v) == K_OBJ)

/* what C gives to the machine. sweep looks from v to end for cells that are not marked, and links them; markall marks all that the
 * words from .. to refer to: there is one at each step bytes */
struct sweep { val v, end, chain; byte *marks; int want, step, pairs; };
struct marker { byte *marks; val *waiting, *end; byte *kind; int lost; };
/* machine.asm, or model.c. Word w of the cells of v. pairof is 0 if there are no free cells at hand */
#ifdef OS9
int lm(int what, ...);                  /* all of it is one function; L_ and so on: machine.asm knows */
enum { L_RUN, L_GETVAL, L_PUTVAL, L_GETBIG, L_PUTBIG, L_INIT, L_SWEEP, L_MARK, L_ASSQ, L_COUNT, L_FIND, L_TWOFLOS, L_NEWFLO, L_SPOT, L_SLOT };
val fetch(val v, int w);                /* these, and cons, are in every page: fetch.asm */
int store(val v, int w, val x);
#define getval(b, p) (val)lm(L_GETVAL, b, p)
#define putval(b, p, v) lm(L_PUTVAL, b, p, v)
#define getbig(b, p, to, n) lm(L_GETBIG, b, p, to, n)
#define putbig(b, p, from, n) lm(L_PUTBIG, b, p, from, n)
#define machine() lm(L_RUN)
#define assq(x, l) (val)lm(L_ASSQ, x, l)
#define count(l) lm(L_COUNT, l)
#define find(v, h, s, n) (val)lm(L_FIND, v, h, s, n)
#define sweep(s) lm(L_SWEEP, s)
#define twoflos(a, b, x) lm(L_TWOFLOS, a, b, x)
#define newflo(x) (val)lm(L_NEWFLO, x)
#define slotof(v, s) (val)lm(L_SLOT, v, s)
#define markall(m, from, to, step) lm(L_MARK, m, from, to, step)
#else
val fetch(val v, int w);
void store(val v, int w, val x);
val getval(int block, unsigned place);
void putval(int block, unsigned place, val v);
void getbig(int block, unsigned place, void *to, int n);        /* bytes; words are made by getval */
void putbig(int block, unsigned place, void *from, int n);
int machine(void);
val pairof(val a, val d);
val assq(val x, val l);                 /* the pair in the list l (of pairs) that begins with x, or nil */
val find(val v, unsigned h, char *s, int n);    /* the symbol with this name and hash, in the chain that begins with v, or nil */
int count(val l);                       /* the pairs of a list */
void sweep(struct sweep *s);
void twoflos(val a, val b, double *x);  /* two floats, to x[0] and x[1] */
val slotof(val v, val s);               /* the pair that has the value of slot s of the instance v, or nil */
val newflo(double *x);                  /* 0 if there is no free cell at hand */
void markall(struct marker *m, void *from, void *to, int step);
#endif
#define CAR(v) fetch(v, 0)
#define CDR(v) fetch(v, 1)
#ifdef OS9
int _block(void);
#define newblock _block
#else
int newblock(void);                     /* a block of memory, or 0. They go back when the program ends */
#endif

/* a symbol's words. S_WHAT to S_PLACE are of its function, so that a call finds them at once */
enum { S_NAME, S_VALUE, S_FUN, S_PLIST, S_WHAT, S_BLOCK, S_PLACE, S_NEXT };
/* an object's: its type << 8 and something small; its block << 8; where it is there; one more */
enum { O_WHAT, O_BLOCK, O_PLACE, O_MORE };
enum { T_FREE, T_CODE, T_CLO, T_PRIM, T_STR, T_CHAR, T_MACRO, T_SPECIAL, T_INST, T_CLASS, T_LONG, T_BIG, T_VEC, T_ARRAY, T_GENERIC, T_SLOT, T_STREAM };
#define TYPE(v) (fetch(v, O_WHAT) >> 8)
#define ISTYPE(v, t) (ISOBJ(v) && TYPE(v) == (t))
/* T_INST: (class . what it has); a class is NUM(its number), if it is one of texts.h. A condition: (class a b continuable), and the small thing is
 * the error's number, or 0. T_CLASS: the small thing is 0, and its number is in O_PLACE; or see objects.c, for T_GENERIC and T_SLOT, too. In C a class
 * is an int: its number, or its object, which is larger */
/* T_LONG, T_BIG, and K_FLO: see num.c; T_STR, T_VEC, T_ARRAY: seq.c */
/* T_CODE and T_CLO: the small thing is how many arguments, + 128 if the last is the rest */
#define REST 128

val cons(val a, val d), cons1(val a, val d);
void closecorner(void);
val object(int type, int small, val more);
val bigobject(int type, int small, val more, unsigned size);    /* with size bytes in a block of its own */
val string(char *s, int n);
val intern(char *s, int n);
val symbol(void);
val cell(int k);
extern byte numbers[16];               /* the blocks of the cells */
void setfun(val sym, val f);
void gc(int pack);
void initcells(void);
void *room(unsigned n);                 /* memory, for ever */
void roots(val *v, int n);              /* here are values, too */
extern unsigned ncells[KINDS], gcs;
extern byte *marks, bits[8];             /* a bit for each cell */
#define ismarked(v) (marks[(v) >> 4] & bits[(v) >> 1 & 7])
extern byte always;                     /* 1: collect at each allocation: for tests */

/* the texts: see texts.h. text copies the nth, and gives its two numbers, << 8 and + */
#ifdef OS9
int text1(int n, char *to), text2(int n, char *to);
#define text(n, to) textof(n, to)
int textof(int n, char *to);
#else
int text(int n, char *to);
#endif
enum {
#define E(name, class, expected, text) E_##name,
#include "texts.h"
    TX_CLASS };
enum {
#define C(name, above, text) C_##name,
#include "texts.h"
    CLASSES };
enum { SLOTS = 0
#define S(class, which, text) + 1
#include "texts.h"
    , PRIMS = 0
#define P(text, min, max, f) + 1
#include "texts.h"
    };
enum { FORMS = 0
#define F(name, text) + 1
#include "texts.h"
    };
enum {
#define L(name, text) L_##name,
#include "texts.h"
    LISPS };
#define TX_SLOT (TX_CLASS + CLASSES)
#define TX_PRIM (TX_SLOT + SLOTS)
#define TX_FORM (TX_PRIM + PRIMS)
#define TX_LISP (TX_FORM + FORMS)
#define TEXT 48                         /* none is longer, but for those in Lisp */
#define SOURCE 320

/* the machine: what it works with. On the CoCo it is in the direct page, and machine.asm knows the order */
struct vm {
    val acc;                            /* D */
    val *sp, *u;                        /* the stack, the frame */
    unsigned pc, base;                  /* places in the block of code; + cwin */
    byte blk, n;                        /* that block, 0: C called; a number from or for the machine */
    byte nblk;                          /* the function to call */
    unsigned place;
    val more;                           /* a closure's values */
    byte *any, *pairs;                  /* the middle of tables: for each first byte of a value its block; if it has pairs */
    val *limit;                         /* of the stack */
    val free;                           /* pairs, linked by their second word */
    unsigned cwin;                      /* the window for code */
    byte *creg, *cdesc;                 /* its register, its place in our process descriptor */
    byte mapd;                          /* the block that is there */
    byte mode, stop;                    /* how to begin, and at R_ARITH which code it is; Break */
    byte tpg;                           /* a page for the machine's table */
    val *marks;                         /* the last mark on the stack */
};
#define PLACE(p) ((p) & 8191)
#ifdef OS9
#define g (*(struct vm *)0xcb)
#else
extern struct vm g;
#endif
enum { M_GO, M_ENTER, M_TEST };         /* go on; call nblk, place with n arguments; go on as JNIL does */
enum { R_STOP, R_CALL, R_ARITH, R_PAIR, R_CONS, R_BOX, R_UNBOUND, R_STACK, R_BREAK, R_CLO, R_PRIM, R_EXIT, R_GOON, R_CALLF };
void initmachine(void);
#define FRAME 4                         /* words: block, base, pc, u */
#define STACK 2300
#define LIMIT 400                       /* where it is full; for a handler of that error, it is less */
#define LOWEST 200
extern val *stack;
#ifdef OS9
#define TOU(w) ((val *)(w))
#define FROMU(p) ((val)(p))
#else
#define TOU(w) ((w) ? stack + (w) : (val *)0)
#define FROMU(p) ((p) ? (val)((p) - stack) : (val)0)
#endif

/* a mark: the one before it, its kind, what it is known by (M_BIND: the old value), the frame, where to go on, from the function's
 * beginning (M_BIND: the symbol) */
enum { M_DEAD, M_EXIT, M_PROTECT, M_BIND, M_SIGNAL };   /* M_DEAD was M_EXIT, but an exit to one that is older is on its way. M_SIGNAL: a condition is
                                         * signaled, and it can go on after that; the word above says how many arguments are to go, too */
#define MARK 5

#define LINE 128
extern byte what[256];                  /* what a character is: read.c */
struct input { FILE *f; val s; struct input *old; char *at; char buf[LINE]; };

/* run.c */
struct scope { val blocks, tags, funs; int fence; byte urgent, next; };      /* the compiler's: what an exit out of a macro must bring back */
extern struct scope now;
/* each time that C calls Lisp. from: from there to the level before, C's stack may have values that are needed; 0: it has none */
struct level { jmp_buf b; struct level *old; val *u; struct scope then; struct input *in; char *from; };
extern struct level *level;
extern byte idle;                       /* for the next apply: those who call it need nothing any more */
extern byte quiet;                      /* C's functions that run now have no values, but for those in g and on Lisp's stack */
val apply(val f, int n);                /* the arguments are on the stack: push() */
void push(val v);
#define ARG(i) (g.sp[n - 1 - (i)])      /* in a primitive, which has n */
#define error(e, v) raise(e, v, UNBOUND)        /* v: UNBOUND if there is nothing to show */
void raise(int e, val a, val b);
/* in functions that call themselves: is there still room on C's stack? */
#ifdef OS9
#define DEEP() { char d; if ((unsigned)&d < *(unsigned *)5 + 780) error(E_DEEP, UNBOUND); }
#define LEFT() ((unsigned)&l - *(unsigned *)5)         /* (l is a variable there) */
#else
extern char *cstack;
#define DEEP() { char d; if (cstack - &d > 150000L) error(E_DEEP, UNBOUND); }
#define LEFT() (200000L - (cstack - (char *)&l))
#endif
void initprims(int step);                /* all of these: 0: the roots; 1: what is there from the beginning, if no image has it; 2: the rest */
struct prim { byte min, max; val (*f)(int n); };
extern struct prim prims[];
extern byte codes[];                    /* compile.c: the codes for the first ones */
enum { P_CAR, P_CDR, P_CONS, P_EQ, P_NULL, P_NOT, P_CONSP, P_ADD, P_SUB, P_MUL, P_LT, P_GT, P_LE, P_GE, P_NE, P_DIV, P_MOD, P_SETCAR, P_SETCDR, P_ELT, P_AREF, P_SETELT, P_SETAREF, P_FUNCALL, P_LIST };
void wrong(int e, int op, val a, val b);        /* an error in a op b */
void wrongp(int e, int n);              /* in the primitive that runs, with its n arguments */
#define TRUTH(x) ((x) ? T : NIL)

/* num.c */
typedef unsigned short digit;
#ifdef OS9
unsigned big(int op, digit *r, digit *a, int n, digit d, digit c);
#else
digit big(int op, digit *r, digit *a, int n, digit d, digit c);
#endif
extern byte *code;                      /* compile.c: its room for codes */
#define CODES 2000
val arith(int op, val a, val b);
val integer(long x);
double fl(val v);
long longof(val v);
val numberstring(val v), textnumber(val v), tofloat(val v);
int numeric(val v), integral(val v), eql(val a, val b);
/* the same, where it is known whether x can only be the same thing: EASY */
#define EASY(x) (ISNUM(x) || (KIND(x) != K_FLO && KIND(x) != K_OBJ))
#define LIKE(a, x, easy) ((a) == (x) || (!(easy) && eql(a, x)))
void printnumber(val v), printradix(val v, int radix);
int lexeme(char *s, int n);             /* is this a number's text? 1: an integer's, 2: a float's */
val number(char *s, int n);             /* then this is what it says */
int digitof(int c);
void nofigures(void), figures(char *s, int n, int base);        /* one that is long, in parts */
val figured(int neg);
void initnumbers(int step);
val p_differ(int n), p_numberp(int n), p_integerp(int n), p_floatp(int n), p_float(int n), p_parsenumber(int n), p_abs(int n), p_max(int n),
    p_min(int n), p_quotient(int n), p_reciprocal(int n), p_floor(int n), p_ceiling(int n), p_truncate(int n), p_round(int n),
    p_gcd(int n), p_lcm(int n), p_isqrt(int n), p_sqrt(int n), p_expt(int n), p_exp(int n), p_log(int n), p_sin(int n), p_cos(int n),
    p_tan(int n), p_atan(int n), p_sinh(int n), p_cosh(int n), p_tanh(int n), p_atanh(int n), p_atan2(int n);
val classnamed(val s);
int classof(val v), theclass(val v), below(int a, int b);

/* seq.c */
val element(val v, unsigned k), vectorof(val l), arrayof(int n, val x);
int arraykind(val v);
unsigned vectorlength(val v);
val p_basicarrayp(int n), p_generalarrayp(int n), p_basicvectorp(int n), p_generalvectorp(int n), p_createarray(int n),
    p_createvector(int n), p_vector(int n), p_tovector(int n), p_aref(int n), p_garef(int n), p_setaref(int n), p_setgaref(int n), p_dimensions(int n),
    p_characterp(int n), p_chareq(int n), p_charne(int n), p_charlt(int n), p_chargt(int n), p_charle(int n), p_charge(int n),
    p_streq(int n), p_strne(int n), p_strlt(int n), p_strgt(int n), p_strle(int n), p_strge(int n), p_createstring(int n),
    p_stringappend(int n), p_charindex(int n), p_stringindex(int n), p_length(int n), p_elt(int n), p_setelt(int n), p_subseq(int n),
    p_mapinto(int n), p_mapcar(int n), p_mapc(int n), p_mapcan(int n), p_maplist(int n), p_mapl(int n), p_mapcon(int n), p_heads(int n), p_step(int n), p_put(int n),
    p_listp(int n), p_identity(int n), p_createlist(int n), p_assoc(int n), p_equal(int n), p_assure(int n), p_convert(int n);

/* stream.c */
#define NAMELONG 64
extern val standard[3];
void screen(void), shown(void), typed(void), outto(val s), outc(int c), outs(char *s), outn(char *s, int n), outend(void), unused(void), uninch(val s, int c),
    filename(val v, char *name), formatted(val s, val *next, int n, val l), initstreams(int step), shut(int on);
int inch(val s), athand(val s, char *to, int n);
void pass(val s, int n), giveback(void);
val output(val s), stringstream(void), taken(val s), readfrom(val s);
val p_read(int n), p_readchar(int n), p_preview(int n), p_readbyte(int n), p_readline(int n), p_ready(int n), p_stringin(int n), p_stringout(int n),
    p_getstring(int n), p_openin(int n), p_openout(int n), p_openio(int n), p_close(int n), p_finish(int n), p_writebyte(int n), p_position(int n),
    p_setposition(int n), p_probe(int n), p_filelength(int n), p_streamp(int n), p_openp(int n), p_inputp(int n), p_outputp(int n), p_stdin(int n),
    p_stdout(int n), p_stderr(int n), p_standard(int n), p_print(int n), p_princ(int n), p_formatchar(int n), p_formatfloat(int n),
    p_formatfresh(int n), p_formatinteger(int n), p_formatobject(int n), p_formattab(int n), p_format(int n), p_universal(int n), p_ticks(int n),
    p_units(int n);
/* os9.c, model.c */
int ready(FILE *f), terminal(void);     /* is there something to read? Does somebody type? */
void clocks(byte *t);

/* image.c; and cells.c, for it */
extern byte loaded;
extern val startup, symbols;
int saveimage(FILE *f), loadimage(FILE *f);
val p_saveimage(int n), p_line(int n);
#define BIGS 100
extern byte bigs[];
extern unsigned short usedof[];
extern int nbigs;
void rooted(void (*f)(void *p, int n)), collected(void), corner(void), reached(void), setkind(int b, int k), firstcells(void);
val made(int neg, int n), rawvector(unsigned n), classobject(val k), primitive1(int k), dynamic(val s), compiled(val form), nextcompiled(FILE *f, val *names);
int iscompiled(FILE *f);
FILE *bytefile(val s);
val p_write(int n), p_compile(int n), p_compilefile(int n), flonum(double x);
val p_draw(int n);
void gclose(void);
extern byte prompting;                  /* main.c: errors do not end it */
FILE *beside(char *name);               /* os9.c: a file where the commands are */

/* objects.c */
int builtinof(int k), classnumber(val v), issystem(val f), spelled(val s, int from, int n);
val classname(val c), classvalue(int k), slotfunction(val f, int n), condition(int k, int e, val a, val b), inlisp(int k);
void callgeneric(val f, int n), reportuser(val c), nameclass(val s, val c), initobjects(int step);
val p_defclass(int n), p_create(int n), p_init(int n), p_methods(int n), p_callnext(int n), p_nextp(int n), p_defgeneric(int n), p_defmethod(int n),
    p_genericp(int n);

/* read.c, print.c, compile.c */
extern val eof;
extern struct input *in;
val readform(void);
void print(val v, int quote);
val eval(val form);
val original(val v);                    /* the name of a dynamic variable, v is the symbol with its value; or v */
void report(val c);            /* what a condition says */
extern val handlers;                    /* the symbol whose value is the list of handlers, the active one first */
val load(FILE *f, int prompt);
val written(int n);
val passon(val f, int n);
void initcompile(int step), initseq(int step), initread(int step);

enum {
#define OP(name, n) O_##name,
#include "ops.h"
#undef OP
    OPS };
