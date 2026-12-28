/* What is written: operations for c2; operands; MOVE */
#include "cob.h"

FILE *out;
int things = 0, ninstr = 0, storage, beginning;
static int nlabels = 0, maxlabel = 0, inframe = 0, largest = 0, outline = 0;

static void out2(int v) { putc(v >> 8 & 255, out); putc(v & 255, out); }
static void outs(char *s) { do putc(*s, out); while (*s++); }

static void codeline(void)
{
    if (line && line != outline) { putc(O_line, out); out2(outline = line); }
}

void op0(int op) { putc(op, out); ninstr++; }
void op1(int op, int v) { putc(op, out); out2(v); ninstr++; }
void op2(int op, int a, int b) { putc(op, out); out2(a); out2(b); ninstr++; }
void opg(int op, int g, int off) { op2(op, g, off); }
int newlabel(void) { return ++nlabels; }
/* (c2 begins to count where the last function's largest one was) */
static void uselabel(int l) { if (l > maxlabel) maxlabel = l; }
void label(int l) { uselabel(l); putc(O_label, out); out2(l); }
void jump(int op, int l) { uselabel(l); op1(op, l); }

void caseq(int v, int l) { uselabel(l); op2(O_caseq, v, l); }

/* ---- functions and variables that are elsewhere */
static struct ext { struct ext *next; int number; char kind, name[1]; } *exts = 0;

static int external(int kind, char *name)
{
    struct ext *e;

    for (e = exts; e; e = e->next) if (e->kind == kind && strcmp(e->name, name) == 0) return e->number;
    e = (struct ext *)room(sizeof(struct ext) + strlen(name));
    e->kind = kind; e->number = ++things;
    strcpy(e->name, name);
    e->next = exts; exts = e;
    return e->number;
}

int extvar(char *name) { return external('G', name); }
int extfunction(char *name) { return external('P', name); }

/* words: of the arguments; result: of what it gives */
void call(char *f, int words, int result)
{
    int k = external('P', f);

    codeline();
    op2(O_call, k, words * 2 | result << 8);
}

/* a function whose result is not needed. (call(f, n, 0) would leave it on the stack) */
void callstatus(char *f, int words) { call(f, words, 1); op0(O_drop); }

/* what num.asm does: see there */
void number1(int op, int words, int result)
{
    op1(O_con, op);
    call("cb_n", words + 1, result);
}

/* ---- data */
static uchar bytes[128];
static int nbytes = 0;
static void flushbytes(void)
{
    if (!nbytes) return;
    putc(O_byte, out); putc(nbytes, out);
    fwrite((char *)bytes, 1, nbytes, out);
    nbytes = 0;
}
void begindata(int g) { putc(O_data, out); out2(g); }
void databyte(int c) { bytes[nbytes++] = c; if (nbytes == 128) flushbytes(); }
void dataword(int v) { databyte(v >> 8); databyte(v); }
void datafunction(int f) { flushbytes(); if (f) { putc(O_wordp, out); out2(f); } else dataword(0); }
void dataaddress(int g, int off) { flushbytes(); putc(O_word, out); out2(g); out2(off); }
void enddata(void) { flushbytes(); putc(O_end, out); }

/* Texts and descriptions are put into blocks: each thing that has a number of its own costs c3 memory. Where one is: the number of the
 * block * 1024, and its place in it */
#define BLOCK 1024
#define BLOCKS 64
static int blocks[BLOCKS], nblocks = 0; /* their numbers as things */
static char block[BLOCK];               /* the last one: it is written when it is full */
static int inblock = BLOCK;
static struct { int at; unsigned to; } fixes[40];       /* words in it that are addresses */
static int nfixes = 0;

static void flushblock(void)
{
    int k, f = 0;

    if (!nblocks) return;
    begindata(blocks[nblocks]);
    for (k = 0; k < inblock; k++) {
        if (f < nfixes && fixes[f].at == k) {
            flushbytes();
            putc(O_word, out); out2(blocks[fixes[f].to >> 10]); out2(fixes[f++].to & 1023);
            k++;
        } else databyte(block[k]);
    }
    enddata();
    nfixes = 0;
}

