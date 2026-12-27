/* screen.c: what is where on the screen, and the keys. Rows and columns count from 0 */
extern int rows, cols, row;             /* row and column (out.c) are where the cursor is */
extern byte screened;                   /* is there a screen? */
void initscreen(void);
void moved1(int n);                     /* n characters were written */
void place(int r, int c);
void put1(int r, int c, char *s, int n, int bright);    /* bright: as fields are */
void wipe(int r, int c, int r2, int c2);
void wipeall(void);
void box(int r, int c, int r2, int c2, int two);
void cursor(int on);
void colour(char *s, int n);
void bell(void);
int pressed(void);                      /* was it BREAK? (os.c) */
#ifndef OS9
int picture1(void);
void printed(char *s, int n), scrolled(void);
#endif
int key(void);                          /* waits for one: a letter, or what follows */
int ready(int ticks);                   /* the next one is taken; 0: none came. In sixtieths of a second, -1: waits */
void typeahead(char *s, int n);
extern int lastkey;
extern int nextkey(void);
int waiting(void);                      /* is there a key that nobody has read? */
void cooked(void), swallow(void);                      /* a whole line will be read, or another program comes */
/* Clipper's numbers of keys, which are those of a PC */
#define UP 5
#define DOWN 24
#define LEFT 19
#define RIGHT 4
#define HOME 1
#define END 6
#define PGUP 18
#define PGDN 3
#define ENTER 13
#define ESC 27
#define BACK 8
#define DEL 7
#define INS 22
#define SAVE 23                         /* CTRL-W */
#define DELWORD 20
#define DELREST 25
#define DELREC 21
#define PANRIGHT 2
#define PANLEFT 26
#define OPTIONS 29
#define HELP 28

/* pict.c */
struct pict { char *t; int n, wide; byte bang, paren, close, left, credit, debit, swap, first, clear, only, alpha, date; };
void picture(struct pict *q, char *functions, int nf, char *s, int n);
int formatted(struct pict *q, struct value *v, char *to);       /* how many characters */
int maskof(struct pict *q, struct value *v, char *to);  /* for each place: what may be typed there, or 0 */

/* get.c */
void atcommand(void), read1(void), menuto(void), keyboard(void), freegets(void);
int screenfunction(int f, struct value *a, int n);
