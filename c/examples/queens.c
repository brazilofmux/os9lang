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
int a[9], b[17], c[17], x[9], n;
void try(int i) { int j;
  for (j = 1; j <= 8; j++) if (a[j] && b[i + j] && c[i - j + 8]) {
    x[i] = j; a[j] = 0; b[i + j] = 0; c[i - j + 8] = 0;
    if (i < 8) try(i + 1); else n++;
    a[j] = 1; b[i + j] = 1; c[i - j + 8] = 1; } }
int main() { int i;
  for (i = 0; i <= 8; i++) a[i] = 1;
  for (i = 0; i <= 16; i++) { b[i] = 1; c[i] = 1; }
  for (i = 1; i <= 3; i++) { n = 0; try(1); num(n); nl(); } return 0; }
