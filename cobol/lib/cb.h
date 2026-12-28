/* COBOL's runtime. The compiler knows this: struct field, HOW, and what the functions are called with */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef unsigned char uchar;
typedef unsigned int word;              /* 16 bits */

/* what a field is */
enum { F_GROUP, F_ALPHA, F_ALNUM, F_ANED,       /* text; the last with insertions */
    F_NED,                              /* a number edited for reading */
    F_DISP, F_COMP, F_COMP5, F_PACK };  /* numbers: digits, binary, binary without a limit but its size, packed */
#define SIGNED 1
#define SEPARATE 2                      /* the sign has a place of its own */
#define LEADING 4                       /* and is before the digits */
#define JUST 8
#define BLANKZERO 16
#define ISNUM(f) ((f)->type >= F_DISP)

struct field {
    uchar type, flags;
    word size;
    uchar digits;                       /* of a number, also of an edited one */
    signed char scale;                  /* how many of them are behind the point; it can be more than there are, or below 0 */
    char *pic;                          /* of an edited one, without parentheses, with a 0 at its end */
};

#define MAXD 40

/* how a result is stored */
#define ROUND 1
#define CHECK 2                         /* ON SIZE ERROR is there: what does not fit is not stored */
#define KEEP 4                          /* the number stays on the stack */
#define AFTER 8                         /* only if there was no size error yet */

char *cb_room(word n);

/* num.asm: what is done with numbers. WS: the stack for them; its first word is not 0 if there was a size error */
extern int cb_ws[];
int cb_n(int op, ...);
#define cb_get(d, p, f) cb_n(18, d, p, f)               /* the digits of a field, as many as it has: is it below 0? */
#define cb_put(p, f, d, neg) cb_n(32 + 13, p, f, d, neg)
#define cb_number(p, f, q, g) cb_n(32 + 12, p, f, q, g) /* number q moved to p */
struct big { uchar neg, bad, scale, n; word w[18]; };   /* four digits in each word, the lowest first; scale: how many are behind the point */
#define POINT ('.' - ((char *)cb_ws)[4])        /* 2 there: DECIMAL-POINT IS COMMA */
#define TOP ((struct big *)((char *)cb_ws + 320 + cb_ws[1]))

int cb_text(char *d, int n, int scale, char *s, int len);
void cb_pad(char *to, word n, char *from, word m);
void cb_move(char *to, struct field *tf, char *from, struct field *ff);
extern void (*cb_out)(char *s, int n);     /* where DISPLAY's text goes: to the output, or to a place on the screen */
void cb_plain(char *s, int n);
int _fail(int n);
