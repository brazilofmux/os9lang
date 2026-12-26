static int one(void) { return 1; }
static int (*f)(void) = one, (*g)(void);
int main(void)
{
    if (f() != 1) return 1;
    return g();
}
