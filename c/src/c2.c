/* c2: makes code of what c1 wrote, for c3 to link.   c2 prog.p prog.o
 *
 * One function is in memory at a time. Its instructions become fewer: what cannot be reached goes, two
 * or three become one. ../../pascal/tools/pasm.py -C does the same; both must agree, byte for byte.
 * With NATIVE it is c2n: native.c makes 6309 code.   c2n [-f list] prog.p prog.o   (only what the list names)
 *
 * What c1 writes: ccP1, where the names begin (4 bytes; $7FFFFFFF: that is in the last 4 of the file); then operations, a byte and what ops.h says:
 *   file name: where the next functions are   proc number, name   endp the frame's size   data kind number   byte count bytes   str number, count
 *   (2 bytes), bytes: more of a variable with strings   bss number size
 * and the names: how many numbers there are, the file's name, pub or ext, G or P, number, name.
 *
 * What c3 reads: ccO1, where the index begins; the functions and variables, each followed by its
 * references (where in it, number of what is there: its address is to be added. +$8000: of a pointer to
 * a function; +$4000: see native.c) and its lines (where, line; VALUE for a line: from here to the next one rng is of values, not of indexes). The index: how many numbers, how many things are
 * needed in all, how long the names X and V are in all; for each function and variable its number, kind (1 function, +16 if it uses floats, +32: native.c, 2 data, 3 only room), size, and but for 3: how many references and lines,
 * where it is in the file (4 bytes), how many different things it needs, and these;
 * of a function the name, with a 0. Then the names:
 * 0, 0, then F (number, name: a file; the first is 0. A function of another one has that at the head of its lines, + $8000), P (others may use it), X or V (a function, a variable that is not here), number, name; and a 0.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef unsigned char uchar;

/* the engine's instructions, from 0; those of its second table, from 128; what is not one, from 200 */
#define L(name)
#define R(name, size)
#define X(n, message)
#define E(name, what) E_##name,
enum {
#include "codes.h"
    E_count };
#undef E
#undef L
#define E(name, what)
#define L(name) E_##name,
enum { E_second = 127,
#include "codes.h"
    E_end2 };
#undef L
#define L(name)
enum { E_con = 200, E_lag, E_lap, E_adi, E_adp,
    E_eq, E_ne, E_lt, E_le, E_gt, E_ge, E_ltu, E_leu, E_gtu, E_geu,
    E_flt, E_file, E_line, E_label, E_proc, E_endp, E_data, E_byte, E_zero, E_word, E_wordp, E_str, E_bss, E_pub, E_ext, E_end, E_txt, E_rngv };

#undef E
#define E(name, what) what,
static char *spec[] = {         /* the operands: b u a byte, w a word, r a jump, p a function */
#include "codes.h"
    0 };
#undef E
#define E(name, what)
#undef R
#define R(name, size) name,
static char *natives[] = {      /* the engine's functions */
#include "codes.h"
    0 };

/* c1's operations: which each is here, and what follows */
#define O(name, what) E_##name,
static uchar trans[] = { 0,
#include "ops.h"
    0 };
#undef O
#define O(name, what) what,
static uchar kinds[] = { 0,
#include "ops.h"
    0 };

/* An instruction, 9 bytes on the CoCo, as there can be thousands. s: the variable or function that is an operand, or a jump's label;
 * a and b: numbers, or what is added to the variable's address */
struct ins {
    uchar op;
    uchar flag;                 /* REACHED and FAR; HERE; the line's higher 5 bits */
    uchar low;                  /* the line's lower 8 */
    int s, a, b;
};
#define REACHED 1               /* as long as it is not known what can be: */
#define FAR 2                   /* or a jump goes there. Later: this is a long jump */
#define STATE 3
#define HERE 4                  /* there are labels here */
#define LINE 0xf8

#ifdef OS9
static int MAXI, MAXL = 500, MAXR = 700, MAXN = 500;    /* MAXI: what there is room for. More of the others with more memory */
#define STACK 2200              /* what must stay free, and for files */
#define MAXS 3000
#ifdef NATIVE
#define MAXX 1500
#define FEWX
#define CHOSEN 800
#else
static int MAXX = 5000;
#define FEWX MAXX = 1500;
#endif
char *_sbrk(int n);
#else
#define MAXI 20000
#define MAXL 6000
#define MAXR 20000
#define MAXN 20000
#define MAXS 60000
#define MAXX 60000
#define CHOSEN 20000
#endif

