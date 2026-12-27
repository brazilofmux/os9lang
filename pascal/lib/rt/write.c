/* write and writeln, but for reals; page and put */
#include "rt.h"

struct file *p7_wfile(struct file *f)
{
    if (f->mode != 2) _fail(E_NOWRITE);
    return f;
}

/* one character; n of them. A temporary file has a place on the disk only when its buffer is full */
void p7_out(struct file *f, int c)
{
    if (f->flag & FTEMP && !f->f._path && f->f._n == f->f._size - 1) p7_ondisk(f);
    if (fputc(c, &f->f) == EOF) p7_ioerr();
}

void p7_outs(struct file *f, const char *s, int n)
{
    if (f->flag & FTEMP && !f->f._path) for (; n; n--) p7_out(f, *s++);
    else if (_put(s, n, &f->f) != n) p7_ioerr();
}

void p7_pad(struct file *f, int n) { for (; n > 0; n--) p7_out(f, ' '); }

void p7_width(int w) { if (w < 1) _fail(E_WIDTH); }

static void field(struct file *f, const char *s, int n, int w)
{
    p7_wfile(f);
    if (w > n) p7_pad(f, w - n);
    p7_outs(f, s, n);
}

void p7_wri(struct file *f, int w, int v)
{
    char b[6], *p = b + 6;
    unsigned u = v < 0 ? 0u - v : v;

    p7_width(w);
    do { *--p = u % 10 + '0'; u /= 10; } while (u);
    if (v < 0) *--p = '-';
    field(f, p, b + 6 - p, w);
}

void p7_wrs(struct file *f, int n, const char *s, int w)
{
    p7_width(w);
    field(f, s, n < w ? n : w, w);
}

void p7_wrb(struct file *f, int w, int b)
{
    if (b) p7_wrs(f, 4, "True", w); else p7_wrs(f, 5, "False", w);
}

void p7_wrc(struct file *f, int w, int c)
{
    p7_width(w);
    p7_wfile(f);
    p7_pad(f, w - 1);
    p7_out(f, c);
}

void p7_wln(struct file *f) { p7_out(p7_wfile(f), '\n'); }
void p7_page(struct file *f) { p7_out(p7_wfile(f), 12); }

void p7_put(struct file *f)
{
    p7_wfile(f);
    if (!f->last) _fail(E_PUT);
    f->last = 0;
    if (f->flag & FTEXT || f->size == 1) p7_out(f, f->elt.b[1]);     /* one byte: a word's low one */
    else p7_outs(f, f->elt.b, f->size);
}
