/* A place on a screen. ../src/screen.c writes tables of these, and knows where everything is in it */
struct place {
    uchar kind;                         /* S_... */
    uchar how;                          /* H_... */
    int line, col;                      /* 0: none was said */
    uchar look, colours;                /* L_...; the front's number + 1, and 16 times that of the back */
    int size;                           /* columns */
    char *p;                            /* the item, or a text */
    struct field *f, *pic;              /* what the item is, and how it is shown; none for a text */
    int r, c;                           /* where it was put, from 0 on. r -1: nowhere yet */
    char *from;                         /* FROM together with TO: what is shown at first; else 0 */
    struct field *ff;
};
enum { S_CLEAR, S_TEXT, S_FROM, S_TO, S_USING };        /* CLEAR: BLANK SCREEN */
#define H_AUTO 1
#define H_SECURE 2
#define H_REQUIRED 4
#define H_FULL 8
#define H_LINEPLUS 16
#define H_COLPLUS 32
#define H_BLANKLINE 64
#define L_HIGH 1
#define L_LOW 2
#define L_REVERSE 4
#define L_UNDER 8
#define L_BLINK 16
#define L_BELL 32
#define L_EOL 64                        /* clears the rest of the line, or the screen */
#define L_EOS 128