static struct ins *code;        /* and one more, for labels at the end */
static int n;                   /* how many */
static int *labpos;             /* where a label is */
static int *order;              /* the labels by their places; at last, in marklabels, the last one of each place is negative */
static int norder, lp;          /* how many; the next one when we go through the code */
static int labels, firstlab;    /* how many; the first one's number in c1's count */
static int *reloff, *relto;     /* references */
static int nrel;
static int *linoff, *linline;
static int nlin;
#define SRCS 32
static char *srcs[SRCS];        /* the files */
static int nsrc = 0, src = 0;
static uchar *about;            /* each number: 1 and more: a native function; TAKEN: by address; PUB */
#define TAKEN 64
#define PUB 128
static int *seen;               /* the last thing that needed it */
static int things;
static unsigned allneeds = 0, allnames = 0;
static int at = -1;             /* the place in what is being written, -1: nothing is */
static char *sbuf;              /* a variable with strings; and from the end down what txt copies */
static int slen = 0, snumber = 0, tlow = MAXS;
static uchar *xbuf;             /* the index, when it does not fit: the rest in xfile */
static int xlen = 0;
static FILE *xfile = 0;
static FILE *in, *out;
static char name[128];
static int line = 0, line0;     /* line0: where the function begins */
static uchar high5 = 0;         /* the line's higher bits, for flag */
static int again3 = 0;          /* 1, by -r: if a function is too long end with 3 and say nothing, cc has more memory */
static int flt;                 /* 16: the function uses floats */

static void fail(char *msg)
{
    fprintf(stderr, "c2: %s", msg);
    if (*name) fprintf(stderr, ": %s, before line %d", name, line);
    fprintf(stderr, "\n");
    exit(1);
}

static void toolong(char *msg)
{
    if (again3) exit(3);
    fail(msg);
}

static char *room(unsigned size)
{
    char *p = malloc(size);

    if (!p) fail("there is not enough memory");
    memset(p, 0, size);
    return p;
}

static int get2(void)
{
    int v = getc(in);

    v = (v & 255) << 8 | (getc(in) & 255);
#ifndef OS9
    if (v > 32767) v -= 65536;
#endif
    return v;
}

static void getname(char *s)
{
    int c, k = 0;

    while ((c = getc(in)) > 0) if (k < 127) s[k++] = c;
    s[k] = 0;
}

static void put2(int v)
{
    putc(v >> 8 & 255, out);
    putc(v & 255, out);
}

/* the file s: its number, without its folder */
static int source(char *s)
{
    char *p;
    int k;

    for (p = s; *p; p++) if (*p == '/') s = p + 1;
    for (k = 0; k < nsrc && strcmp(srcs[k], s) != 0; k++) ;
    if (k < nsrc) return k;
    if (nsrc == SRCS) return 0;
    return srcs[nsrc++] = strcpy(room(strlen(s) + 1), s), k;
}

#define VALUE 0xc000
static int values;              /* the last line in the list is VALUE */

/* the lines of a function begin; it may be in another file */
static void firstline(void)
{
    nlin = values = 0;
    if (src) { linoff[0] = 0; linline[nlin++] = src | 0x8000; }
}

/* a 16-bit number from what may be more, on a machine that has more */
static int fit(int v)
{
#ifndef OS9
    v &= 65535;
    if (v > 32767) v -= 65536;
#endif
    return v;
}

/* ------------------------------------------------------------- the index */
static void index1(int v)
{
    if (xlen == MAXX) {
        if (!xfile) xfile = tmpfile();
        if (!xfile || fwrite(xbuf, 1, xlen, xfile) != xlen) fail("cannot write");
        xlen = 0;
    }
    xbuf[xlen++] = v;
}

static void index2(int v)
{
    index1(v >> 8);
    index1(v);
}

/* thing number, whose references and lines are in the lists */
static void define(int number, int kind, int size, long at)
{
    int k, count = 0;

    index2(number); index1(kind); index2(size);
    if (kind == 3) return;
    index2(nrel); index2(nlin);
    index2((int)(at >> 16)); index2((int)at);
    for (k = 0; k < nrel; k++) if (seen[relto[k]] != number) { seen[relto[k]] = number; count++; }
    index2(count);
    allneeds += count;
    for (k = 0; k < nrel; k++) if (seen[relto[k]] == number) { seen[relto[k]] = 0; index2(relto[k]); }
    if ((kind & 15) == 1) { k = 0; do index1(name[k]); while (name[k++]); }
}

static void writelists(void)
{
    int k;

    for (k = 0; k < nrel; k++) { put2(reloff[k]); put2(relto[k]); }
    for (k = 0; k < nlin; k++) { put2(linoff[k]); put2(linline[k]); }
}

static void reference(int at, int number)
{
    if (nrel == MAXR) toolong("too many references");
    reloff[nrel] = at;
    relto[nrel++] = number;
}

/* the variable with strings is complete */
static void flush(void)
{
    if (!snumber) return;
    nrel = nlin = 0;
    define(snumber, 2, slen, ftell(out));
    fwrite(sbuf, 1, slen, out);
    snumber = slen = 0;
}

