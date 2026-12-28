#include <stdio.h>
#include <string.h>
struct p { const char *name; int n; const struct p *next; };
static const struct p a = { "a", 1, 0 }, b = { "b", 2, &a };
static const int t[3] = { 1, 2, 3 };
const char *const words[] = { "one", "two" };
typedef const struct p cp;
static int len(const char *s) { const char *p = s; while (*p) p++; return p - s; }
static int total(const int *v, int n) { int s = 0; while (n--) s += *v++; return s; }
static const char *pick(int k) { return k ? "yes" : "no"; }
const struct p *last(const struct p *q) { for (; q->next; q = q->next) ; return q; }
int main(void) { cp *q = &b; struct p c; const int k = 7; int v[2]; char s[10]; const char *u; c = b; c.n = 5; v[0] = 3; v[1] = 4; u = s; strcpy(s, "abc");
printf("%s %d %d %d %s %s\n", q->next->name, c.n, len(words[1]), total(t, 3), pick(k > 5), last(q)->name); printf("%d %d %s %d\n", total(v, 2), t[k - 5], u, (int)(sizeof(const int) + sizeof t)); u = k ? s : words[0]; printf("%s %c\n", u, *(const char *)"xyz"); return 0; }
