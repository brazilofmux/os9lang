/* read and readln, but for reals; get, f^, eof and eoln */
#include "rt.h"

/* the next byte of f, or -1 */
static int next(struct file *f)
{
    struct file *o = (struct file *)STDOUT;
    int c;

    if (f->f._n == 0 && (f->flag & FEND || (f->flag & FTEMP && !f->f._path))) return -1;
    if (!f->f._n && o->mode == 2 && o->f._n) o->eoln = o->f._buf[o->f._n - 1];      /* a question that goes out now: page wants to know */
    c = fgetc(&f->f);
    if (c >= 0) return c;
    if (f->f._flag & _ERR) p7_ioerr();
    f->flag |= FEND;
    return -1;
}

/* f^ there, unless it is the end. ops.asm has the usual case: text, and some of it in the buffer */
void p7_fillslow(struct file *f)
{
    int c, n, k;
    char *p;

    if (f->mode != 1) _fail(E_NOREAD);
    if (f->state) return;
    f->state = 1;
    if (f->flag & FTEXT) {
        c = next(f);
        if (c == '\n' || (c < 0 && !f->last)) { f->elt.w = ' '; f->eoln = f->last = 1; }  /* the last line gets an end if it has none */
        else if (c < 0) f->state = 2;
        else { f->elt.w = c; f->eoln = f->last = 0; }
        return;
    }
    p = f->elt.b;
    n = f->size;
    if (n == 1) *p++ = 0;                       /* one byte: a word's low one */
    while (n) {
        c = next(f);
        if (c < 0) { f->state = 2; return; }
        *p++ = c; n--;
        k = f->f._n;
        if (k > n) k = n;
        if (k) { memcpy(p, f->f._p, k); f->f._p += k; f->f._n -= k; p += k; n -= k; }
    }
}

void p7_there(struct file *f)
{
    p7_fill(f);
    if (f->state == 2) _fail(E_PASTEND);
}

void *p7_fbufslow(struct file *f)
{
    if (f->mode == 1) p7_fill(f); else if (f->mode == 2) f->last = 1;    /* it is being given a value */
    return f->elt.b;
}

int p7_eofslow(struct file *f)
{
    if (f->mode == 2) return 1;
    p7_fill(f);
    return f->state == 2;
}

int p7_eolnslow(struct file *f) { p7_there(f); return f->eoln; }
void p7_getslow(struct file *f) { p7_there(f); f->state = 0; }
int p7_rdcslow(struct file *f) { p7_there(f); f->state = 0; return f->elt.w; }
void p7_rdln(struct file *f) { do { p7_there(f); f->state = 0; } while (!f->eoln); }

/* the next character of the line, 0 at its end */
int p7_peekslow(struct file *f)
{
    p7_fill(f);
    return f->state == 1 && !f->eoln ? f->elt.w : 0;
}

/* past blanks and line ends */
void p7_blanks(struct file *f) { for (p7_there(f); f->elt.w == ' '; p7_there(f)) f->state = 0; }

int p7_rdi(struct file *f)
{
    unsigned v = 0, d;
    int neg, any = 0;

    p7_blanks(f);
    neg = f->elt.w == '-';
    if (neg || f->elt.w == '+') f->state = 0;
    for (; (d = p7_peek(f) - '0') < 10; any = 1) {
        if (v > 3276 || (v == 3276 && d > 7 + neg)) _fail(E_BIGINT);
        v = v * 10 + d;
        f->state = 0;
    }
    if (!any) _fail(E_DIGIT);
    return neg ? 0u - v : v;
}