/* ------------------------------------------------- what cannot be reached goes */
static uchar jumps[256];        /* 1: it is one, 2: an end */
#define isjump(op) (jumps[op] & 1)

static void tables(void)
{
    int k;

    for (k = E_jmp; k <= E_nvge; k++) jumps[k] = 1;
    jumps[E_caseq] = 1;
    jumps[E_ret] = jumps[E_retf] = jumps[E_retl] = 2;
}

/* label l is at instruction k, behind all others */
static void setlabel(int l, int k)
{
    labpos[l] = k;
    order[norder++] = l;
    code[k].flag |= HERE;
}

static int labelat(int k)
{
    int j;

    for (j = norder; j && labpos[order[j - 1]] > k; j--) ;
    if (j && labpos[order[j - 1]] == k) return order[j - 1];
    if (labels == MAXL - 1) toolong("this function has too many jumps");
    memmove(order + j + 1, order + j, (norder - j) * sizeof(int));
    norder++;
    order[j] = ++labels;
    labpos[labels] = k;
    code[k].flag |= HERE;
    return labels;
}

/* the labels of instruction k are now at instruction to. (For all that have some, one after the other, from lp = 0 on) */
static void moved(int k, int to)
{
    int l;

    while (lp < norder) {
        l = order[lp];
        if (labpos[l] != k) return;
        labpos[l] = to;
        lp++;
    }
}

/* now the places are not needed any more: the last label at each is negative */
static void marklabels(void)
{
    int j;

    for (j = 0; j < norder; j++) if (j == norder - 1 || labpos[order[j]] != labpos[order[j + 1]]) order[j] = -order[j];
}

/* the line of i, which is less than 4096 from the function's first one */
static int lineof(struct ins *i)
{
    int d = ((i->flag & LINE) << 5 | i->low) - line0 & 8191;

    return line0 + (d > 4095 ? d - 8192 : d);
}

/* from k, with the constant *c on top if *has: where that ends; *has: the constant is still there */
static int follow(int k, int *has, int *c)
{
    int left, op;

    for (left = 40; left && k < n; left--) {
        op = code[k].op;
        if (op == E_jmp) k = labpos[code[k].s];
        else if (!*has) break;
        else if (op == E_jf) { k = *c ? k + 1 : labpos[code[k].s]; *has = 0; }
        else if (op == E_jt) { k = *c ? labpos[code[k].s] : k + 1; *has = 0; }
        else if (op == E_not && (*c == 0 || *c == 1)) { *c = 1 - *c; k++; }
        else break;
    }
    return k;
}

static struct ins *again;       /* the first of those that are to be looked at */

static void ends(int k)         /* what is reached from k */
{
    struct ins *i;

    struct ins *end = code + n, *to;
    int j;

    for (i = code + k; i < end && !(i->flag & STATE); i++) {
        i->flag |= REACHED;
        j = jumps[i->op];
        if (j) {
            if (j == 2) return;
            to = code + labpos[i->s];
            if (!(to->flag & STATE)) { to->flag |= FAR; if (to < again) again = to; }
            if (i->op == E_jmp) return;
        } else if (i->op == E_rt && i->a == 0) return;          /* _exit */
    }
}

static void simplify(void)
{
    struct ins *i, *o, *end;
    int k, j, has, c, more, l, next, to, r;

    do {
        more = 0;
        end = code + n;
        for (i = code; i < end; i++) {
            i->flag &= ~STATE;
            switch (i->op) {
            case E_con:
                switch (i[1].op) {              /* only these can use it up */
                case E_jmp: case E_jf: case E_jt: case E_not:
                    has = 1; c = i->a;
                    k = i - code + 1;
                    j = follow(k, &has, &c);
                    if (!has && j != k) { i->op = E_jmp; i->s = labelat(j); i->a = 0; more = 1; }
                }
                break;
            case E_jmp: case E_jf: case E_jt:
                k = labpos[i->s];
                if (code[k].op != E_jmp) break;
                has = 0;
                j = follow(k, &has, &c);
                if (j != k) { i->s = labelat(j); more = 1; }
            }
        }
        end->flag &= ~STATE;
        again = end;
        ends(0);
        while (again < end) {                   /* 2: a jump goes there */
            for (i = again, again = end; i < end; i++) if ((i->flag & STATE) == FAR) { i->flag &= ~STATE; ends((int)(i - code)); }
        }
        /* a jump to the next one */
        for (i = code; i < end; i++) {
            if (i->op != E_jmp || !(i->flag & STATE)) continue;
            to = labpos[i->s];
            k = i - code + 1;
            for (j = k; j < to && !(code[j].flag & STATE); j++) ;
            if (j == to) i->flag &= ~STATE;
        }
        /* those that are left, closer; and only the labels that a jump goes to */
        for (l = 1; l <= labels; l++) seen[l] = 0;
        for (i = code; i < end; i++) if (i->flag & STATE && isjump(i->op)) seen[i->s] = -1;
        o = code; next = r = lp = 0;
        for (i = code; i <= end; i++) {
            if (i->flag & HERE) {                       /* with those of what goes */
                for (k = i - code; r < norder; r++) {
                    l = order[r];
                    if (labpos[l] != k) break;
                    if (seen[l]) { labpos[l] = o - code; order[lp++] = l; next = HERE; }
                }
            }
            if (i < end && !(i->flag & STATE)) { more = 1; continue; }
            if (o != i) *o = *i;
            o->flag = o->flag & ~HERE | next;
            next = 0;
            o++;
        }
        norder = lp;
        n = o - code - 1;
    } while (more);
}

