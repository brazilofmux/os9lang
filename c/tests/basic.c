/* the first things: numbers, statements, functions, pointers */
int putchar(int c);

void puti(int n)
{
    if (n < 0) { putchar('-'); n = -n; }
    if (n > 9) puti(n / 10);
    putchar(n % 10 + '0');
}
void put(char *s) { while (*s) putchar(*s++); }
void num(int n) { puti(n); putchar(' '); }
void nl(void) { putchar('\n'); }

int g, *gp;
char gc;
int arr[10];
char text[20];
struct point { int x, y; char c; struct point *next; } pt, pts[3], *pp;

int fact(int n) { return n < 2 ? 1 : n * fact(n - 1); }
int old(a, b, c) int a; char b; char *c; { return a * 100 + b * 10 + *c - '0'; }
int max3(int a, int b, int c) { return a > b ? a > c ? a : c : b > c ? b : c; }

int sw(int n)
{
    int r = 0;
    switch (n) {
    case 1: r = 10; break;
    case 2: r = 20;
    case 3: r += 1; break;
    case -5: return 55;
    default: r = 99;
    }
    return r;
}

int main(void)
{
    int i, j, *p;
    char c, *s, loc[8];

    put("hello\n");
    num(7); num(-7 / 2); num(-7 % 2); num(1000 - 2000); num(300 * 100); nl();
    for (i = 0; i < 5; i++) num(i * i);
    i = 10; while (i > 6) num(i--);
    do num(++i); while (i < 9);
    nl();
    for (i = -6; i <= 4; i++) num(sw(i));
    nl();
    num(fact(7)); num(old(3, 4, "5")); num(max3(1, 9, 4)); num(max3(9, 1, 4)); num(max3(1, 4, 9)); nl();
    for (i = 0; i < 10; i++) arr[i] = 100 - i;
    p = arr + 3; num(*p); num(p[2]); num(*++p); num(*p++); num(*p); num((int)(p - arr)); num(&arr[9] - p); nl();
    p = &i; *p = 5; num(i); *p += 3; num(i); *p <<= 2; num(i); num(i >> 1); num(i ^ 5); num(~i); num(!i); num(!!i); nl();
    s = text; for (c = 'a'; c <= 'k'; c++) *s++ = c;
    *s = 0; put(text); num(s - text); put(text + 7); nl();
    pt.x = 1; pt.y = 2; pt.c = 'z'; pt.next = 0; pts[1] = pt; pts[1].x += 40; pp = &pts[1]; pp->y--; pp->next = &pt;
    num(pt.x); num(pp->x); num(pp->y); num(pp->next->y); putchar(pp->c); num(pp->next->next == 0); nl();
    for (i = 0; i < 8; i++) loc[i] = i * 3;
    for (i = 7; i >= 0; i -= 2) num(loc[i]);
    c = 127; c++; num(c); c = 200; num(c); num((char)300); num((unsigned char)300); nl();
    i = 3; j = i++; num(i + ++j); num(i = j = 4); num(i + j); num((i, 9)); nl();
    num(1 && 0); num(1 || 0); num(i == 4 && j == 4); num(i != 4 || j < 4); if (!(i > 3 && j > 3)) put("no"); else put("yes"); nl();
    for (i = 0; ; i++) { if (i == 3) continue; if (i > 6) break; num(i); }
    nl();
    i = 0;
again:
    if (i < 3) { num(i); i++; goto again; }
    { int i = 77; num(i); { static int k; k += 5; num(k); } }
    num(i); g = 12; gp = &g; ++*gp; (*gp)++; num(g); gc = 'q'; putchar(gc); num(sizeof arr / sizeof arr[0]); num(sizeof(char)); num(sizeof loc); nl();
    return 3;
}
