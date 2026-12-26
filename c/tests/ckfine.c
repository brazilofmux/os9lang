/* all this is allowed, with -g, too */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdarg.h>
struct big { char c; int v[5]; long l; double d; struct big *p; };
static struct big g, a[3];
static struct big give(int k) { struct big b; b = g; b.v[1] = k; return b; }
static int taken(struct big b) { return b.v[1] + b.c; }
static int sum(int n, ...)
{
    va_list v; int s = 0;
    va_start(v, n);
    while (n--) s += va_arg(v, int);
    va_end(v);
    return s;
}
static void swap(int *x, int *y) { int t = *x; *x = *y; *y = t; }
static int apply(int (*f)(int, ...), int n) { return (*f)(n, 1, 2, 3); }
int main(int argc, char **argv)
{
    char text[40], *s, *none = 0;
    int i = 3, j = 4, *p, m[3][4];
    long *l; double *d; struct big *b;

    swap(&i, &j);
    printf("%d %d %d\n", i, j, apply(sum, 3));
    g.c = 'a'; g.l = 70000L; g.d = 1.5;
    a[2] = give(7);
    b = &a[2];
    printf("%d %d %ld %.2f\n", taken(*b), a[2].v[1], b->l, b->d);
    b->l += 5; b->d *= 2; b->c -= 1; b->v[1]++; ++b->v[1]; --b->v[1];
    l = &b->l; d = &b->d;
    printf("%ld %.2f %d %d\n", *l, *d, b->v[1], *&b->c);
    p = (int *)malloc(200 * sizeof(int));
    for (i = 0; i < 200; i++) p[i] = i;
    for (i = 0, j = 0; i < 200; i++) j += *p++;
    free(p - 200);
    free(none);
    printf("%d\n", j);
    for (i = 0; i < 3; i++) for (j = 0; j < 4; j++) m[i][j] = i * j;
    p = &m[0][0] + 12;                      /* one after the last: only the address */
    printf("%d\n", *--p);
    s = strcpy(text, "one two");
    for (s = strtok(s, " "); s; s = strtok(0, " ")) puts(s);
    printf("%ld %d %s\n", strtol("12", 0, 10), argc, strrchr("abc/def", '/'));
    b = (struct big *)calloc(2, sizeof(struct big));
    b[1].p = b; b[1].p->v[4] = 9;
    printf("%d %d\n", (*b).v[4], b[1].p == b && argv[0] != 0);
    sscanf("5 abc", "%d %s", &i, text);
    printf("%d %s\n", i, text);
    fputs("done\n", stdout);
    return 0;
}