/* ------------------------------------------------------- two or three become one */
#define NEAR(v) ((v) >= -128 && (v) <= 127)
#define BYTE(v) ((v) >= 0 && (v) <= 255)

static uchar back[] = { E_jne, E_jeq, E_jge, E_jgt, E_jle, E_jlt, E_jgeu, E_jgtu, E_jleu, E_jltu };

/* the last of count instructions (3 are looked at) and those before it as one, in place of the first: how many less */
static int fuse(struct ins *m, int count)
{
    static struct ins none;
    struct ins *p = count > 1 ? m - 1 : &none, *q = count > 2 ? m - 2 : &none;
    int op = m->op, c, v;

    switch (op) {
    case E_jf: case E_jt:
        if (count > 1 && p->op == E_not) { p->op = op == E_jf ? E_jt : E_jf; p->s = m->s; return 1; }
        if (p->op < E_eq || p->op > E_geu) return 0;
        c = p->op - E_eq;
        c = op == E_jf ? E_jeq + c : back[c];
        if (q->op == E_con && c <= E_jge) { q->op = E_jieq + (c - E_jeq); q->s = m->s; return 2; }
        p->op = c; p->s = m->s;
        return 1;
    case E_jieq: case E_jine: case E_jilt: case E_jile: case E_jigt: case E_jige:
        if (count > 1 && p->op == E_ldl && NEAR(p->a)) { p->op = E_jleq + (op - E_jieq); p->b = m->a; p->s = m->s; return 1; }
        if (m->a == 0 && op <= E_jine) { m->op = op == E_jieq ? E_jt : E_jf; return -1; }
        return 0;
    }
    if (count < 2) return 0;
    switch (op) {
    case E_addp:
        if (p->op == E_ldl && NEAR(p->a)) { p->op = E_addl; return 1; }
        if (p->op == E_lal) { p->op = E_adl; return 1; }
        if (p->op == E_con) { p->op = E_adi; return 1; }
        if (p->op == E_lag) { p->op = E_adp; return 1; }
        return 0;
    case E_sub:
        if (p->op == E_ldl && NEAR(p->a)) { p->op = E_subl; return 1; }
        if (p->op == E_con && p->a != -32767 - 1) { p->op = E_adi; p->a = -p->a; return 1; }
        return 0;
    case E_and:
        if (p->op == E_con) { p->op = E_andi; return 1; }
        return 0;
    case E_adi:
        switch (p->op) {
        case E_adl:
            v = fit(p->a + m->a);
            if ((m->a < 0) != (v < p->a)) return 0;
            p->a = v;
            return 1;
        case E_adi: case E_adp: case E_lag: case E_ixg2:
            p->a = fit(p->a + m->a);
            return 1;
        }
        return m->a == 0;
    case E_adp:
        if (p->op == E_adi) { p->op = E_adp; p->s = m->s; p->a = fit(p->a + m->a); return 1; }
        if (p->op == E_lsl1) { p->op = E_ixg2; p->s = m->s; p->a = m->a; return 1; }
        break;
    case E_stl:
        if (!NEAR(m->a)) return 0;
        if (p->op == E_adi && q->op == E_ldl && q->a == m->a) { q->op = E_incl; q->b = p->a; return 2; }
        if (p->op == E_con) { p->op = E_sil; p->b = p->a; p->a = m->a; return 1; }
        if (p->op == E_addl && q->op == E_ldl && NEAR(q->a) && (m->a == p->a || m->a == q->a)) {
            if (m->a != p->a) q->a = p->a;
            q->op = E_avl; q->b = m->a;
            return 2;
        }
        if (p->op == E_ldl && NEAR(p->a)) { p->op = E_mvl; p->b = m->a; return 1; }
        return 0;
    case E_stg:
        if (p->op == E_adi && q->op == E_ldg && q->a == m->a && q->s == m->s) { q->op = E_incg; q->b = p->a; return 2; }
        if (p->op == E_con) { p->op = E_sig; p->b = p->a; p->a = m->a; p->s = m->s; return 1; }
        return 0;
    case E_ldl:
        if (p->op == E_stl && p->a == m->a && NEAR(m->a)) { p->op = E_tel; return 1; }
        return 0;
    case E_ldg:
        if (p->op == E_stg && p->a == m->a && p->s == m->s) { p->op = E_teg; return 1; }
        return 0;
    }
    if (q->op == E_ldl && count > 2 && NEAR(q->a)) {
        c = 0;
        if (p->op == E_adp) c = op == E_ldc ? E_lxc : op == E_sac ? E_sxc : 0;
        else if (p->op == E_ixg2) c = op == E_ldi ? E_lx2 : op == E_sai ? E_sx2 : 0;
        if (c) { q->op = c; q->s = p->s; q->b = p->a; return 2; }
        if (p->op == E_incl && p->a == q->a) {
            if (p->b == 1) c = op == E_ldc ? E_ldcp : op == E_sac ? E_stcp : 0;
            else if (p->b == 2 && op == E_ldi) c = E_ldip;
            if (c) { q->op = c; return 2; }
        }
    }
    if (p->op == E_ldl && NEAR(p->a)) {
        c = op == E_ldc ? E_ldcv : op == E_ldi ? E_ldpv : op == E_ldo ? E_ldov : 0;
        if (c) { p->op = c; p->b = m->a; return 1; }
    }
    if ((op == E_sxc || op == E_sx2) && p->op == E_con && p->a == 0) {
        p->op = op == E_sxc ? E_zxc : E_zx2;
        p->s = m->s; p->a = m->a; p->b = m->b;
        return 1;
    }
    if ((op == E_ldi || op == E_sai) && p->op == E_adi && BYTE(p->a)) { p->op = op == E_ldi ? E_ldo : E_sao; return 1; }
    return 0;
}

