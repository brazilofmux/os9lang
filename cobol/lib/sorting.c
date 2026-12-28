/* SORT, MERGE, RELEASE, RETURN. A key is made of all keys of a record: characters whose order is the one that is asked for */
#include "table.h"
#include "sort.h"
#include <setjmp.h>
#include <errno.h>

int cb_int(char *p, struct field *f);
int cb_statusof(int e);
extern jmp_buf cb_home;
extern int cb_failed;

static struct file *sorting = 0;        /* the one that is sorted; there is only one at a time. Its mode: OUTPUT: RELEASE, INPUT: RETURN */
static int nkeys;
static struct skey *keys;
static uchar *order;                    /* COLLATING SEQUENCE, or 0 */
static char *key = 0;

static void fail(char *s)
{
    fflush(stdout);
    fputs(s, stderr);
    exit(1);
}
static void failure(void)
{
    int e = errno, st = cb_statusof(cb_failed);

    if (e == 217) fail("SORT: there is too much to sort: a work file has too many pieces\n");
    if (st == 34) fail("SORT: the disk is full\n");
    if (st == 30 && !e) fail("SORT: there is no memory\n");
    fail(st == 35 || st == 37 ? "SORT: the work file cannot be made\n" : "SORT: an error of the disk\n");
}

static int binary(struct field *f) { return f->type == F_COMP || f->type == F_COMP5; }

static void makekey(char *rec)
{
    struct skey *k = keys;
    char *to = key, *first, *q, *p, d[MAXD + 1];
    int n, j, neg;

    for (n = nkeys; n; n--, k++) {
        struct field *f = k->f;

        first = q = to; p = rec + k->at;
        if (!ISNUM(f)) {
            memcpy(to, p, f->size); to += f->size;
            if (order) for (; q < to; q++) *q = order[*q & 255];
        } else if (binary(f)) {                 /* (the highest byte is the first one) */
            memcpy(to, p, f->size); to += f->size;
            if (f->flags & SIGNED) *q ^= 128;
        } else {
            neg = cb_get(d, p, f);
            if (neg) { for (j = 0; j < f->digits && d[j] == '0'; j++) ; if (j == f->digits) neg = 0; }
            *to++ = !neg;
            d[f->digits] = '0';
            for (j = 0; j < f->digits; j += 2) *to++ = (d[j] & 15) << 4 | (d[j + 1] & 15);
            if (neg) for (j = 1; j < to - q; j++) q[j] = ~q[j];
        }
        if (k->down) for (q = first; q < to; q++) *q = ~*q;
    }
}

static int keylength(void)
{
    int n = 0, k;

    for (k = 0; k < nkeys; k++) n += ISNUM(keys[k].f) && !binary(keys[k].f) ? 1 + (keys[k].f->digits + 1) / 2 : keys[k].f->size;
    return n;
}

static void begin(int n, struct skey *k, uchar *t, struct file *f)
{
    nkeys = n; keys = k; order = t;
    n = keylength();
    errno = 0; if (setjmp(cb_home)) failure();
    if (key) free(key);
    key = malloc(n);
    if (!key) fail("SORT: there is no memory\n");
    sr_begin(n, f ? cb_filename(f) : (char *)0);
}

void cb_sbegin(struct file *f, int n, struct skey *k, uchar *t)
{
    if (sorting) fail("SORT: another SORT is not finished\n");
    begin(n, k, t, f);
    sorting = f; f->mode = OUTPUT; f->eof = 0; f->last = 0;
}

static void put(char *rec, word n)
{
    makekey(rec);
    errno = 0; if (setjmp(cb_home)) failure();
    sr_put(key, rec, n);
}

void cb_srelease(struct file *f, word size)
{
    if (f != sorting || f->mode != OUTPUT) fail("RELEASE: this is not the INPUT PROCEDURE of a SORT\n");
    if (f->org != VARYING) { memset(f->rec + size, ' ', f->size - size); size = f->size; }
    else {
        if (f->dep) size = cb_int(f->dep, f->depf);
        if (size < f->least || size > f->size) fail("RELEASE: the record's length is wrong\n");
    }
    put(f->rec, size);
}

/* all are there */
void cb_smid(struct file *f)
{
    f->mode = INPUT;
    errno = 0; if (setjmp(cb_home)) failure();
    sr_end();
}

int cb_sreturn(struct file *f, int how)
{
    static struct field size = { F_COMP5, 0, 2, 5, 0, 0 };
    word n;

    if (f != sorting || f->mode != INPUT) fail("RETURN: this is not the OUTPUT PROCEDURE of a SORT\n");
    if (f->eof) return 1;
    errno = 0; if (setjmp(cb_home)) failure();
    if (!sr_next((char *)0, f->rec, &n)) { f->eof = 1; return 1; }
    f->last = n;
    if (f->dep) cb_number(f->dep, f->depf, (char *)&n, &size);
    return 0;
}

void cb_send(struct file *f)
{
    sr_done();
    f->mode = 0; sorting = 0;
}

/* USING: the record of file g, that was read */
void cb_sfrom(struct file *f, struct file *g)
{
    word n = g->org == VARYING ? g->last : g->size;

    if (n > f->size) n = f->size;
    memcpy(f->rec, g->rec, n);
    if (f->org != VARYING || n < f->least) { word m = f->org == VARYING ? f->least : f->size; memset(f->rec + n, ' ', m - n); n = m; }
    put(f->rec, n);
}

/* GIVING: the record for file g, and how long it is */
int cb_sgive(struct file *f, struct file *g)
{
    static struct field size = { F_COMP5, 0, 2, 5, 0, 0 };
    word n = f->last, m;

    if (n > g->size) n = g->size;
    m = g->org != VARYING ? g->size : n < g->least ? g->least : n;
    memcpy(g->rec, f->rec, n);
    memset(g->rec + n, ' ', m - n);
    if (g->dep) cb_number(g->dep, g->depf, (char *)&m, &size);
    return m;
}

int cb_isopen(struct file *f) { return f->mode != 0; }
void cb_taccess(struct file *f, int how) { ((struct table *)f->lin)->access = how; }

/* SORT of a table: n elements of so many bytes */
void cb_stable(char *p, word size, int n, int nk, struct skey *k, uchar *t)
{
    char *q;
    int j;
    word m;

    if (sorting) fail("SORT: another SORT is not finished\n");
    begin(nk, k, t, (struct file *)0);
    for (q = p, j = 0; j < n; j++, q += size) put(q, size);
    errno = 0; if (setjmp(cb_home)) failure();
    sr_end();
    while (sr_next((char *)0, p, &m)) p += size;
    sr_done();
}
