/* A field that is typed in: what each key does. The rules are those of Micro Focus's ADIS, as github.com/brazilofmux/slow32-public has them
 * (cobol/libcob/scredit.h, which this follows; docs/adis-observed.md there), but that numbers are typed as one writes them */
#include "cb.h"
#include "edit.h"

struct edit ed;
uchar ed_inserting = 0;
#define e (&ed)

/* ---- the picture */
void ed_field(struct field *f)
{
    char *p = f->pic;
    int c = 0, n = 0, k;

    memset((char *)e, 0, sizeof ed);
    e->point = -1;
    if (f->type == F_NED) {             /* cob1 made a program of it: see num.asm */
        e->number = 1;
        if (p[1] == '+' || p[1] == '-') e->sign = 1;
        for (p += 2; *p; p++) switch (*p) {
        case 1: case 2: case 3: if (n < WIDE) e->col[n++] = c; c++; break;
        case 4: case 7: case 8: c++; p++; break;
        case 5: case 6: e->point = c++; break;
        case 9: c++; break;
        case 11: case 12: c++; e->sign = 1; break;
        case 13: c += 2; p += 2; e->sign = 1; break;
        }
    } else if (ISNUM(f)) {
        e->number = 1;
        if (f->flags & SEPARATE) { e->sign = 1; if (f->flags & LEADING) c = 1; }
        while (n < f->digits) e->col[n++] = c++;
        if (e->sign && !(f->flags & LEADING)) c++;
    } else if (f->type == F_ANED) {
        for (; (k = *p) != 0 && c < WIDE; p++, c++) {
            if (k == 'B') e->lit[c] = ' ';
            else if (k == '0' || k == '/' || k == ',') e->lit[c] = k;
            else { e->kind[n] = k; e->col[n++] = c; }
        }
    } else for (k = f->type == F_ALPHA ? 'A' : 'X'; c < f->size && c < WIDE; c++) { e->kind[n] = k; e->col[n++] = c; }
    e->wide = c < WIDE ? c : WIDE;
    e->n = n;
    if (e->number) { k = n - f->scale; e->ints = k < 0 ? 0 : k > n ? n : k; }
}

int ed_len(void)
{
    int n = e->n;

    while (n && e->d[n - 1] == ' ') n--;
    return e->end > n ? e->end : n;
}

int ed_zero(void)
{
    int k;

    for (k = 0; k < e->n; k++) if (e->d[k] != '0') return 0;
    return 1;
}

/* FULL: nothing at all, or the first and the last place filled. Of a number: 0, or a digit in every place */
int ed_isfull(void)
{
    if (e->number) return ed_zero() || !e->ints || e->d[0] != '0';
    return !ed_len() || (e->d[0] != ' ' && e->d[e->n - 1] != ' ');
}

void ed_enter(int atend)
{
    int n;

    memcpy(e->was, e->d, WIDE);
    e->nback = e->nover = e->off = e->frac = e->pos = e->end = 0;
    if (!e->number) {
        if (atend) { n = ed_len(); e->pos = n < e->n ? n : e->n - 1; }
        return;
    }
    for (n = 0; n < e->ints && e->d[n] == '0'; n++) ;
    e->lead = e->waslead = n;
    e->wasneg = e->neg;
    e->fresh = 1;
    e->pos = e->ints;                   /* on the point */
    if (e->n == e->ints) { if (!n && e->ints) { e->pos--; e->off = 1; } }
    else if (!e->ints) e->frac = 1, e->pos = 0;
    else if (atend) { e->frac = 1; e->pos = e->n - e->ints - 1; }
}

int ed_cursor(void)
{
    if (!e->n) return 0;
    if (!e->number) return e->col[e->pos];
    if (e->frac) return e->col[e->ints + e->pos];
    if (e->pos < e->ints) return e->col[e->pos];
    return e->point >= 0 ? e->point : e->col[e->ints - 1];
}

