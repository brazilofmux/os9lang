/* The stack of numbers, for num.c and pow.c */
#define WORDS 10
#define DEPTH 10
struct big {
    uchar neg, bad;                     /* bad: a division by 0 */
    int scale, n;                       /* n: how many words it has, 0 for 0 */
    word w[WORDS];                      /* the lowest first */
};
extern struct big *cb_top;
struct big *cb_push(void);
void cb_scaleup(struct big *b, int m, int a);  /* times m, and a, for m to 10000 */
int cb_down(struct big *b, int m);             /* divided by m: the remainder */
void cb_toscale(struct big *b, int s);
void cb_times(struct big *a, struct big *b);
void cb_over(struct big *a, struct big *b);
