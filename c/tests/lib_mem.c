#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <setjmp.h>
#include <stdarg.h>
#include <assert.h>
char *p[40]; int size[40]; unsigned seed = 1;
int rnd(int n) { seed = (seed * 25173u + 13849u) & 65535u; return (seed >> 4) % n; }
void check(int i) { int k; for (k = 0; k < size[i]; k++) if (p[i][k] != (char)(i * 3 + 1)) { printf("block %d is wrong\n", i); exit(3); } }
jmp_buf env;
void deep(int n) { char fill[20]; memset(fill, n, 20); if (n) deep(n - 1); else longjmp(env, 5); }
int add(int n, ...) { va_list ap; int s = 0; va_start(ap, n); while (n--) { s += va_arg(ap, int); s += (int)va_arg(ap, long); s += strlen(va_arg(ap, char *)); } va_end(ap); return s; }
void bye(void) { puts("bye"); }
void bye2(void) { printf("almost "); }
int main(void)
{
    int i, k, n, r; long total = 0; volatile int count = 0; char *big;
    for (n = 0; n < 1500; n++) {
        i = rnd(40);
        if (p[i]) { check(i); if (rnd(3) == 0 && size[i]) { k = rnd(200) + 1; p[i] = realloc(p[i], k); assert(p[i] != 0); if (k < size[i]) size[i] = k; check(i); size[i] = k; memset(p[i], i * 3 + 1, k); } else { free(p[i]); p[i] = 0; } }
        else { k = rnd(200) + 1; p[i] = malloc(k); assert(p[i]); size[i] = k; memset(p[i], i * 3 + 1, k); total += k; }
    }
    for (i = 0; i < 40; i++) if (p[i]) { check(i); free(p[i]); }
    big = calloc(80, 100); assert(big); for (i = 0; i < 8000; i++) if (big[i]) puts("not clear"); free(big);
    printf("%ld\n", total);
    r = setjmp(env); printf("setjmp %d\n", r); count++; if (r == 0) deep(10); if (count < 4) longjmp(env, count == 3 ? 0 : 9);
    printf("%d %d\n", count, add(2, 1, 100000L - 99990L, "abc", 5, 6L, "")); atexit(bye); atexit(bye2);
    for (i = 0; i < 5; i++) { assert(i < 5); } fputs("end\n", stdout); exit(7);
}
