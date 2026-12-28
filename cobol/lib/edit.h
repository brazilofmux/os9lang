/* edit.c: a field that is typed in. No terminal is in it, so that it can be tested anywhere */
#define WIDE 80
enum { K_CHAR = 1, K_LEFT, K_RIGHT, K_END, K_BACK, K_DEL, K_INS, K_CLEAR, K_CLEAREND, K_UNDO };         /* what a key does */
enum { E_OK, E_NO, E_PREV, E_NEXT, E_LAST, E_FULL };    /* and what comes of it: E_NO: nothing. PREV, NEXT, LAST: to that field. FULL: its last place was filled */
struct edit {
    uchar number, wide;                 /* columns */
    uchar n, ints;                      /* places for characters; of a number its digits, and those before the point */
    uchar sign;                         /* a number that can show one */
    signed char point;                  /* its column, -1: none */
    uchar pos;                          /* where the cursor is. In a number: a digit before the point, or ints: on the point; behind it from 0 on */
    uchar off;                          /* behind the last place, which was just filled */
    uchar end;                          /* so many characters were typed, blanks too */
    uchar frac;                         /* pos is behind the point */
    uchar lead;                         /* the first digit that shows */
    uchar fresh;                        /* the first key replaces the number */
    uchar neg, wasneg, waslead;
    uchar nback, nover;
    char d[WIDE];                       /* the characters, without what the picture inserts */
    char was[WIDE];                     /* as they were at first */
    char back[WIDE];                    /* what was typed over, for K_BACK */
    char over[WIDE];                    /* what an insertion pushed out */
    uchar col[WIDE];                    /* the column of each */
    char kind[WIDE];                    /* what can be there: 'X', 'A' a letter, '9' a digit */
    char lit[WIDE];                     /* for each column what the picture inserts there, or 0 */
};
extern struct edit ed;
extern uchar ed_inserting;
void ed_field(struct field *f);
void ed_enter(int atend);               /* the cursor comes; d and neg are there */
int ed_key(int what, int c);
int ed_cursor(void);                    /* its column */
int ed_len(void);                       /* how many characters there are */
int ed_zero(void);
int ed_isfull(void);
