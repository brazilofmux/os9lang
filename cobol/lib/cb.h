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

#define MAXD 40                         /* digits of any number between two operations */

/* how a result is stored */
#define ROUND 1
#define CHECK 2                         /* ON SIZE ERROR is there: what does not fit is not stored */
#define KEEP 4                          /* the number stays on the stack */
#define AFTER 8                         /* only if there was no size error yet */

extern int cb_size;                     /* there was one */

int cb_get(char *d, char *p, struct field *f);
void cb_put(char *p, struct field *f, char *d, int neg);
void cb_align(char *to, int n, int scale, char *from, int m, int scale2);
int cb_text(char *d, int n, int scale, char *s, int len);
void cb_edit(char *to, struct field *f, char *d, int neg);
void cb_pad(char *to, word n, char *from, word m);
int _fail(int n);
