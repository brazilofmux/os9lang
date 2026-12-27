/* The beginning and the end of a program, and errors */
#include "rt.h"
#include <os9.h>

/* the engine's: what is called after an error's message */
#define ATERR (*(void (**)(void))0xcd)

int _files(FILE *f, int *e);
int _exit(int status);
int main(void);

int errno;
struct file *p7_open;
uchar p7_catch, p7_sig[4];

void _start(void)
{
    main();
    p7_end(0);
}

static void aftererror(void) { p7_end(2); }

/* the first thing that a program does: its files input and output */
void p7_init(struct file *output, struct file *input)
{
    _files(&input->f, &errno);
    STDOUT = &output->f;
    ATERR = aftererror;
    p7_openstd(input, 0);
    p7_openstd(output, 1);
}

/* The end: every file closed. An entry goes first, so an error in here does not come back to it */
void p7_end(int status)
{
    struct file *f;

    _flush(STDOUT);
    while ((f = p7_open) != 0) { p7_open = f->next; p7_closef(f); }
    _exit(status);
}

void p7_done(void) { p7_end(0); }
void p7_halt(int n) { p7_end(n); }

/* the system could not read or write: its error ends the program. But a signal that basic.c catches is no error */
void p7_ioerr(void)
{
    if (!p7_catch || errno > 3) p7_end(errno);
    STDOUT->_flag &= ~_ERR;
}

/* case and mod: the program itself finds the error */
void p7_err(int n) { _fail(n); }

/* no constant of a case statement is the value; a pointer that is nil */
void p7_caserr(void) { _fail(E_CASE); }
void p7_nilerr(void) { _fail(4); }

/* a mod b as ISO 7185 wants it: b must be positive, and the result is not negative */
int p7_mod(int b, int a)
{
    if (b <= 0) _fail(b ? E_MOD : 3);
    a %= b;
    return a < 0 ? a + b : a;
}
