#include <stdio.h>
int main(void)
{
    int a, b, n; long l; char s[20], t[20], c; short h; unsigned u;
    n = sscanf("12 34", "%d%d", &a, &b); printf("%d %d %d\n", n, a, b); n = sscanf("x", "%d", &a); printf("%d\n", n); n = sscanf("", "%d", &a); printf("%d\n", n);
    n = sscanf("  -5abc  def", "%d%s %c%n", &a, s, &c, &b); printf("%d %d %s %c %d\n", n, a, s, c, b); n = sscanf("100000 ff 17", "%ld %x %o", &l, &u, &a); printf("%d %ld %u %d\n", n, l, u, a);
    n = sscanf("a=1,b=2", "a=%d,b=%d", &a, &b); printf("%d %d %d\n", n, a, b); n = sscanf("12345678", "%3d%2d%s", &a, &b, s); printf("%d %d %d %s\n", n, a, b, s); n = sscanf("hello world", "%*s %s", s); printf("%d %s\n", n, s);
    n = sscanf("abc]d", "%[]abc]%s", s, t); printf("%d %s %s\n", n, s, t); n = sscanf("x-y z", "%[^ ] %1s", s, t); printf("%d %s %s\n", n, s, t); n = sscanf("50% 7", "%d%% %hd", &a, &h); printf("%d %d %d\n", n, a, h); n = sscanf("1 x 2", "%d %d", &a, &b); printf("%d\n", n);
    while ((n = scanf("%d", &a)) == 1) printf("%d ", a); printf("(%d)", n); scanf("%s", s); printf("%s", s); getchar(); printf("%s\n", gets(s)); printf("%d %d\n", getchar(), scanf("%d", &a));
    return 0;
}