/* ---- text */
static int fits(int kind, int c)
{
    if (c < 32 || c > 126) return 0;
    if (kind == 'A') return c == ' ' || (c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z');
    if (kind == '9') return c == ' ' || (c >= '0' && c <= '9');
    return 1;
}

static void keepback(void) { if (e->nback < WIDE) e->back[e->nback++] = e->d[e->pos]; }

/* closes up over the place at; the last one gets what was pushed out. -1: something would come where it cannot be. 1: something came */
static int closeup(int at)
{
    int k, had = e->nover != 0, c = had ? e->over[e->nover - 1] : ' ';

    for (k = at + 1; k < e->n; k++) if (!fits(e->kind[k - 1], e->d[k])) return -1;
    if (!fits(e->kind[e->n - 1], c)) return -1;
    memmove(e->d + at, e->d + at + 1, e->n - 1 - at);
    e->d[e->n - 1] = c;
    if (had) e->nover--;
    return had;
}

static int textkey(int what, int c)
{
    int last = e->n - 1, n = ed_len(), off = e->off, k;

    if (last < 0) return E_NO;
    e->off = 0;
    switch (what) {
    case K_CHAR:
        if (!fits(e->kind[e->pos], c) || (c == ' ' && e->kind[e->pos] == '9')) { e->off = off; return E_NO; }
        if (ed_inserting) {
            for (k = e->pos; k < last; k++) if (!fits(e->kind[k + 1], e->d[k])) { e->off = off; return E_NO; }
            if (n == e->n && e->nover < WIDE) e->over[e->nover++] = e->d[last];
            memmove(e->d + e->pos + 1, e->d + e->pos, last - e->pos);
            e->d[e->pos] = c;
            e->end = n < e->n ? n + 1 : n;
        } else { keepback(); e->d[e->pos] = c; }
        if (e->end <= e->pos) e->end = e->pos + 1;
        if (e->pos < last) { e->pos++; return E_OK; }
        e->off = 1;
        return E_FULL;
    case K_LEFT:
        if (!e->pos) return E_PREV;
        e->pos--;
        return E_OK;
    case K_RIGHT:
        if (off || e->pos >= n) { e->off = off; return E_NEXT; }
        if (e->pos == last) { e->off = 1; return E_OK; }
        e->pos++;
        return E_OK;
    case K_END:
        if (off || e->pos >= n) { e->off = off; return E_LAST; }
        e->pos = n > last ? last : n;
        return E_OK;
    case K_BACK:
        if (!off) { if (!e->pos) return E_NO; e->pos--; }
        if (ed_inserting) {
            k = closeup(e->pos);
            if (k < 0) { if (!off) e->pos++; e->off = off; return E_NO; }
            if (!k) e->end = n ? n - 1 : 0;
        } else {
            e->d[e->pos] = e->nback ? e->back[--e->nback] : ' ';
            if (!fits(e->kind[e->pos], e->d[e->pos])) e->d[e->pos] = ' ';
            if (e->pos + 1 >= n) e->end = e->pos;
        }
        return E_OK;
    case K_DEL:
        if (e->pos >= n) return E_NO;
        c = e->d[e->pos];
        k = closeup(e->pos);
        if (k < 0) return E_NO;
        if (e->nback < WIDE) e->back[e->nback++] = c;
        if (!k) e->end = n - 1;
        e->off = off;
        return E_OK;
    case K_INS:
        ed_inserting = !ed_inserting;
        return E_OK;
    case K_CLEAR:
        e->pos = 0;
        off = 0;
        /* and on */
    case K_CLEAREND:
        for (k = e->pos; k < n; k++) if (e->nback < WIDE) e->back[e->nback++] = e->d[k];
        memset(e->d + e->pos, ' ', e->n - e->pos);
        e->end = e->pos; e->nover = 0;
        e->off = off;
        return E_OK;
    case K_UNDO:
        memcpy(e->d, e->was, e->n);
        e->pos = e->end = e->nover = 0;
        return E_OK;
    }
    return E_NO;
}

/* ---- numbers */
static void toright(int n) { memmove(e->d + 1, e->d, n); e->d[0] = '0'; if (e->lead < e->ints) e->lead++; }     /* n digits move, 0 comes in front */

static int numberkey1(int what, int c)
{
    int ni = e->ints, nf = e->n - ni, off = e->off;
    char *fd = e->d + ni;

    e->off = 0;
    switch (what) {
    case K_CHAR:
        if (e->frac) {
            fd[e->pos] = c;
            if (e->pos < nf - 1) { e->pos++; return E_OK; }
            e->off = 1;
            return E_FULL;
        }
        if (e->pos < ni) {
            e->d[e->pos] = c;
            if (e->pos < e->lead) e->lead = e->pos;
            e->pos++;
        } else if (e->lead) {                   /* on the point: the others go to the left */
            memmove(e->d, e->d + 1, ni - 1);
            e->d[ni - 1] = c;
            e->lead--;
        } else if (!nf && ni) { e->d[ni - 1] = c; return E_FULL; }
        else return E_NO;
        if (e->pos == ni && !e->lead && nf) { e->frac = 1; e->pos = 0; }        /* no more has room before the point */
        return E_OK;
    case '.':
        if (e->frac) { e->off = off; return E_NO; }
        if (e->pos < ni) {                      /* what is left of the cursor goes to the point */
            c = e->pos + (off ? 1 : 0) - e->lead;
            if (c < 0) c = 0;
            memmove(e->d + ni - c, e->d + e->lead, c);
            memset(e->d, '0', ni - c);
            e->lead = ni - c;
        }
        if (nf) { e->frac = 1; e->pos = 0; } else { e->pos = ni - 1; e->off = 1; }
        return E_OK;
    case '-': case '+':
        e->neg = what == '-';
        e->off = off;
        return E_OK;
    case K_LEFT:
        if (e->frac) {
            if (e->pos) { e->pos--; return E_OK; }
            if (!ni) return E_PREV;
            e->frac = 0; e->pos = ni;
            return E_OK;
        }
        if (e->pos > e->lead) { e->pos--; return E_OK; }
        return E_PREV;
    case K_RIGHT:
        if (e->frac) {
            if (e->pos < nf - 1) { e->pos++; return E_OK; }
            e->off = 1;
            return off ? E_NEXT : E_OK;
        }
        if (e->pos < ni) { e->pos++; return E_OK; }
        if (nf) { e->frac = 1; e->pos = 0; return E_OK; }
        e->off = off;
        return E_NEXT;
    case K_END:
        if (nf) {
            if (e->frac && e->pos == nf - 1) return E_LAST;
            e->frac = 1; e->pos = nf - 1;
            return E_OK;
        }
        if (e->pos >= ni - 1) { e->off = off; return E_LAST; }
        e->pos = ni - 1;
        return E_OK;
    case K_BACK:
        if (e->frac) {
            if (off) { fd[e->pos] = '0'; return E_OK; }
            if (e->pos) { fd[--e->pos] = '0'; return E_OK; }
            if (!ni) return E_NO;
            e->frac = 0; e->pos = ni;
            return E_OK;
        }
        if (off && e->pos < ni) { toright(ni - 1); e->pos = ni; return E_OK; }
        if (e->pos == ni) {
            if (e->lead == ni || !ni) return E_NO;
            toright(ni - 1);
            return E_OK;
        }
        if (e->pos > e->lead) { e->d[--e->pos] = '0'; return E_OK; }
        return E_NO;
    case K_DEL:
        if (e->frac) { memmove(fd + e->pos, fd + e->pos + 1, nf - 1 - e->pos); fd[nf - 1] = '0'; return E_OK; }
        if (e->pos >= ni) return E_NO;
        toright(e->pos);
        e->pos++;
        if (e->point < 0 && !nf && e->pos >= ni) e->pos = ni - 1;
        return E_OK;
    case K_CLEAR:
        memset(e->d, '0', e->n);
        e->neg = 0; e->lead = ni; e->frac = 0; e->pos = ni;
        if (!ni) e->frac = 1, e->pos = 0;
        return E_OK;
    case K_CLEAREND:
        if (e->frac) memset(fd + e->pos, '0', nf - e->pos); else memset(e->d + e->pos, '0', e->n - e->pos);
        return E_OK;
    case K_UNDO:
        memcpy(e->d, e->was, e->n);
        e->neg = e->wasneg; e->pos = e->lead = e->waslead;
        e->frac = 0;
        if (!ni) e->frac = 1;
        return E_OK;
    }
    return E_NO;
}

static int numberkey(int what, int c)
{
    int v, off = e->off, at = e->pos, ni = e->ints, whole = ni && e->n == ni;

    if (what == '.' && whole) return E_NO;
    if ((what == '-' || what == '+') && !e->sign) return E_NO;
    if (e->fresh && (what == K_CHAR || what == '.' || what == K_BACK)) { numberkey1(K_CLEAR, 0); off = 0; at = e->pos; }
    if (what != '-' && what != '+') e->fresh = 0;
    if (what == K_CHAR && whole && !e->lead && off && at == ni - 1) return E_NO;       /* it is full */
    if (whole && e->point < 0 && at >= ni - 1) {        /* a whole number: the cursor is behind its digits, or on the last one */
        if (off && at == ni && what == K_BACK) { e->off = 0; return E_OK; }
        v = numberkey1(what, c);
        if (e->pos == ni) {
            if (at == ni && (what == K_RIGHT || what == K_END)) e->off = 1;
            else if (off && (what == K_CHAR || (at == ni && (what == K_DEL || what == K_CLEAREND)))) e->off = 1;
        }
    } else v = numberkey1(what, c);
    if (!e->frac && e->point < 0 && ni && e->pos == ni && !e->lead) {
        e->pos = ni - 1; e->off = 1;
        if (what == K_CHAR && v == E_OK) v = E_FULL;
    }
    return v;
}

int ed_key(int what, int c)
{
    int v;

    if (e->number) return numberkey(what, c);
    v = textkey(what, c);
    if (e->off && ed_len() < e->n) e->off = 0;
    return v;
}