static void shorten(void)
{
    struct ins *i, *o = code, *floor = code, *x;
    int k, less;

    lp = 0;
    for (i = code; i <= code + n; i++) {
        if (i->flag & HERE) { floor = o; moved((int)(i - code), (int)(o - code)); }
        if (o != i) *o = *i;
        if (i == code + n) break;
        o++;
        for (;;) {
            k = o - floor;
            if (k > 3) k = 3;
            x = o - 1;
            less = fuse(x, k);
            if (!less) break;
            if (less < 0) continue;             /* (another one, no less) */
            o -= less;
        }
    }
    n = o - code;
}

/* once more, by twos: where nothing better was found */
static void pairs(int pass)
{
    struct ins *i, *o = code, *y, *end = code + n;
    int take, v, c;

    lp = 0;
    for (i = code; i < end; i++, o++) {
        if (i->flag & HERE) moved((int)(i - code), (int)(o - code));
        if (o != i) *o = *i;
        y = i + 1;
        if (y >= end || y->flag & HERE) continue;
        take = 0;
        if (pass == 0) {
            if (i->op == E_ldl && y->op == E_ldl && NEAR(i->a) && NEAR(y->a)) {
                o->op = E_ldl2; o->b = y->a;
                take = 1;
                y++;
                if (y < end && !(y->flag & HERE) && y->op >= E_jlt && y->op <= E_jge) { o->op = E_jvlt + (y->op - E_jlt); o->s = y->s; take = 2; }
            }
        } else if (pass == 1) {                 /* a loop's first test, after i = a constant */
            if (i->op == E_sil && y->op >= E_jleq && y->op <= E_jlge && y->a == i->a) {
                v = i->b; c = y->b;
                switch (y->op) {
                case E_jleq: take = v == c; break;
                case E_jlne: take = v != c; break;
                case E_jllt: take = v < c; break;
                case E_jlle: take = v <= c; break;
                case E_jlgt: take = v > c; break;
                case E_jlge: take = v >= c; break;
                }
            }
        } else if (i->op == E_incl && i->b == 1 && y->a == i->a) {
            c = y->op == E_jlgt ? E_nlgt : y->op == E_jlge ? E_nlge : y->op == E_jvgt ? E_nvgt : y->op == E_jvge ? E_nvge : 0;
            if (c) { o->op = c; o->b = y->b; o->s = y->s; take = 1; }
        }
        i += take;
    }
    moved((int)(end - code), (int)(o - code));
    if (o != end) *o = *end;
    n = o - code;
}

/* -------------------------------------------------------------- the code */
static uchar sizes[E_count];    /* with short jumps */
#define NVEC 0xf0               /* as in engine/defs.asm, for native code: P-code, a call, ret, retf, the stack is full */
#ifdef NATIVE
static int plain = 0;           /* no instruction that only a 6309 has */
#else
#define plain 1                 /* (P-code is the same for both) */
#endif
#define TXT (plain ? 28 : 19)   /* bytes of txt before the text */

