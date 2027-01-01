/* functions in assembler: asm.d/fast.asm. Each has a twin in C */
#include <stdio.h>
typedef unsigned char uchar;
int a_sub(int a, int b), a_char(int a, char c, uchar u), a_high(long l, int n), a_one(void), a_pick(int n), a_times(int a, int b);
uchar a_last(char *s);
char *a_find(char *s, int c);
void a_blend(uchar *to, uchar *from, int n), a_bump(int *p), a_big(int *p);
static uchar p[300], q[300], r[300];
static int count;

static int deep(int n) { return n ? a_sub(deep(n - 1), -1) : 0; }

int main(void)
{
    int i, k; int (*f)(int, int); char *s;
    printf("%d %d %d\n", a_sub(1000, 1), a_sub(-5, 7), a_sub(a_sub(9, 2), a_sub(4, 1)));
    printf("%d %d\n", a_char(1000, -3, 200), a_char(-1, 'a', 255));
    printf("%d %d %d\n", a_high(0x12345678L, 1), a_high(-1L, 5), a_one());
    for (i = 0; i < 300; i++) { p[i] = r[i] = i * 7; q[i] = i * i; }
    a_blend(p, q, 300);
    for (i = k = 0; i < 300; i++) if (p[i] != (uchar) (r[i] + q[i])) k++;
    printf("%d wrong\n", k);
    for (i = 0; i < 5000; i++) a_bump(&count);          /* the stack must be as before, each time */
    printf("%d\n", count);
    printf("%d %d %d\n", a_pick(0), a_pick(1), a_pick(2));
    f = a_sub; printf("%d ", f(50, 8)); f = a_times; printf("%d\n", f(-12, 11));
    s = a_find("a needle", 'n'); printf("%s %c %d\n", s, a_last(s), a_find(s, 'x') == 0);
    printf("%d\n", deep(40));
    a_big(&count); printf("%d\n", count);
    return 0;
}