static unsigned inblocks(char *s, int n)
{
    if (inblock + n > BLOCK || nfixes == 40) {
        flushblock();
        if (++nblocks == BLOCKS) fatal("there are too many literals", 0);
        blocks[nblocks] = ++things;
        inblock = 0;
    }
    memcpy(block + inblock, s, n);
    inblock += n;
    return (unsigned)nblocks << 10 | (inblock - n);
}

void datablock(unsigned b) { dataaddress(blocks[b >> 10], b & 1023); }

/* an operation with something in a block */
void opb(int op, unsigned b) { op2(op, blocks[b >> 10], b & 1023); }

/* short texts are looked for: most programs say some things often. Each has one place where it can be */
#define TEXTS 32
static struct { unsigned b, n; char s[14]; } texts[TEXTS];

unsigned textdata(char *s, unsigned n)
{
    int k;
    unsigned b;

    if (n > 14 || !n) return inblocks(s, n);
    k = ((s[0] & 255) + (s[n - 1] & 255) * 3 + n * 5) & (TEXTS - 1);
    if (texts[k].n != n || memcmp(texts[k].s, s, n) != 0) {
        b = inblocks(s, n);
        texts[k].b = b; texts[k].n = n;
        memcpy(texts[k].s, s, n);
    }
    return texts[k].b;
}

/* ---- functions */
void beginproc(int f, char *name)
{
    putc(O_proc, out); out2(f); outs(name);
    outline = 0; inframe = largest = 0; ninstr = 0;
    codeline();
}

void endproc(void) { nlabels = maxlabel; putc(O_endp, out); out2(largest); }

int local(int bytes)
{
    inframe += bytes;
    if (inframe > largest) largest = inframe;
    return -inframe;
}
int localsave(void) { return inframe; }
void localend(int k) { inframe = k; }

/* the names; and where they begin, at the end */
long names1;
void finish(void)
{
    struct ext *e;

    flushblock();
    putc(O_end, out);
    names1 = ftell(out);
    out2(things); outs("program");
    for (e = exts; e; e = e->next) { putc(O_ext, out); putc(e->kind, out); out2(e->number); outs(e->name); }
}

/* ---- operands */
/* descriptions that were written, to use them again */
#define DESCS 64                        /* (each has one place, too) */
static struct { uchar type, flags, digits; signed char scale; unsigned size, b; } descs[DESCS];

/* The picture of a number as ../lib/num.asm wants it: what each place is, as far as that is known before there is a number */
static int program(char *pic, char *to)
{
    char *p, *q, *first = 0, *last = 0, *stop = 0, *t = to + 2;
    int c, all = 1, fl = 0, stars = 0, started = 0;
    char in[1];

    for (p = pic; (c = *p) != 0; p++) {         /* which one floats, and from where to where */
        if (c == 'C' || c == 'D') { p++; continue; }
        if (c == '9') all = 0;
        else if (c == '*') { stars = 2; started = 1; }
        else if (c == 'Z') started = 1;
        else if (c == '+' || c == '-' || c == '$') {
            for (q = p + 1; *q && *q != c; q++) ;
            if (*q && !fl) { fl = c; first = p; }
            if (c == fl) last = p;
        }
    }
    if (fl) {
        started = 1;
        for (stop = last; stop[1] && strchr(",B0/", stop[1]); stop++) ;
    }
    to[0] = (all && started) | stars; to[1] = fl == '$' ? currency : fl;
    started = 0;
    for (p = pic; (c = *p) != 0; p++) {
        in[0] = c == 'B' ? ' ' : c == '$' ? currency : c == ',' ? (pointis == ',' ? '.' : ',') : c;
        q = in;
        if (fl && p >= first && p <= stop) {
            if (c == fl) *t++ = p == first ? 9 : 3;
            else if (c == '.') *t++ = 6;
            else { *t++ = 7; *t++ = *q; }
            if (p == stop) *t++ = 10;
            continue;
        }
        switch (c) {
        case 'Z': case '*': started = 1; *t++ = 2; break;
        case '9': *t++ = 1; break;
        case '.': *t++ = 5; break;
        case '+': *t++ = 11; break;
        case '-': *t++ = 12; break;
        case 'C': case 'D': *t++ = 13; *t++ = c; *t++ = *++p; break;
        default: *t++ = started && c != '$' ? 4 : 8; *t++ = *q;
        }
    }
    *t = 0;
    return t - to;
}

