extern int table[];
static int *hidden = table + 1;
char *where(void) { return *hidden == 2 ? "here" : "there"; }