static int size(struct ins *i) { return i->op == E_txt ? TXT + i->b : sizes[i->op] + (i->flag & FAR); }

/* which of the engine's instructions it is */
static int final(struct ins *i)
{
    switch (i->op) {
    case E_con: return i->a == 0 ? E_c0 : i->a == 1 ? E_c1 : BYTE(i->a) ? E_conb : E_conw;
    case E_lap: i->b = 1; return E_conw;
    case E_lag: return E_conw;
    case E_ldl: case E_stl: case E_lal: return NEAR(i->a) ? i->op : i->op + 1;
    case E_adi: case E_adp: return E_adiw;
    case E_incl: return i->b == 1 ? E_inl : E_incl;
    case E_sao: return i->a == 0 ? E_sai : E_sao;
    }
    if (i->op < 128 || i->op == E_txt) return i->op;
    i->a = i->op - 128;
    return E_lop;
}


static void put1(int v)
{
    putc(v & 255, out);
    at++;
}

/* what comes now is of line l, or VALUE */
static void newline(int l)
{
    if (nlin == MAXN) toolong("this function has too many lines");
    linoff[nlin] = at; linline[nlin++] = l;
    values = 0;
}

/* i is a rng: is it said for an error what of? */
static void rangeof(struct ins *i)
{
    if (values == i->s) return;
    newline(i->s ? VALUE : lineof(i));
    values = i->s;
}

#ifdef NATIVE
#include "native.c"
#endif

static void function(int number, int frame)
{
    struct ins *i, *end;
    int k, l, op, v, s, more, high = -1, low = 0, *place = seen;
    char *p;
    long where;

    code[n].flag |= high5; code[n].low = line;
    simplify();
    shorten();
    pairs(0); pairs(1); pairs(2);
    marklabels();
#ifdef NATIVE
    if (ischosen() && native(number, frame)) return;
#endif
    /* all jumps short, then those that must be long */
    end = code + n;
    for (i = code; i < end; i++) { i->flag &= ~STATE; i->op = final(i); }
    do {
        more = 0;
        v = 2;
        lp = 0;
        for (i = code; i <= end; i++) {
            if (i->flag & HERE) {
                while ((l = order[lp++]) > 0) place[l] = v;
                place[-l] = v;
            }
            if (i < end) v += size(i);
        }
        k = 2;
        for (i = code; i < end; i++) {
            k += size(i);
            if (!isjump(i->op) || i->flag & FAR) continue;
            l = place[i->s] - (k - 1);
            if (!NEAR(l) || l == 0) { i->flag |= FAR; more = 1; }
        }
    } while (more);
    if (v > 7680) fail("this function is too large: it must be divided");
    where = ftell(out);
    nrel = 0;
    firstline();
    at = 0;
    put1(frame >> 8); put1(frame);
    for (i = code; i < end; i++) {
        op = i->op;
        if (i->low != low || (i->flag & LINE) != high) {
            low = i->low; high = i->flag & LINE;
            newline(lineof(i));
        }
        if (op == E_rng) { rangeof(i); i->s = 0; }
        if (op == E_txt) {                      /* machine code; X is behind the text at its end */
            /* tfr d,y  leax text,pcr  ldw #  tfm x+,y+  puls d  pshs x  jmp <NVEC */
            static uchar how[] = { 2 * E_nat, 0x1f, 2, 0x30, 0x8c, 13, 0x10, 0x86, 0, 0, 0x11, 0x38, 0x12, 0x35, 6, 0x34, 0x10, 0x0e, NVEC };
            /* tfr d,y  leax its end,pcr  pshs x  leax text,pcr  loop: ldd ,x++  std ,y++  cmpx ,s  bne loop  ldd 2,s  stx 2,s  leas 2,s  jmp <NVEC */
            static uchar how9[] = { 2 * E_nat, 0x1f, 2, 0x30, 0x8d, 0, 0, 0x34, 0x10, 0x30, 0x8c, 16, 0xec, 0x81, 0xed, 0xa1, 0xac, 0xe4, 0x26, 0xf8,
                0xec, 0x62, 0xaf, 0x62, 0x32, 0x62, 0x0e, NVEC };

            how[8] = i->b >> 8; how[9] = i->b;
            k = i->b + 21; how9[5] = k >> 8; how9[6] = k;
            k = i->b & 1;                       /* then byte by byte: lda ,x+  sta ,y+ */
            how9[12] = k ? 0xa6 : 0xec; how9[13] = k ? 0x80 : 0x81; how9[14] = k ? 0xa7 : 0xed; how9[15] = k ? 0xa0 : 0xa1;
            for (k = 0; k < TXT; k++) put1(plain ? how9[k] : how[k]);
            for (k = 0; k < i->b; k++) put1(sbuf[i->a + k]);
            continue;
        }
        put1(op * 2);
        if (op == E_lop) { put1(i->a * 3); continue; }
        v = i->a;
        s = i->s;
        for (p = spec[op]; *p; p++) {
            switch (*p) {
            case 'b': case 'u': put1(v); v = i->b; break;
            case 'r':
                k = place[s] - at;
                if (i->flag & FAR) { put1(0); k--; put1(k >> 8); }
                put1(k);
                break;
            case 'p':
                reference(at, s);
                put1(0); put1(0); put1(0);
                break;
            case 'w':
                if (s && !isjump(op)) {
                    if (op == E_conw && i->b) { reference(at | 0x8000u, s); about[s] |= TAKEN; }    /* it was lap */
                    else reference(at, s);
                    s = 0;
                }
                put1(v >> 8); put1(v);
                v = i->b;
            }
        }
    }
    for (l = 1; l <= labels; l++) seen[l] = 0;
    define(number, 1 | flt, at, where);
    writelists();
    at = -1;
}

