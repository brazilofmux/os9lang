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
char flags[8191];
int main() { int i, k, prime, count, iter;
  for (iter = 1; iter <= 10; iter++) { count = 0;
    for (i = 0; i <= 8190; i++) flags[i] = 1;
    for (i = 0; i <= 8190; i++) if (flags[i]) { prime = i + i + 3;
      for (k = i + prime; k <= 8190; k += prime) flags[k] = 0;
      count++; } }
  num(count); nl(); return 0; }
