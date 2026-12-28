int main(void)
{
    struct { const int a; int b; } x = { 1, 2 }, y = { 3, 4 };
    x = y;
    return 0;
}
