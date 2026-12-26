/* declarations in blocks, whose types go with the block, and those that must stay */
#include <stdio.h>

struct pair { int a, b; };
int table[3][4] = { { 1, 2, 3, 4 }, { 5, 6, 7, 8 }, { 9, 10, 11, 12 } };

int sum(int (*p)[4], int n)
{
    int i, j, s = 0;

    for (i = 0; i < n; i++) for (j = 0; j < 4; j++) s += p[i][j];
    return s;
}

int (*row(int k))[4] { return &table[k]; }

int first(void)
{
    extern int late[5];
    extern int (*fn[2])(int, char *);
    int later(struct pair *, int (*)[4], char *(*)(char *, int));
    char *skip(char *s, int n);
    struct pair x;

    x.a = 3; x.b = 4;
    late[2] = 7;
    return later(&x, table + 1, skip) + sizeof late + sizeof fn + (*fn[1])(5, "abc");
}

int second(void)
{
    int a[5], (*q)[5] = &a, *(*z[2])[5], i;

    for (i = 0; i < 5; i++) a[i] = i * i;
    z[0] = 0; z[1] = 0;
    if ((*q)[3] == 9) {
        struct pair { char c[3]; struct pair *next; } u, v;
        typedef struct pair list[2];
        list l;

        u.next = &v; v.next = 0; u.next->c[1] = 'x';
        l[1] = v;
        printf("%d %d %c\n", (int)sizeof(list), (int)sizeof u, l[1].c[1]);
        {
            static list other = { { "ab", 0 }, { { 'c', 'd', 'e' }, other } };
            static char *(*names[])[2] = { 0, 0, 0 };
            printf("%s %c %d\n", other[1].next->c, other[1].c[2], (int)sizeof names);
        }
    }
    {
        struct pair p;
        int (*f)(int (*)[4], int) = sum;
        char t[] = "text", (*pt)[sizeof t] = &t;

        p.a = f(table, 2); p.b = f(row(1), 2);
        printf("%d %d %d %s %d\n", (int)sizeof p, p.a, p.b, *pt, (int)sizeof *pt);
    }
    return (int)sizeof *z[1] + (*row(2))[3] + a[4];
}

int late[5] = { 1 };
char *skip(char *s, int n) { return s + n; }
static int f0(int n, char *s) { return n; }
static int f1(int n, char *s) { return n + s[1]; }
int (*fn[2])(int, char *) = { f0, f1 };

int later(struct pair *p, int (*t)[4], char *(*f)(char *, int))
{
    printf("%d %d %s\n", p->a * p->b, t[0][2], f("abcdef", 2));
    return late[2];
}

int main(void)
{
    if (first() == 7 + 10 + 4 + 5 + 'b') puts("first");
    printf("%d\n", second());
    { enum { A, B = 5, C } e = C; { enum { A = 9 }; printf("%d %d ", A, e); } printf("%d\n", A); }
    return 0;
}
