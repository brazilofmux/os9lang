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
char buf[4001];
int words(char *s) { int n, in; n = 0; in = 0;
  while (*s) { if (*s >= 'a' && *s <= 'z') { if (!in) { n++; in = 1; } } else in = 0; s++; }
  return n; }
int main() { int i, k, t; char *p; p = buf;
  for (i = 0; i < 4000; i++) { if (i % 7 == 6) *p = ' '; else *p = 'a' + i % 26; p++; } *p = 0;
  t = 0; for (k = 0; k < 50; k++) t = words(buf); num(t); nl(); return 0; }