unsigned describe(struct opnd *o)
{
    int k;
    unsigned pic = 0;
    char s[256], t[2 * LONGEST + 6];

    if (o->desc) return o->desc;
    if (o->kind == K_ITEM && (o->type == F_NED || o->type == F_ANED)) {
        if (item(o->item)->desc) return o->desc = item(o->item)->desc;
        k = fetch(item(o->item)->pic, s);
        if (o->type == F_NED) k = program(s, t); else strcpy(t, s);
        pic = textdata(t, k + 1);
    } else {
        k = (o->type + (o->flags & 31) * 4 + o->digits * 2 + (o->scale & 255) * 8 + o->size) & (DESCS - 1);
        if (descs[k].b && descs[k].type == o->type && descs[k].flags == (o->flags & 31) && descs[k].digits == o->digits && descs[k].scale == o->scale && descs[k].size == o->size)
            return o->desc = descs[k].b;
    }
    s[0] = o->type; s[1] = o->flags & 31;
    s[2] = o->size >> 8; s[3] = o->size;
    s[4] = o->digits; s[5] = o->scale;
    s[6] = s[7] = 0;
    o->desc = inblocks(s, 8);
    if (pic) {
        fixes[nfixes].at = (o->desc & 1023) + 6; fixes[nfixes++].to = pic;
        item(o->item)->desc = o->desc;
    } else {
        descs[k].type = o->type; descs[k].flags = o->flags & 31; descs[k].digits = o->digits; descs[k].scale = o->scale; descs[k].size = o->size; descs[k].b = o->desc;
    }
    return o->desc;
}

/* a literal's bytes: a number as digits with its sign */
static unsigned literaldata(struct opnd *o)
{
    char s[60];

    if (o->kind != K_NUM || !o->neg) return textdata(o->text, o->size);
    memcpy(s, o->text, o->size);
    s[o->size - 1] |= 0x40;
    return textdata(s, o->size);
}

static void find(struct opnd *o);
int linkage;

/* an address in the storage, or in what the caller gave */
static void begin(struct opnd *o, unsigned at)
{
    if (!o->base) { opg(O_lag, storage, at); return; }
    opg(O_ldg, linkage, (o->base - 1) * 2);
    if (at) op1(O_adi, at);
}

void address(struct opnd *o)
{
    int k, first = 1;
    unsigned at = o->at;
    struct sub *s;

    if (o->tmp) { op1(O_ldl, o->tmp); return; }
    if (o->dyn) { o->slot = local(SLOT); find(o); return; }
    if (o->kind != K_ITEM) { opb(O_lag, literaldata(o)); return; }
    for (k = 0; k < o->nsub; k++) if (!VARIES(o->sub + k)) at += (o->sub[k].add - 1) * o->sub[k].stride;
    if (o->base) { begin(o, at); first = 0; }
    for (k = 0; k < o->nsub; k++) {
        s = o->sub + k;
        if (!VARIES(s)) continue;
        codeline();
        if (s->loc) op1(O_ldl, s->loc); else if (s->n) intof(s->n); else loadint(itemopnd(s->item));
        if (s->add) op1(O_adi, s->add);
        op2(O_rng, 1, s->max);                  /* (and 1 less) */
        if (s->stride == 2) op0(O_lsl1); else if (s->stride != 1) { op1(O_con, s->stride); op0(O_mul); }
        if (first) opg(O_adp, storage, at); else op0(O_addp);
        first = 0;
    }
    if (first) opg(O_lag, storage, at);
    if (o->ofs) {
        codeline();
        intof(o->ofs);
        op2(O_rng, 1, o->most - o->size + 1);
        op0(O_addp);
    }
}

/* the address of something with dyn, and its slot is filled */
static void find(struct opnd *o)
{
    struct opnd *p;

    if (o->dyn == D_FUNC) { funcresult(o); return; }
    if (o->dyn == D_UPTO) {
        struct item *t = item(item(o->item)->odo);

        op1(O_lal, o->slot);
        op1(O_con, t->size); op1(O_con, t->occurs); op1(O_con, t->at - item(o->item)->at);
        loadint(itemopnd(t->odo));
        begin(o, o->at);
        call("cb_upto", 6, 1);
        return;
    }
    p = (struct opnd *)temp(sizeof(struct opnd));
    *p = *o; p->ofs = 0; p->dyn = 0;
    codeline();
    op1(O_lal, o->slot);
    if (o->len) intof(o->len); else op1(O_con, -1);
    if (o->ofs) intof(o->ofs); else op1(O_con, 1);
    op1(O_con, o->most); address(p);
    call("cb_part", 5, 1);
}

