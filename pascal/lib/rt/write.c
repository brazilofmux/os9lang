/* write and writeln, but for reals; page and put */
#include "rt.h"

struct file *p7_wfile(struct file *f)
{
    if (f->mode != 2) _fail(E_NOWRITE);
    return f;
}

/* one character; n of them. These are the slow ways: when the buffer is not in use yet, or gets full, or for a terminal; ops.asm has the
 * others. A temporary file has a place on the disk only when its buffer is full */
void p7_outslow(struct file *f, int c)
{
    if (f->flag & FTEMP && !f->f._path && f->f._n == f->f._size - 1) p7_ondisk(f);
    if (fputc(c, &f->f) == EOF) p7_ioerr();
    f->eoln = c;
}

void p7_outsslow(struct file *f, const char *s, int n)
{
    if (f->flag & FTEMP && !f->f._path) for (; n; n--) p7_out(f, *s++);
    else if (_put(s, n, &f->f) != n) p7_ioerr();
    else if (n) f->eoln = s[n - 1];
}

void p7_pad(struct file *f, int n)
{
    for (; n > 16; n -= 16) p7_outs(f, "                ", 16);
    if (n > 0) p7_outs(f, "                ", n);
}

void p7_width(int w) { if (w < 1) _fail(E_WIDTH); }

void p7_wrislow(struct file *f, int w, int v)
{
    char b[24], *p;

    if (w < 1) _fail(E_WIDTH);
    if (f->mode != 2) _fail(E_NOWRITE);
    p = p7_dec(b + 24, v < 0 ? 0u - v : v);
    if (v < 0) *--p = '-';
    if (w > 24) p7_pad(f, w - 24);
    v = p - b;
    w = 24 - w;
    if (w < 0) w = 0;
    for (; v > w; v--) *--p = ' ';
    p7_outs(f, p, b + 24 - p);
}

void p7_wrsslow(struct file *f, int n, const char *s, int w)
{
    if (w < 1) _fail(E_WIDTH);
    if (f->mode != 2) _fail(E_NOWRITE);
    if (w > n) p7_pad(f, w - n);
    p7_outs(f, s, n < w ? n : w);
}

void p7_wrb(struct file *f, int w, int b)
{
    if (b) p7_wrs(f, 4, "True", w); else p7_wrs(f, 5, "False", w);
}

void p7_wrcslow(struct file *f, int w, int c)
{
    p7_width(w);
    p7_wfile(f);
    p7_pad(f, w - 1);
    p7_out(f, c);
}

void p7_wlnslow(struct file *f) { if (f->mode != 2) _fail(E_NOWRITE); p7_out(f, '\n'); }

/* a line that is not ended is (ISO 7185, 6.9.5). The last character is in the buffer, or eoln has it: a buffer is emptied only by the slow
 * ways above, and by reading (read.c) */
void p7_page(struct file *f)
{
    int c = '\n', n = p7_wfile(f)->f._n;

    if (f->f._flag & _OUT) c = n ? f->f._buf[n - 1] : (char)f->eoln;
    if (c != '\n' && c != 12) p7_out(f, '\n');
    p7_out(f, 12);
}

void p7_putslow(struct file *f)
{
    p7_wfile(f);
    if (!f->last) _fail(E_PUT);
    f->last = 0;
    if (f->flag & FTEXT || f->size == 1) p7_out(f, f->elt.b[1]);     /* one byte: a word's low one */
    else p7_outs(f, f->elt.b, f->size);
}
