/* long, starting values, structs as arguments and results, ... */
int putchar(int c);
void putl(long n) { if (n < 0) { putchar('-'); n = -n; } if (n > 9) putl(n / 10); putchar((int)(n % 10) + '0'); }
void num(long n) { putl(n); putchar(' '); }
void put(char *s) { while (*s) putchar(*s++); }
void nl(void) { putchar('\n'); }

struct pt { int x, y; };
struct big { char name[7]; long v; struct pt at; char last; };
int gi = -5, ga[] = { 1, 2, 3, 4, }, gz[5] = { 9, 8 };
char gs[] = "hello", *gp = "there", gt[8] = "abc", gu[3] = "xyz";
long gl = 123456789, gm[2][3] = { { 1, 2 }, { -100000, 0x7fffffff } };
char *words[] = { "one", "two", "three", 0 };
struct pt pts[3] = { { 1, 2 }, 3, 4, { 5 } }, *ptp = &pts[1];
struct big b1 = { "seven", 7000000, { 1, -1 }, 'q' }, bs[2] = { "a", 1, 2, 3, 'x', { { 'b', 'c', 0 }, 2 } };
int *mid = ga + 2, *end = &ga[4], gone = sizeof ga / sizeof ga[0];
int add(int a, int b) { return a + b; }
static long mul(long a, int b) { return a * b; }
struct { char *name; int (*f)(int, int); long k; } table[] = { { "add", add, 70000 }, { "last", 0, -1 } };
union { char c[2]; int i; } un = { { 'u', 'v' } };
extern int later;
int uselater(void) { return later; }
int later = 77;

struct pt mk(int x, int y) { struct pt p; p.x = x; p.y = y; return p; }
struct pt plus(struct pt a, struct pt b) { a.x += b.x; a.y += b.y; return a; }
struct big change(struct big b, char c, long d) { b.name[0] = c; b.v += d; b.last++; return b; }
long sum(int n, ...) { char *p = (char *)(&n + 1); long s = 0; while (n--) { s += *(long *)p; p += sizeof(long); } return s; }
long fact(int n) { return n < 2 ? 1 : n * fact(n - 1); }
unsigned long gcd(unsigned long a, unsigned long b) { while (b) { unsigned long t = a % b; a = b; b = t; } return a; }

int main(void)
{
    long a = 100000, b = -7, *lp = &a, la[3] = { 1L << 20, -1 };
    unsigned long u = 4000000000;
    unsigned w = 65535;
    int i = -3, j;
    char c = -2, str[] = "local", *sp[2] = { "x", "yy" };
    struct pt p = { 10, 20 }, q = p;
    struct big bb;

    num(a); num(b); num(a * a); num(a / b); num(a % b); num(b / 2); num(b % 2); num(-a); num(~a); num(a << 4); num(a >> 3); num(b >> 1); nl();
    num(u / 3); num(u % 7); num(u >> 28); num(u > a); num(a > b); num(b < 0); num(a == 100000); num(a != 100000); num(!a); num(!!a); num(b < u); nl();
    num(i + a); num(w + a); num(c * a); num((int)a == (int)(100000 - 65536)); num((char)a); num((unsigned char)a); num((long)w); num((long)i); num(w * 2L); num(i * 100000); nl();
    a++; ++a; num(a++); num(--a); num(a--); num(*lp); (*lp)++; *lp += 5; num((*lp)++); num(a); a -= 100000; a *= 3; a |= 1024; num(a); a ^= -1; num(a); a <<= 20; num(a); a >>= 18; num(a); a /= 3; num(a); a %= 5; num(a); nl();
    num(la[0]); num(la[1]); num(la[2]); num(la[0] & 0x100fff); num(fact(12)); num(gcd(3000000000u, 1500000007)); num(gcd(1071, 462)); num(mul(-70000, 30)); j = a && b; num(j); num(a ? 5 : 6L); nl();
    num(gi); num(ga[3]); num(gone); num(gz[1]); num(gz[4]); put(gs); put(gp); put(gt); num(gt[7]); putchar(gu[2]); num(sizeof gs); num(gl); num(gm[0][2]); num(gm[1][0]); num(gm[1][1]); nl();
    for (i = 0; words[i]; i++) put(words[i]);
    num(pts[1].y); num(pts[2].x); num(pts[2].y); num(ptp->x); put(b1.name); num(b1.v); num(b1.at.y); putchar(b1.last); num(bs[0].at.y); put(bs[1].name); num(bs[1].v); num(*mid); num(end - ga); nl();
    put(table[0].name); num(table[0].f(3, 4)); num(table[0].k); num(table[1].f == 0); num(sizeof table / sizeof table[0]); putchar(un.c[1]); num(uselater()); { extern int later; int add(int, int); later++; num(add(later, 1)); } nl();
    p = mk(3, 4); q = plus(p, plus(mk(1, 1), q)); num(p.x); num(q.x); num(q.y); num(mk(8, 9).y); num(plus(p, p).x); bb = change(b1, 'S', 1); put(bb.name); num(bb.v); putchar(bb.last); num(bb.at.x); put(b1.name); num((1 ? p : q).x); num((q = p).y); nl();
    num(sum(3, 1L, 200000L, -3L)); num(sum(0)); put(str); str[0] = 'v'; put(str); put(sp[1]); num(sizeof str);
    { static int n = 40; static char *s[] = { "st", "at" }; n++; num(n); put(s[1]); } for (a = 3; a; a--) num(a); for (a = 65534; a < 65538; a++) num(a); nl();
    j = 7; w = 9; u = 5; j %= 1u; w %= 1; u %= 1; num(j); num(w); num(u); a = 9; a %= 1; num(a); a += 3; a <<= 2; num(a); nl();
    return 0;
}
