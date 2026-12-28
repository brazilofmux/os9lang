#include <stdio.h>
struct a; struct b { struct a *p; }; struct a { struct b *q; int v; };
enum e { A, B };
struct s { int a; };
int main(void) { struct s v, (*sp) = &v; { enum e { A = 7 }; struct s { char k[9]; }; printf("%d %d %d\n", A, (int)sizeof(struct s), 'ab'); } sp->a = B; printf("%d %d\n", A, v.a);
#line 40 "other.c"
    printf("%s %d\n", __FILE__, __LINE__);
 struct a x; struct b y; struct a *(*f)(void) = 0; y.p = &x; x.q = &y; x.v = 9; printf("%d %d\n", y.p->q->p->v, f == 0); { struct a; struct c { struct a *z; } w; struct a { char m[3]; } n; w.z = &n; printf("%d\n", (int)sizeof *w.z); } return 0; }