/* ------------------------------------------------------------- what c1 wrote */
/* The names, thrice: which functions are the engine's; then, for c3, what needs only room; then the names */
static void names(int pass)
{
    int c, kind = 0, number, k, size = 0;

    things = get2();
    getname(name);
    if (pass == 1) {
        source(name);
        about = (uchar *)room(things + 1);
        k = things > MAXL ? things : MAXL;
        seen = (int *)room((k + 1) * sizeof(int));
    }
    while ((c = trans[getc(in)]) != E_end) {
        if (c != E_bss) kind = getc(in);
        number = get2();
        if (c == E_bss) size = get2(); else getname(name);
        if (pass == 1) {
            if (c == E_pub) about[number] = PUB;
            else if (c == E_ext && kind == 'P') for (k = 0; natives[k]; k++) if (strcmp(name, natives[k]) == 0) about[number] = k + 1;
        } else if (pass == 2) {
            if (c == E_bss) define(number, 3, size, 0L);
        } else if (c != E_bss && !(c == E_ext && (about[number] & 63) && !(about[number] & TAKEN))) {
            index1(c == E_pub ? 'P' : kind == 'P' ? 'X' : 'V');
            index2(number);
            for (k = 0; name[k]; k++) index1(name[k]);
            index1(0);
            if (c == E_ext) allnames += k + 1;
        }
    }
    *name = 0;
}

/* more of the variable with strings */
static void morestrings(void)
{
    int k = get2(), l = get2();

    if (k != snumber) {
        if (snumber && at >= 0) fail("too many strings in one place");
        flush();
        snumber = k;
    }
    if (slen + l > tlow) fail("too many strings in one place");
    for (; l; l--) sbuf[slen++] = getc(in);
}

static void data(int number)
{
    long where = ftell(out);
    int c, k;
    unsigned size;

    nrel = nlin = 0;
    at = 0;
    for (;;) {
        c = trans[getc(in)];
        switch (c) {
        case E_byte: for (k = getc(in); k; k--) put1(getc(in)); continue;
        case E_zero: for (size = get2(); size; size--) put1(0); continue;
        case E_word: reference(at, get2()); k = get2(); put1(k >> 8); put1(k); continue;
        case E_wordp: k = get2(); reference(at | 0x8000u, k); about[k] |= TAKEN; put1(0); put1(0); continue;
        case E_str: morestrings(); continue;
        }
        break;
    }
    if (c != E_end) fail("this file is not from c1");
    define(number, 2, at, where);
    writelists();
    at = -1;
    if (!*name) flush();                        /* (in a function: at its end) */
}

static void instruction(int op, int kind)
{
    struct ins *i = code + n;

    if (n == MAXI - 1) toolong("this function is too long: it must be divided");
    i->op = op;
    if (n == 0) line0 = line;
    i->flag |= high5;
    i->low = line;
    i->s = i->a = i->b = 0;
    switch (kind) {
    case 1: i->a = get2(); break;
    case 2: i->s = get2(); i->a = get2(); break;
    case 3: i->s = get2(); i->a = get2(); i->b = get2(); break;
    case 5: i->a = get2(); /* and */
    case 4:
        i->s = get2() - firstlab;
        if (i->s >= MAXL) toolong("this function has too many jumps");
        if (i->s > labels) labels = i->s;
        break;
    case 6:
        i->s = get2(); i->a = get2();
        if (about[i->s] & 63) {              /* the engine's */
            i->op = E_rt;
            i->b = i->a;
            i->a = (about[i->s] & 63) - 1;
            i->s = 0;
        }
        break;
    case 7: i->s = get2(); break;
    case 9:                                     /* txt */
        i->b = get2();
        if (i->b < 0 || i->b > tlow - slen) fail("too many strings in one place");
        tlow -= i->b;
        i->a = tlow;
        for (kind = 0; kind < i->b; kind++) sbuf[tlow + kind] = getc(in);
        break;
    case 8:
        i->a = get2(); i->b = get2();
        if (op == E_rngv) { i->op = E_rng; i->s = 1; }
        break;
    }
    n++;
    code[n].flag = 0;
}

