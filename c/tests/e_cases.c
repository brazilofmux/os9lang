#define F(x) case x: case x + 1: case x + 2: case x + 3:
#define G(x) F(x) F(x + 4) F(x + 8) F(x + 12)
#define H(x) G(x) G(x + 16) G(x + 32) G(x + 48)
void f(int n)
{
    switch (n) {
    H(0) H(64) H(128) H(192)
    case 256: ;
    case 257: ;
    }
}