void once(struct opnd *o)
{
    int k;

    if (o->tmp) return;
    for (k = 0; k < o->nsub && !VARIES(o->sub + k); k++) ;
    if (!o->dyn && !o->ofs && k == o->nsub) return;
    address(o);
    k = local(2);
    op1(O_stl, k);
    o->tmp = k;
}

static unsigned root(struct opnd *o)
{
    int k = o->item;

    while (item(k)->parent) k = item(k)->parent;
    return item(k)->at;
}

int overlap(struct opnd *a, struct opnd *b)
{
    int k;

    if (a->kind == K_FUNC || a->dyn || a->ofs || a->base || b->base) return 1;
    if (a->kind != K_ITEM) return 0;
    if (root(a) == root(b)) return 1;
    for (k = 0; k < a->nsub; k++) if (a->sub[k].n) return 1; else if (a->sub[k].item && !a->tmp && root(itemopnd(a->sub[k].item)) == root(b)) return 1;
    return 0;
}

void both(struct opnd *o)
{
    if (o->dyn) {
        if (o->tmp) { op1(O_lal, o->slot); op1(O_ldl, o->tmp); return; }
        o->slot = local(SLOT);
        op1(O_lal, o->slot); find(o);
        return;
    }
    opb(O_lag, describe(o));
    address(o);
}

void sized(struct opnd *o)
{
    int k = o->tmp;

    if (!o->dyn) { op1(O_con, o->size); address(o); return; }
    if (!k) { k = local(2); address(o); op1(O_stl, k); }
    op1(O_ldl, o->slot + 2); op1(O_ldl, k);
}

/* ---- ints */
int small(struct opnd *o)
{
    if (o->kind == K_NUM) return o->scale == 0 && o->size <= 4;
    if (o->kind != K_ITEM || o->size != 2 || o->scale || o->dyn) return 0;
    return o->type == F_COMP || (o->type == F_COMP5 && o->flags & SIGNED);
}

/* any number as an int; one that is none, or too large, is 0 */
void loadint(struct opnd *o)
{
    if (o->kind == K_NUM && small(o)) { op1(O_con, o->neg ? -atoi(o->text) : atoi(o->text)); return; }
    if (!small(o)) { both(o); call("cb_int", 2, 1); return; }
    if (!o->nsub && !o->base) { opg(O_ldg, storage, o->at); return; }
    address(o);
    op0(O_ldi);
}

void storeint(struct opnd *o)
{
    if (!o->nsub && !o->base) { opg(O_stg, storage, o->at); return; }
    address(o);
    op0(O_sai);
}

/* ---- MOVE */
/* the digits of number o as field t has them. 0: too many */
static void digits(struct opnd *t, struct opnd *o, char *s)
{
    int k = ((int)o->size - o->scale) - (t->digits - t->scale), n = t->digits, m = o->size;
    char *p = o->text;

    if (k > 0) { p += k; m -= k; } else while (k < 0 && n) { *s++ = '0'; n--; k++; }
    if (m < 0) m = 0;
    if (m > n) m = n;
    memcpy(s, p, m);
    memset(s + m, '0', n - m);
}

static void fill(struct opnd *to, int c)
{
    if (to->size == 1 && !to->dyn) { op1(O_con, c); address(to); op0(O_sac); return; }
    op1(O_con, c); sized(to);
    call("cb_fill", 3, 0);
}

static void copybytes(struct opnd *to, unsigned b, unsigned n)
{
    if (n == 1) { opb(O_ldgc, b); address(to); op0(O_sac); return; }
    if (n == 2) { opb(O_ldg, b); address(to); op0(O_sai); return; }
    address(to); opb(O_lag, b); op1(O_mov, n);
}

/* text of n characters is what the field will be, or the figure c if n is 0 */
static struct opnd *zeros(int c)
{
    struct opnd *o = (struct opnd *)temp(sizeof(struct opnd));

    o->kind = K_NUM; o->type = F_DISP; o->flags = SIGNED; o->size = o->digits = 1;
    o->text = (char *)temp(2); o->text[0] = c;
    return o;
}

