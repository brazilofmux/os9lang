struct s { int a : 3; } x;
int main(void) { return *&x.a; }
