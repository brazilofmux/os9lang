#include "defs.h"
int shared = 5, table[] = { 1, 2, 3 };
static int hidden(void) { return 2; }
int twice(int n) { return n * hidden() + (shared == 8) * 100; }
