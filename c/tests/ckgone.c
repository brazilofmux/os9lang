/* the address of a variable of a function that has ended */
static int *place(int n)
{
    int v[20];
    int *p = v;

    v[3] = n;
    return p;
}
int main(void)
{
    int *p = place(5);

    p[3] = 6;
    return 0;
}
