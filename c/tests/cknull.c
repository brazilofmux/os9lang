struct s { int a, b; struct s *next; };
static int second(struct s *p)
{
    return p->next->b;
}
int main(void)
{
    struct s one = { 1, 2, 0 }, two = { 3, 4, 0 };

    one.next = &two;
    if (second(&one) != 4) return 1;
    return second(&two);
}
