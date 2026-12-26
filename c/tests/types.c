/* structs, unions, enums, typedefs, arrays of arrays, pointers to functions */
int putchar(int c);
void puti(int n) { if (n < 0) { putchar('-'); n = -n; } if (n > 9) puti(n / 10); putchar(n % 10 + '0'); }
void num(int n) { puti(n); putchar(' '); }
void put(char *s) { while (*s) putchar(*s++); }
void nl(void) { putchar('\n'); }

typedef unsigned char byte;
typedef int (*op)(int, int);
enum colour { RED, GREEN = 5, BLUE, LAST = BLUE + 3 };
struct list { int v; struct list *next; };
struct shape { byte kind; union { int side; struct { char w, h; } r; } u; int at[2]; op f; } shapes[4], *sp;
struct list nodes[10], *head;
int grid[4][5], (*row)[5], *cells[4];
char names[3][6];

int add(int a, int b) { return a + b; }
int sub(int a, int b) { return a - b; }
static int twice(op f, int x) { return f(f(x, x), x); }
op choose(int n) { return n ? add : sub; }
int (*pick(int n))(int, int) { return n ? &sub : *add; }
struct list *push(struct list *l, int v) { static int used; struct list *n = &nodes[used++]; n->v = v; n->next = l; return n; }
int sum(int a[], int n) { int s = 0; while (n--) s += *a++; return s; }
int total(int g[][5]) { int i, j, s = 0; for (i = 0; i < 4; i++) for (j = 0; j < 5; j++) s += g[i][j]; return s; }

int main(void)
{
    int i, j;
    enum colour c = BLUE;
    struct shape one, *q;
    struct list *l;
    byte b = 250;
    op table[3];
    unsigned u = 40000u;
    char *s, **ps, *strs[2];
    void *any;

    num(RED); num(GREEN); num(c); num(LAST); nl();
    for (i = 0; i < 10; i++) head = push(head, i * i);
    for (l = head, i = 0; l; l = l->next) i += l->v;
    num(i); num(head->next->next->v); num(head - nodes); nl();
    table[0] = add; table[1] = sub; table[2] = choose(1);
    for (i = 0; i < 3; i++) num(table[i](10, 3));
    num((*table[1])(1, 2)); num(twice(add, 7)); num(twice(choose(0), 7)); num(pick(1)(9, 4)); num(pick(0)(9, 4)); num(table[0] == add); nl();
    one.kind = 200; one.u.side = 0x1234; one.at[0] = 7; one.at[1] = -7; one.f = sub;
    shapes[2] = one; sp = shapes + 2; q = &one; q->at[1]++; shapes[3] = shapes[1] = *sp;
    num(sp->kind); num(shapes[3].at[1]); num(q->at[1]); num(sp->f(sp->at[0], shapes[1].at[1])); num(sp->u.side == 0x1234);
    sp->u.r.w = 'a'; sp->u.r.h = sp->u.r.w + 1; sp->kind += 100; num(sp->kind); num(sp->u.r.h); nl();
    for (i = 0; i < 4; i++) { cells[i] = grid[i]; for (j = 0; j < 5; j++) grid[i][j] = i * 10 + j; }
    row = grid + 1; num((*row)[2]); num(row[1][3]); num(cells[3][4]); num(*cells[2]); num(sum(grid[3], 5)); num(total(grid)); num(sizeof grid / sizeof grid[0]); num(&grid[2][1] - &grid[0][0]); nl();
    for (i = 0; i < 3; i++) { for (j = 0; j < 5; j++) names[i][j] = 'a' + i + j; names[i][5] = 0; }
    put(names[1]); s = names[2]; put(s + 2); strs[0] = names[0]; strs[1] = "two" " " "parts"; ps = strs; put(*ps++); put(*ps); num((*ps)[1]); any = ps; num(any == ps); nl();
    b += 10; num(b); num(b - 5); num(u > 30000); num(u / 7); num(u % 7); num(u >> 3); num((int)(u >> 15)); num(-1 < 1u); num((byte)-1); b = 255; b++; num(b); num(b--); num(b); nl();
    { struct list *list = head; enum { RED = 9 }; num(RED); num(list == head); { typedef char num2; num2 z = 'z'; num(z); } }
    num(RED); num(sizeof(struct list) == sizeof(int *) + sizeof(char *) || 1); num(-7 / 2 * 2 + -7 % 2); num(~5 & 0xff); num(!0 + !7); nl();
    for (i = 0, j = 10; i < j; i++, j--) ; num(i); num(j);
    i = 5; i = i-- - 0 ? 3 : 4; num(i); s = "a\tb\\\"\x41\101\0z"; put(s); num(s[8]); num('\''); nl();
    return 0;
}
