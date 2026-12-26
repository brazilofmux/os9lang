/* odd starting values, struct results used at once, longs as an index, ... */
int putchar(int c);
void putl(long n) { if (n < 0) { putchar('-'); n = -n; } if (n > 9) putl(n / 10); putchar((int)(n % 10) + '0'); }
void num(long n) { putl(n); putchar(' '); }
void put(char *s) { while (*s) putchar(*s++); putchar(' '); }
void nl(void) { putchar('\n'); }

char two[3][4] = { "ab", { "cd" }, { 'e', 0 } }, br[] = { "braces" }, *in = &br[2], *in2 = br + 3, **pp = &in;
struct node { int v; struct node *next; } n3, n1 = { 1, &n3 }, n2 = { 2, &n1 }, n3 = { 3 };
struct in { struct { int a, b[2]; } x[2]; char *s; } deep = { { { 1, { 2, 3 } }, { 4, 5, 6 } }, "deep" }, flat = { 1, 2, 3, 4, 5, 6, "flat" };
int one(int a) { return a + 1; }
int twice(int a) { return a * 2; }
int (*fs[])(int) = { one, &twice, 0 };
unsigned char uc = 300 - 100;
char neg = -1;
long k = 3 * 100000 + (1 ? 5 : 6), shifted = 1L << 30, *kp = &k;
unsigned long all = 0xffffffff;
int cnt = sizeof(struct in), dif = 'b' - 'a';
int multi[][2] = { { 1, 2 }, { 3 }, 5, 6 };
enum { A = 3, B, C = A * 4 } en = C;
struct s4 { long l; } mks(long l) { struct s4 s; s.l = l; return s; }
struct s9 { char c[9]; } ns(char c) { struct s9 s = { "12345678" }; s.c[0] = c; return s; }
struct s4 (*sf)(long) = mks;
int len(struct s9 s) { int i = 0; while (s.c[i]) i++; return i; }
struct s4 rec(int n, struct s4 a) { a.l += n; return n ? rec(n - 1, a) : a; }
int last(int n, ...) { int *p = &n + n; return *p; }
int main(void)
{
    int i = 5, loc[4] = { 1, 2 }, sq[2][2] = { { 5, 7 }, 8 };
    long l = 2, m;
    char c = 100, *p = br;
    unsigned char u = 250;
    struct in d = deep;
    struct s9 s;

    put(two[0]); put(two[1]); put(two[2]); put(in); put(in2); put(*pp); num(sizeof br); nl();
    num(n2.next->next->v); num(n3.next == 0); num(deep.x[1].b[1]); put(deep.s); num(flat.x[1].a); put(flat.s); num(d.x[0].b[1]); nl();
    for (i = 0; fs[i]; i++) num(fs[i](20)); num(uc); num(neg); num(k); num(shifted); num(*kp); num(all == 4294967295u); num(dif); num(sizeof multi / sizeof multi[0]); num(multi[2][1]); num(multi[1][1]); num(en); nl();
    num(loc[1]); num(loc[3]); num(sq[0][0]); num(sq[1][0]); num(sq[1][1]); num(loc[l - 1]); num(p[l]); num(*(p + l)); num(*(l + p)); nl();
    num(mks(70000).l); num(sf(-70000).l); num(ns('x').c[1]); num(len(ns('y'))); mks(1); ns('q'); s = ns('z'); put(s.c); num(rec(100, mks(65000)).l); num(mks(mks(5).l + mks(6).l).l); nl();
    i = 3; i += l; num(i); i *= 100000 / 25000; num(i); c += l; num(c); u += 10L; num(u); i <<= l; num(i); i = (int)(l = 70000); num(l); m = i = -4; num(m); l = u; num(l); l = c; num(l); m = i++; num(m); l -= i; num(l); nl();
    i = 0; l = 3; while (l--) i++; num(i); num(l); do i++; while (++l < 3); num(i); if (l) num(1); if (!l) num(2); num(l && i); num(l ? 7 : 8); num(l == 3 || 0); num(-l < 0); num(!l); nl();
    num(last(1, 11)); num(last(3, 11, 22, 33)); { extern int cnt; extern struct in flat; num(cnt == sizeof flat); { int cnt = 4; num(cnt); { extern int cnt; num(cnt == 4); } } } nl();
    for (i = 0; i < 2; i++) { int fresh[3] = { 1, 2, 3 }; static int kept[] = { 1, 2, 3 }; fresh[1]++; kept[1]++; num(fresh[1]); num(kept[1]); } nl();
    return 0;
}
