/* For BASIC's prompt (../../../basic/docs/design.md): blocks of 8K outside of the program's 64K, a program that runs as a child and
 * can pause, signals, and files whose errors do not end the program */
#include "rt.h"
#include <os9.h>
#include <errno.h>
#define F_ALLRAM 0x39
#define F_MAPBLK 0x4f
#define F_DELRAM 0x51
#define NWIN (*(uchar *)0x16)                   /* the engine's (engine/defs.asm): how many windows for pages; */
#define CODE (*(unsigned *)0x13)                /* the block of the first page; */
#define HLIM (*(unsigned *)5)                   /* the stack must stay above */

char *_params(void);
int _far(int put, int block, unsigned at, char *p, int n, int spare);
int p7_wait(uchar *g);

static struct registers r;
static int child;
static uchar spare;                             /* a second window for a program that has one, for _far */

static void flushed(void) { if (_flush(STDOUT)) p7_ioerr(); }

int p7_blknew(int n)
{
    r.rg_b = n;
    return _os9(F_ALLRAM, &r) < 0 ? 0 : r.rg_a << 8 | r.rg_b;
}

void p7_blkfree(int n, int b) { r.rg_b = n; r.rg_x = b; _os9(F_DELRAM, &r); }

static void copy(int put, int b, int at, char *p, int n)
{
    if (NWIN < 2 && !spare) {
        r.rg_x = CODE; r.rg_b = 1;
        if (_os9(F_MAPBLK, &r) < 0 || r.rg_u >= 0xe000u) _fail(E_MEMORY);
        spare = r.rg_u >> 8;
    }
    if (_far(put, b, at, p, n, spare)) _fail(E_MEMORY);
}

void p7_blkget(int n, int i, char *p, int at, int b) { copy(0, b, at, p + i, n); }
void p7_blkput(int n, int i, char *p, int at, int b) { copy(1, b, at, p + i, n); }

/* from now on a signal does not end the program: it is kept in p7_sig[0], and one from 128 on, a child's that pauses, in p7_sig[1].
 * Which one came, or 0 */
int p7_breaks(void)
{
    static const char code[] = { 0x5d, 0x2b, 3, 0xe7, 0xc4, 0x3b, 0xe7, 0x41, 0x3b };   /* tstb  bmi *+5  stb ,u  rti  stb 1,u  rti */
    int k = p7_sig[0];

    p7_sig[0] = 0;
    if (!p7_catch) {
        p7_catch = 1;
        r.rg_x = (unsigned)code; r.rg_u = (unsigned)p7_sig;
        _os9(F_ICPT, &r);
    }
    return k;
}

/* until the child ends: its status; or it pauses: 1000 */
static int waits(void)
{
    int k;

    for (;;) {
        if (p7_sig[1]) return 1000;
        if (p7_sig[0]) {                        /* Break goes to the child if it came here */
            r.rg_a = child; r.rg_b = p7_sig[0]; p7_sig[0] = 0;
            _os9(F_SEND, &r);
        }
        k = p7_wait(p7_sig);
        if (k < 0) return k;
        if (k && p7_sig[2] == child) { child = 0; return p7_sig[3]; }
    }
}

/* a program, a blank and its parameters, up to a CR ('\n' here). Below 0 if it could not start */
int p7_runit(char *line)
{
    char *p = line, *q;

    flushed();
    while (*p++ != ' ') ;
    for (q = p; *q++ != '\n'; ) ;
    p7_sig[1] = 0;                              /* (before: its signal can be here before we go on) */
    r.rg_a = 0x11; r.rg_b = 0; r.rg_x = (unsigned)line; r.rg_y = q - p; r.rg_u = (unsigned)p;
    if (_os9(F_FORK, &r) < 0) return -errno;
    child = r.rg_a;
    return waits();
}

/* the child goes on */
int p7_goon(int n)
{
    p7_sig[1] = 0;
    r.rg_a = child; r.rg_b = 128;
    _os9(F_SEND, &r);
    return waits();
}

int p7_myid(void) { _os9(F_ID, &r); return r.rg_a; }

/* the system call what, I$Read and the like: how many bytes, or the error, below 0 */
int p7_osio(int n, int i, char *p, int path, int what)
{
    flushed();
    r.rg_a = path; r.rg_x = (unsigned)(p + i); r.rg_y = n;
    return _os9(what, &r) < 0 ? -errno : r.rg_y;
}

/* a path to read from a file, how 0, or to write it anew, 1; an error is below 0 */
int p7_fopen(int i, char *p, int how)
{
    p += i;
    r.rg_a = 1;
    if (!how) { if (*p == '@') { p++; r.rg_a = 5; } }           /* (@: in the execution directory) */
    else {
        r.rg_a = 2; r.rg_b = 0x0b; r.rg_x = (unsigned)p;
        if (_os9(I_CREATE, &r) >= 0) return r.rg_a;
        if (errno != EEXIST) return -errno;
        r.rg_a = 2;
    }
    r.rg_x = (unsigned)p;
    if (_os9(I_OPEN, &r) < 0) return -errno;
    if (how) p7_empty(r.rg_a);
    return r.rg_a;
}

int p7_stkleft(void) { char here; return (unsigned)&here - HLIM; }

/* what the program was started with */
void p7_cmdline(int i, char *p) { memcpy(p + i, _params(), 80); }
