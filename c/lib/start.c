/* what comes before main, and after it */
#include <stdio.h>
#include <stdlib.h>
#include <errno.h>
#include <os9.h>

int _files(FILE *f, int *e);
char *_params(void);
int _exit(int status);
int _flush(FILE *f);
int main(int argc, char **argv);

int errno;
static char errbuf[64];
/* the engine's two buffers, at $0200 and $0300; one byte before what is read is for ungetc */
FILE _iob[FOPEN_MAX + 2] = {
    { 0, 0, (char *)0x02ff, 257, _READ, 0 },
    { 0, 0, (char *)0x0200, 255, _WRITE, 1 },
    { 0, 0, errbuf, sizeof errbuf, _WRITE, 2 }
};
static void (*ends[32])(void);
static int nends;

/* is path n a terminal, or a pipe? */
int _isline(int n)
{
    char opt[32];
    struct registers r;

    r.rg_a = n; r.rg_b = SS_OPT; r.rg_x = (unsigned)opt;
    if (_os9(I_GETSTT, &r) < 0) return 0;
    return opt[0] != 1;
}

int atexit(void (*f)(void))
{
    if (nends == 32) return -1;
    ends[nends++] = f;
    return 0;
}

void exit(int status)
{
    FILE *f;

    while (nends) (*ends[--nends])();
    for (f = _iob; f < _iob + FOPEN_MAX + 2; f++) if (f->_flag) _flush(f);
    _exit(status);
}

#define ARGS 40

void _start(void)
{
    static char *argv[ARGS + 1];
    int argc = 0, k;
    char *p = _params(), quote;

    _files(_iob, &errno);
    for (k = 0; k < 3; k++) if (_isline(k)) _iob[k]._flag |= _LINE;
    errno = 0;
    for (;;) {
        while (*p == ' ') p++;
        if (*p == '\n' || argc == ARGS) break;
        if (*p == '"' || *p == '\'') {
            quote = *p++;
            argv[argc++] = p;
            while (*p != quote && *p != '\n') p++;
        } else {
            argv[argc++] = p;
            while (*p != ' ' && *p != '\n') p++;
        }
        if (*p == '\n') { *p = 0; break; }
        *p++ = 0;
    }
    exit(main(argc, argv));
}
