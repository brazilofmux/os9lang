/* an error in a page after the first: the file's name must be there, too */
#include <stdio.h>
int a[10], id(int x) { return x; }
#define T(x) x x x x x x x x x x
#define F(f) void f(int n) { T(T(a[id(1)] += id(2) * a[id(3)];)) a[id(n)] = 1; }
F(f1) F(f2) F(f3) F(f4) F(f5)
F(f6)
int main(void)
{
    f1(1); f2(2); f3(3); f4(4); f5(5);
    puts("before");
    f6(10);
    return 0;
}
