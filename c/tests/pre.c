#include <stdio.h>
#define STR(x) #x
#define XSTR(x) STR(x)
#define CAT(a, b) a ## b
#define MAX(a, b) ((a) > (b) ? (a) : (b))
#include "pre.d/defs.h"
#include "pre.d/defs.h"
#ifdef DEFS
int CAT(var, 1) = COUNT;
#else
#error no
#endif
#define show(v) printf(#v " = %d" "\n", v)
#if COUNT > 5 && !defined(NOTHING)
static int only(void) { return __LINE__; }
#else
static int only(void) { return -1; }
#endif
extern int shared, table[]; int twice(int n); char *where(void);
static int hidden(void) { return 1; }
int main(void)
{
    show(var1); show(only()); show(MAX(3, 
        4)); show(hidden()); show(twice(21)); show(shared); show(table[2]); shared = 8; show(twice(0));
    puts(XSTR(COUNT) " " STR(a  "b" /* c */ 'd')); puts(where()); { struct pair p; p.a = 1; p.b = 2; show(p.a + p.b); }
    return 0;
}
