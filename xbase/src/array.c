/* Arrays: DECLARE and the functions for them. All that have one share it; the last one frees it */
#include "xb.h"
#include "codes.h"
#include "table.h"
#include "prog.h"

struct value *newarray(struct value *v, i32 rows, i32 cols)
{
    i32 n = rows * (cols ? cols : 1);
    int k;
    struct array *a;

    if (rows < 1 || cols < 0 || rows > 2000 || cols > 2000 || n > 2000) error(E_SUBSCRIPT);
    a = malloc(sizeof *a + (int)n * sizeof(struct value));
    if (!a) error(E_MEMORY);
    a->refs = 0; a->rows = (int)rows; a->cols = (int)cols;
    for (k = 0; k < (int)n; k++) { a->v[k].t = 'U'; a->v[k].len = a->v[k].dec = 0; }
    v->t = 'A'; v->len = v->dec = 0; v->u.a = a;
    return v;
}

struct value *element(struct value *v, struct value *index, int n)
{
    struct array *a = v->u.a;
    int i, j = 1;

    if (v->t != 'A' || n != (a->cols ? 2 : 1)) error(E_SUBSCRIPT);
    if (!NUMERIC(index) || (n == 2 && !NUMERIC(index + 1))) error(E_SUBSCRIPT);
    i = integer(index);
    if (n == 2) j = integer(index + 1);
    if (i < 1 || i > a->rows || j < 1 || (n == 2 && j > a->cols)) error(E_SUBSCRIPT);
    return a->v + (n == 2 ? (i - 1) * a->cols + j - 1 : i - 1);
}

/* the part that is meant by arguments k and k + 1 */
static void part(struct value *a, int n, int k, int size, int *from, int *to)
{
    *from = n > k ? integer(a + k) - 1 : 0;
    if (*from < 0) *from = 0;
    *to = n > k + 1 ? *from + integer(a + k + 1) : size;
    if (*to > size || *to < 0) *to = size;
}

static int before(struct value *a, struct value *b)     /* those without a value are last */
{
    if (a->t == 'U') return 0;
    if (b->t == 'U') return 1;
    return order(a, b) < 0;
}

int arrayfunction(int f, struct value *a, int n)
{
    struct array *r, *q;
    struct value v, *e;
    int k, j, size, from, to;

    if (f < F_ACOPY || f > F_ASORT) return 0;
    if (a->t != 'A') error(E_ARGUMENT);
    r = a->u.a; e = r->v; size = r->rows * (r->cols ? r->cols : 1);
    switch (f) {
    case F_AFILL:
        part(a, n, 2, size, &from, &to);
        for (k = from; k < to; k++) setvalue(e + k, a + 1);
        break;
    case F_ADEL: case F_AINS:
        k = integer(a + 1) - 1;
        if (k < 0 || k >= size) break;
        j = f == F_ADEL ? k : size - 1;
        freevalue(e + j);
        if (f == F_ADEL) memmove(e + k, e + k + 1, (size - 1 - k) * sizeof v); else memmove(e + k + 1, e + k, (size - 1 - k) * sizeof v);
        e[f == F_ADEL ? size - 1 : k].t = 'U';
        break;
    case F_ASCAN:
        part(a, n, 2, size, &from, &to);
        for (k = from, j = 0; k < to; k++)
            if ((e[k].t == a[1].t || (NUMERIC(e + k) && NUMERIC(a + 1))) && e[k].t != 'A' && e[k].t != 'U' && !order(e + k, a + 1)) { j = k + 1; break; }
        whole(a, (i32)j);
        break;
    case F_ASORT:
        part(a, n, 1, size, &from, &to);
        for (k = from + 1; k < to; k++) {               /* (short ones are the usual ones) */
            for (v = e[k], j = k; j > from && before(&v, e + j - 1); j--) ;
            if (j < k) { memmove(e + j + 1, e + j, (k - j) * sizeof v); e[j] = v; }
        }
        break;
    case F_ACOPY:
        if (a[1].t != 'A') error(E_ARGUMENT);
        q = a[1].u.a;
        part(a, n, 2, size, &from, &to);
        j = n > 4 ? integer(a + 4) - 1 : 0;
        size = q->rows * (q->cols ? q->cols : 1);
        for (k = from; k < to && j >= 0 && j < size; k++, j++) setvalue(q->v + j, e + k);
        *a = a[1];
        break;
    case F_AFIELDS:                     /* the names, types, widths, decimals of the fields */
        for (j = 0; j < n; j++) {
            if (a[j].t == 'U') continue;
            if (a[j].t != 'A') error(E_ARGUMENT);
            q = a[j].u.a;
            for (k = 0; here && k < here->fields && k < q->rows * (q->cols ? q->cols : 1); k++) {
                struct field *g = here->f + k;
                if (j < 2) { v.t = 'C'; v.dec = 0; v.u.s = j ? (char *)&g->type : g->name->name; v.len = j ? 1 : strlen(v.u.s); }
                else whole(&v, (i32)(j == 2 ? g->len : g->dec));
                setvalue(q->v + k, &v);
            }
        }
        whole(a, here ? (i32)here->fields : 0L);
        break;
    }
    return 1;
}
