#include <stdio.h>
#include <errno.h>
static void make(char *n) { FILE *f = fopen(n, "w"); fputs(n, f); fclose(f); }
static void show(char *n)
{
    char b[40];
    FILE *f = fopen(n, "r");

    if (!f) { printf("%s: none\n", n); return; }
    fgets(b, 40, f); fclose(f); printf("%s: was %s\n", n, b);
}
int main(void)
{
    int k;

    remove("two.tmp"); remove("a.long_name_with_29_letters1");
    make("one.tmp"); make("x.tmp");
    printf("%d\n", rename("one.tmp", "two.tmp"));
    show("one.tmp"); show("two.tmp");
    k = rename("one.tmp", "three.tmp"); printf("%d %d\n", k, errno == ENOENT);
    k = rename("two.tmp", "x.tmp"); printf("%d %d\n", k, errno == EEXIST);
    show("x.tmp");
    printf("%d %d\n", rename("two.tmp", "a b"), rename("two.tmp", ""));
    printf("%d\n", rename("two.tmp", "a.long_name_with_29_letters1"));
    show("a.long_name_with_29_letters1");
    printf("%d\n", rename("a.long_name_with_29_letters1", "q"));
    show("q");
    printf("%d %d\n", remove("q"), remove("x.tmp"));
    return 0;
}
