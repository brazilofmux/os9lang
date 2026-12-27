/* what an expression is compiled to. Operators first, in the order of binary() */
enum { K_END, K_ADD, K_SUB, K_MUL, K_DIV, K_MOD, K_POW, K_EQ, K_NE, K_LT, K_GT, K_LE, K_GE, K_SAME, K_IN,
    K_NEG, K_PLUS, K_NOT, K_LOGICAL, K_NUM, K_DBL, K_STR, K_TRUE, K_FALSE, K_NAME, K_VAR, K_FIELD, K_CALL,
    K_REF, K_USER, K_INDEX, K_VALUE,
    K_AND, K_OR, K_ELSE, K_JUMP,
    K_TEST /* what quicken() in data.c makes of K_NAME */ };
enum {
#define F(n, a) F_##n,
#include "funcs.h"
#undef F
    FUNCS, F_IIF, F_NONE
};
extern char *fname[], *fargs[];
int findfunction(char *name, int whole);
void put(int c), unput(int n), putsym(struct sym *s);
