#include <stdio.h>
#include <string.h>
#include <stdlib.h>
int main(int argc, char **argv)
{
    FILE *f, *g; int c, i, n; char s[80]; long at; struct { int a; char b[6]; } r, q;
    for (i = 1; i < argc; i++) printf("(%s)", argv[i]); printf("%d\n", argc);
    printf("%d\n", fopen("nosuch", "r") == 0);
    f = fopen("t1.tmp", "w"); for (i = 0; i < 100; i++) fprintf(f, "line %d of the file\n", i); printf("%d\n", ftell(f) > 1000); printf("%d\n", fclose(f));
    f = fopen("t1.tmp", "r"); n = 0; while (fgets(s, 80, f)) { n++; if (n == 50) fputs(s, stdout); } printf("%d %d %d\n", n, !!feof(f), !!ferror(f)); rewind(f);
    n = 0; while ((c = getc(f)) != EOF) if (c == '\n') n++; printf("%d\n", n);
    fseek(f, 5L, SEEK_SET); fgets(s, 5, f); printf("[%s]", s); at = ftell(f); fgets(s, 80, f); fseek(f, at, SEEK_SET); fgets(s, 80, f); printf("[%s]", s); fseek(f, -9L, SEEK_END); fgets(s, 80, f); printf("[%s]", s); fseek(f, 6L, SEEK_SET); fseek(f, 3L, SEEK_CUR); c = getc(f); printf("%c%ld\n", c, ftell(f));
    fseek(f, 0L, SEEK_SET); c = getc(f); ungetc('X', f); fgets(s, 80, f); printf("%s", s); fclose(f);
    f = fopen("t1.tmp", "a"); fputs("more\n", f); fclose(f); f = fopen("t1.tmp", "r+"); fseek(f, -5L, SEEK_END); fgets(s, 80, f); printf("%s", s); fseek(f, 0L, SEEK_SET); fputs("LINE", f); fseek(f, 0L, SEEK_SET); fgets(s, 80, f); printf("%s", s); fclose(f);
    f = fopen("t2.tmp", "wb"); for (i = 0; i < 60; i++) { r.a = i * 100; sprintf(r.b, "%d", i); fwrite(&r, sizeof r, 1, f); } fclose(f);
    f = fopen("t2.tmp", "rb"); fseek(f, 33L * sizeof r, SEEK_SET); printf("%d ", (int)fread(&q, sizeof q, 1, f)); printf("%d %s ", q.a, q.b); n = 0; while (fread(&q, sizeof q, 1, f) == 1) n++; printf("%d\n", n); fclose(f);
    f = fopen("t1.tmp", "r"); g = fopen("t3.tmp", "w"); while ((c = fgetc(f)) != EOF) fputc(c, g); fclose(f); fclose(g); f = fopen("t3.tmp", "r"); at = 0; while ((n = (int)fread(s, 1, 80, f)) > 0) for (i = 0; i < n; i++) at = at * 3 % 65521 + (s[i] == '\n' ? 5 : s[i] % 11); printf("%ld\n", at); fclose(f);
    printf("%d %d\n", remove("t1.tmp"), remove("t2.tmp")); remove("t3.tmp"); printf("%d\n", fopen("t1.tmp", "r") == 0);
    f = tmpfile(); fputs("12 -7 0x1f word 99,rest", f); rewind(f); { int a, b, d, e; char w[10]; n = fscanf(f, "%d %d %i %s %2d,%[a-r]", &a, &b, &d, w, &e, s); printf("%d %d %d %d %s %d %s\n", n, a, b, d, w, e, s); } fclose(f);
    while (fgets(s, 80, stdin)) { s[strlen(s) - 1] = 0; printf("<%s>", s); } puts("");
    fprintf(stderr, ""); return 0;
}
