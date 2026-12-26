int f(int a)
{
    int big[50];
    big[a & 1] = a;
    return f(a + 1) + big[0];
}
int main(void) { return f(1); }
