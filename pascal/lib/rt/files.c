/* reset and rewrite, and what becomes of files */
#include "rt.h"
#include <os9.h>
#include <errno.h>

char *_params(void);

static struct registers r;
static uchar temps;                             /* the last temporary file's number */

static int os9(int what, int a, int b, char *x)
{
    r.rg_a = a; r.rg_b = b; r.rg_x = (unsigned)x;
    return _os9(what, &r);
}

static void onpath(struct file *f, int path)    /* not a disk file: a line at a time */
{
    char opt[32];

    f->f._path = path;
    f->f._flag = os9(I_GETSTT, path, SS_OPT, opt) < 0 || opt[0] != 1 ? _LINE : 0;
}

void p7_openstd(struct file *f, int path)
{
    onpath(f, path);
    if (path) { f->f._buf = (char *)0x0200; f->f._size = 255; f->f._flag |= _WRITE; }     /* the engine's buffers */
    else { f->f._buf = (char *)0x02ff; f->f._size = 257; f->f._flag |= _READ | _LINE; }   /* never more than a line: the rest may be for others */
    f->flag = FSTD | FTEXT;
    f->mode = path + 1;
    f->last = !path;
}

/* close f, if it is open */
void p7_closef(struct file *f)
{
    int path = f->f._path, bad = 0;

    if (!(f->flag & FOPEN)) return;
    f->flag &= ~FOPEN;
    if (path) {
        if (f->mode == 2 && _flush(&f->f)) bad = errno;
        os9(I_CLOSE, path, 0, 0);
    }
    f->mode = 0;
    if (f->flag & FTEMP && path) { os9(I_DELETE, 2, 0, f->name); free(f->name); f->name = 0; f->f._path = 0; }
    if (bad) { errno = bad; p7_ioerr(); }
}

static void unlist(struct file *f)
{
    struct file **p;

    for (p = &p7_open; *p; p = &(*p)->next) if (*p == f) { *p = f->next; return; }
}

static void unname(struct file *f)
{
    if (f->arg == NAMED) { f->arg = 0; free(f->name); f->name = 0; }
}

/* storage is about to be something else: the files in it are closed, and what they had is free */
void p7_closerng(char *from, char *to)
{
    struct file *f, *n;

    for (f = p7_open; f; f = n) {
        n = f->next;
        if ((char *)f < from || (char *)f >= to) continue;
        unlist(f);
        p7_closef(f);
        unname(f);
        free(f->f._buf);
        f->f._buf = 0;
    }
}

/* files in a routine's variables, made and gone */
void p7_finit(int n, char *p) { memset(p, 0, n); }
void p7_fcls(int n, char *p) { p7_closerng(p, p + n); }

/* parameter k names it */
void p7_fbind(int k, struct file *f) { f->arg = k; }

/* the string names it, without the blanks at its end */
void p7_fname(struct file *f, int n, char *s)
{
    unname(f);
    while (n && s[n - 1] == ' ') n--;
    if (!n) _fail(E_CANNOT);
    f->name = p7_new(n + 1);
    memcpy(f->name, s, n);
    f->name[n] = '\n';
    f->arg = NAMED;
}

/* word k after the program's name; 0 if there is none */
static char *word(int k)
{
    char *p = _params();

    for (; k; k--) {
        while (*p != ' ' && *p != '\n') p++;
        while (*p == ' ') p++;
    }
    return *p == '\n' ? 0 : p;
}

/* path's file, which is at its beginning, gets size 0. (It must be there first: RBF can lose track of its sector otherwise) */
void p7_empty(int path)
{
    r.rg_u = 0;
    os9(I_SEEK, path, 0, 0);
    r.rg_u = 0;
    os9(I_SETSTT, path, SS_SIZE, 0);
}

/* temporary file f goes to the disk: p7t, the process and a number */
void p7_ondisk(struct file *f)
{
    static const char hex[] = "0123456789abcdef";
    char *p = p7_new(9);

    strcpy(p, "p7t");
    os9(F_ID, 0, 0, 0);
    p[3] = hex[r.rg_a >> 4]; p[4] = hex[r.rg_a & 15];
    p[7] = '\n'; p[8] = 0;
    do {
        temps++;
        p[5] = hex[temps >> 4]; p[6] = hex[temps & 15];
        if (os9(I_CREATE, 3, 3, p) >= 0) { f->name = p; f->f._path = r.rg_a; return; }
    } while (errno == EEXIST);
    _fail(E_CANNOT);
}

/* it is open, on a path or as a temporary file */
static void opened(struct file *f, int flag)
{
    f->flag = flag | FOPEN;
    f->next = p7_open;
    p7_open = f;
    if (!f->f._buf) f->f._buf = p7_new(257);
}

static void ready(struct file *f, int size, int text, int writing)
{
    int path = -1, keep = 0;
    char *name = 0;

    if (f->flag & FSTD) {                       /* unless it has been given a name nothing is taken back */
        if (!f->arg) {
            if (f->mode != writing + 1) _fail(writing ? E_NOWRITE : E_NOREAD);
            return;
        }
        if (f->mode == 2) _flush(&f->f);
    }
    if (f->arg) name = f->arg == NAMED ? f->name : word(f->arg);
    if (name) {
        p7_closef(f);
        unlist(f);
        if (writing) {                          /* the owner's to read and write, others' to read */
            if (os9(I_CREATE, 2, 0x0b, name) >= 0) path = r.rg_a;
            else if (errno == EEXIST && os9(I_OPEN, 2, 0, name) >= 0) p7_empty(path = r.rg_a);
        } else if (os9(I_OPEN, *name == '@' ? 5 : 1, 0, *name == '@' ? name + 1 : name) >= 0) path = r.rg_a;
        if (path < 0) _fail(E_CANNOT);
        onpath(f, path);
        opened(f, 0);
    } else if (!(f->flag & FOPEN)) {
        if (!writing) _fail(E_UNWRITTEN);
        f->f._path = f->f._flag = 0;
        opened(f, FTEMP);
    } else {
        f->flag &= ~FEND;
        if (!f->f._path) {                      /* still in its buffer */
            if (!writing) keep = f->mode == 2 ? f->f._n : (int)(f->f._p - f->f._buf) + f->f._n;
        } else {
            if (f->mode == 2 && _flush(&f->f)) p7_ioerr();
            r.rg_u = 0;
            if (writing) p7_empty(f->f._path);
            else if (os9(I_SEEK, f->f._path, 0, 0) < 0) p7_ioerr();
        }
    }
    f->f._flag = (f->f._flag & _LINE) | (writing ? _WRITE : _READ | (keep ? _IN : 0));
    f->f._size = writing ? 256 : 257;
    f->f._n = keep;
    f->f._p = f->f._buf;
    f->state = f->eoln = 0;
    f->size = size;
    f->flag = (f->flag & ~FTEXT) | (text ? FTEXT : 0);
    f->mode = writing + 1;
    f->last = !writing;
}

void p7_reset(int text, int size, struct file *f) { ready(f, size, text, 0); }
void p7_rwrt(int text, int size, struct file *f) { ready(f, size, text, 1); }