int main(int argc, char *argv[])
{
    long where;
    int c, op, number = 0, k, last = 0;         /* last: c1's last label so far */
    char *p;

#ifdef OS9
    if ((unsigned)&c > 0xb000u) { MAXL = 700; MAXR = 1000; MAXN = 600; FEWX }
#endif
    if (argc > 3 && strcmp(argv[1], "-r") == 0) { again3 = 1; argv++; argc--; }
#ifdef NATIVE
    if (argc > 3 && strcmp(argv[1], "-9") == 0) { plain = 1; argv++; argc--; }
    if (argc == 5 && strcmp(argv[1], "-f") == 0) { choose(argv[2]); argv += 2; argc -= 2; }
#endif
    if (argc != 3) { fprintf(stderr, "Usage: c2 [-r] prog.p prog.o\n"); return 1; }
    in = fopen(argv[1], "rb");
    if (!in) { fprintf(stderr, "c2: cannot open %s\n", argv[1]); return 1; }
    out = fopen(argv[2], "wb");
    if (!out) { fprintf(stderr, "c2: cannot write %s\n", argv[2]); return 1; }
    if (get2() != ('c' << 8 | 'c') || get2() != ('P' << 8 | '1')) fail("this file is not from c1");
    where = (long)get2() << 16;
    where |= get2() & 65535u;
    if (!where) fail("this file is not complete");
    if (where == 0x7fffffffL) {                         /* from p7: it is at the end */
        fseek(in, -4L, SEEK_END);
        where = (long)get2() << 16;
        where |= get2() & 65535u;
    }
    fseek(in, where, SEEK_SET);
    names(1);
    fseek(in, 8L, SEEK_SET);
    labpos = (int *)room(MAXL * sizeof(int)); order = (int *)room(MAXL * sizeof(int));
    reloff = (int *)room(2 * MAXR * sizeof(int)); relto = reloff + MAXR;
    linoff = (int *)room(MAXN * sizeof(int)); linline = (int *)room(MAXN * sizeof(int));
    sbuf = room(MAXS);
    xbuf = (uchar *)room(MAXX);
#ifdef OS9
    MAXI = ((unsigned)&c - (unsigned)_sbrk(0) - STACK) / sizeof(struct ins);
#endif
    code = (struct ins *)room(MAXI * sizeof(struct ins));
    for (k = 0; k < E_count; k++) {
        sizes[k] = 1;
        for (p = spec[k]; *p; p++) sizes[k] += *p == 'w' ? 2 : *p == 'p' ? 3 : 1;
    }
    tables();
#ifdef NATIVE
    prepare();
#endif
    fwrite("ccO1\0\0\0", 1, 8, out);
    while ((op = trans[c = getc(in)]) != E_end) switch (op) {
    case E_proc:
        number = get2();
        getname(name);
        n = labels = flt = 0;
        tlow = MAXS;
        firstlab = last;
        code[0].flag = 0;
        norder = 0;
        line0 = line;
        break;
    case E_endp:
        last += labels;                         /* (before new ones are made) */
        function(number, get2());
        *name = 0;
        flush();
        break;
    case E_flt: flt = 16; break;
    case E_file: getname(name); src = source(name); *name = 0; break;
    case E_line: line = get2(); high5 = line >> 5 & LINE; break;
    case E_label:
        k = get2() - firstlab;
        if (k >= MAXL) toolong("this function has too many jumps");
        if (k > labels) labels = k;
        setlabel(k, n);
        break;
    case E_data: data(get2()); break;
    case E_str: morestrings(); break;
    case E_bss: k = get2(); define(k, 3, get2(), 0L); break;
    default: instruction(op, kinds[c]);
    }
    fseek(in, where, SEEK_SET);
    names(2);
    index2(0);
    fseek(in, where, SEEK_SET);
    names(3);
    for (k = 0; k < nsrc; k++) {
        index1('F'); index2(k);
        p = srcs[k];
        do index1(*p); while (*p++);
    }
    index1(0);
    where = ftell(out);
    put2(things); put2(allneeds); put2(allnames);
    if (xfile) {
        rewind(xfile);
        while ((c = getc(xfile)) != EOF) putc(c, out);
        fclose(xfile);
    }
    fwrite(xbuf, 1, xlen, out);
    fseek(out, 4L, SEEK_SET);
    put2((int)(where >> 16));
    put2((int)where);
    if (fclose(out)) { fprintf(stderr, "c2: cannot write %s\n", argv[2]); return 1; }
    return 0;
}
