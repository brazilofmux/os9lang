/* many calls, and strings by pointers */
int putchar(int c);
void puti(int n) { if (n > 9) puti(n / 10); putchar(n % 10 + '0'); }
int fib(int n) { return n < 2 ? n : fib(n - 1) + fib(n - 2); }
int length(char *s) { char *p = s; while (*p) p++; return p - s; }
void copy(char *to, char *from) { while (*to++ = *from++) ; }
int compare(char *a, char *b) { for (; *a == *b; a++, b++) if (!*a) return 0; return *a - *b; }
int main(void)
{
    char t[40];
    int i, n = 0;
    puti(fib(20)); putchar('\n');
    for (i = 0; i < 1000; i++) {
        copy(t, "the quick brown fox jumps");
        n += length(t) == 25;
        n += compare(t, "the quick brown fox jumped") > 0;
    }
    puti(n); putchar('\n');
    return 0;
}
