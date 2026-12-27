/* Conformant arrays, and goto out of a procedure */
#include "rt.h"
#include <setjmp.h>

/* An array that is a value parameter is copied; slot, where the address was, then has the copy's. The latest one is first */
static struct copy { struct copy *next; char **slot; } *copies;

void p7_conf(char **slot, int n)
{
    struct copy *c;

    c = p7_new(n + sizeof(struct copy));
    c->next = copies; c->slot = slot;
    copies = c;
    *slot = memcpy(c + 1, *slot, n);
}

static void uncopy(void)
{
    struct copy *c = copies;

    copies = c->next;
    free(c);
}

/* a procedure that has made n copies ends */
void p7_unconf(int n) { while (n--) uncopy(); }

/* element i of lo..hi: which one, from 0 */
int p7_cidx(int hi, int lo, int i)
{
    if (i < lo || i > hi) _fail(8);
    return i - lo;
}

/* to a label of a procedure further out, whose frame has buf at its end: the files and copies of those that are left go */
void p7_goto(jmp_buf buf, int which)
{
    p7_closerng((char *)&buf, (char *)buf);
    while (copies && (char *)copies->slot < (char *)buf) uncopy();
    longjmp(buf, which);
}