void move(struct opnd *to, struct opnd *from)
{
    char s[LONGEST + 2];
    int k, numeric = NUMBER(to), v;

    if (from->zeros && !numeric && to->type != F_NED) from = astext(from);
    if (from->kind == K_FIG && to->type == F_ANED) {
        struct opnd *o = (struct opnd *)temp(sizeof(struct opnd));

        *o = *from; o->kind = K_ALL; o->type = F_ALNUM; from = o;
    }
    if (from->kind == K_FIG) {
        if (from->fig == '0' && from->type == F_DISP) {
            if (numeric || to->type == F_NED) from = zeros('0');
            else { fill(to, '0'); return; }
        } else {
            if (numeric) error("this cannot be moved to a number", 0);
            fill(to, from->fig);
            return;
        }
    }
    if (from->kind == K_ALL) {
        if (numeric || to->type == F_NED || to->type == F_ANED) {       /* as many as there are digits */
            struct opnd *o = (struct opnd *)temp(sizeof(struct opnd));

            *o = *from;
            o->kind = K_STR; o->size = numeric ? to->digits : to->size;
            if (o->size > LONGEST) error("ALL cannot be moved there", 0);
            if (!o->size) o->size = 1;
            o->text = (char *)temp(o->size);
            for (k = 0; k < o->size; k++) o->text[k] = from->text[k % from->size];
            move(to, o);
            return;
        }
        if (from->size == 1) { fill(to, *from->text); return; }
        op1(O_con, from->size); opb(O_lag, textdata(from->text, from->size)); sized(to);
        call("cb_all", 4, 0);
        return;
    }
    if (to->dyn || from->dyn) goto general;
    if (from->kind == K_NUM && numeric) {               /* it is known now what it will be */
        digits(to, from, s);
        for (v = 0, k = 0; k < from->size; k++) if (from->text[k] != '0') v = 1;
        if (small(to)) {
            for (v = 0, k = 0; k < to->digits; k++) v = v * 10 + (s[k] - '0');
            op1(O_con, from->neg && to->flags & SIGNED ? -v : v);
            storeint(to);
            return;
        }
        if (to->type == F_DISP) {
            v = v && from->neg && to->flags & SIGNED;
            if (to->flags & SEPARATE) {
                if (to->flags & LEADING) { memmove(s + 1, s, to->digits); s[0] = v ? '-' : '+'; } else s[to->digits] = v ? '-' : '+';
            } else if (v) s[to->flags & LEADING ? 0 : to->digits - 1] |= 0x40;
            copybytes(to, textdata(s, to->size), to->size);
            return;
        }
    }
    if (from->kind == K_STR && (to->type == F_GROUP || to->type == F_ALPHA || to->type == F_ALNUM) && !(to->flags & JUST) && from->size >= to->size) {
        copybytes(to, textdata(from->text, to->size), to->size);
        return;
    }
    if (from->kind == K_STR && (to->type == F_GROUP || to->type == F_ALPHA || to->type == F_ALNUM) && !(to->flags & JUST) && to->size <= 30) {
        memcpy(s, from->text, from->size);
        memset(s + from->size, ' ', to->size - from->size);
        copybytes(to, textdata(s, to->size), to->size);
        return;
    }
    if (from->kind == K_ITEM) {
        if (small(to) && small(from)) {
            if (from->flags & SIGNED && !(to->flags & SIGNED)) goto general;    /* (its sign goes) */
            loadint(from);
            if (to->type != F_COMP5 && (from->digits > to->digits || from->type == F_COMP5)) { for (v = 1, k = 0; k < to->digits; k++) v *= 10; op1(O_con, v); op0(O_mod); }
            storeint(to);
            return;
        }
        if (to->size == from->size && (
            (numeric && to->type == from->type && !((to->flags ^ from->flags) & 31) && to->digits == from->digits && to->scale == from->scale) ||
            (!(to->flags & JUST) && to->type <= F_ALNUM && from->type <= F_NED))) {
            address(to); address(from); op1(O_mov, to->size);
            return;
        }
    }
general:
    both(from); both(to);
    if (NUMBER(from) && from->kind != K_FIG && (numeric || to->type == F_NED)) number1(12, 4, 0); else call("cb_move", 4, 0);
}
