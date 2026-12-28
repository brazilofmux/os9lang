/* What Pascal's programs need when they run on crun: see ../../../docs/one-runner.md. The program calls these functions with
 * the arguments in the order in which p7 pushes them, so C has the last one first */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef unsigned char uchar;

/* a file variable: 22 bytes, then its element (p7 makes the room). All 0: never opened */
struct file {
    FILE f;                     /* _path 0 and FTEMP: a temporary file that has all its text in the buffer still */
    uchar mode;                 /* 0 closed, 1 for reading, 2 for writing */
    uchar state;                /* reading: 0 f^ not read yet, 1 there, 2 the end */
    int size;                   /* of an element */
    uchar eoln;                 /* text, reading: f^ stands for a line's end; writing: the last character when the buffer was emptied */
    uchar last;                 /* the last one read was a line's end, or none was; writing: f^ has a value for put */
    uchar arg;                  /* the parameter that names it, NAMED: name does, 0: nothing */
    uchar flag;
    char *name;                 /* also of a temporary file, once it is on the disk */
    struct file *next;          /* the next open one */
    union { int w; char b[2]; } elt;
};
#define NAMED 255
enum { FSTD = 1, FOPEN = 2, FTEMP = 4, FTEXT = 8, FEND = 16 };    /* FSTD: input or output; FEND: no more to read */

/* errors: up to 25 those of c/engine/errors.txt; from 32 on they are Pascal's own, in the order of c/engine/crunerr.asm */
enum { E_MEMORY = 9, E_INDEX, E_NIL = 12, E_NODISPOSE = 32, E_SET, E_LN, E_SQRT, E_ROUND, E_NOWRITE, E_NOREAD, E_PASTEND, E_CANNOT, E_DIGIT, E_BIGINT, E_TRUNC,
    E_PUT, E_WIDTH, E_FRACTION, E_UNWRITTEN, E_CASE, E_MOD, E_OVERFLOW, E_BIGREAL };

int _fail(int n);               /* the engine's: a run-time error where the program called us */
int _flush(FILE *f);
int _put(const char *s, int n, FILE *f);

/* the engine's, too: the file that is flushed before an error's message */
#define STDOUT (*(FILE **)0x43)

void p7_end(int status);
void p7_empty(int path);
void p7_ioerr(void);
void *p7_new(int n);
struct file *p7_wfile(struct file *f);
void p7_out(struct file *f, int c);
void p7_outs(struct file *f, const char *s, int n);
void p7_wrs(struct file *f, int n, const char *s, int w);
char *p7_dec(char *end, unsigned v);
void p7_fill(struct file *f);
void p7_pad(struct file *f, int n);
void p7_width(int w);
void p7_ondisk(struct file *f);
void p7_closerng(char *from, char *to);
void p7_closef(struct file *f);
void p7_openstd(struct file *f, int path);
void p7_there(struct file *f);
int p7_peek(struct file *f);
void p7_blanks(struct file *f);
extern struct file *p7_open;    /* the open files */
extern uchar p7_catch, p7_sig[4];       /* signals are kept in p7_sig: see basic.c */
