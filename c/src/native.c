/* native.c: the part of c2 that makes 6309 code of a function instead of P-code; with it, c2 is c2n.
 *
 * Registers and stack are as P-code has them: D the top of the evaluation stack, S the rest, U the frame. So
 * what is not translated here is done by crun: jsr <NVEC, the P-code, and nat, after which native code goes on.
 * W, X and Y are free, but nothing stays in them when crun was at work.
 *
 * One thing is different. In P-code there is always a word under the top, even if it is of no use; here D is
 * just not in use when the stack is empty. The frame is 2 bytes larger, and S, with an empty stack, is where P-code
 * has it with one value: so with one or more it is the same for both.
 *
 * A function begins with its frame and nat, as crun wants it. Then there is another beginning, 5 bytes from
 * the first, for native code in the same page: there jsr <NVEC+3 and the function's page and place become
 * pshs d and lbsr. Only c3 knows that; a reference with +$4000 is where it may do so.
 *
 * The code is made several times, at first only to see how long it is and which jumps are far.
 */
#define PGW 0x3d
#define HLIM 5
#define NONE 0x7ffe

/* registers in an index */
#define RX 0
#define RY 0x20
#define RU 0x40
#define RS 0x60
/* instructions with a constant; + 0x20 indexed, + 0x30 a fixed address */
#define LDD 0xcc
#define STD 0xcd
#define ADDD 0xc3
#define SUBD 0x83
#define CMPD 0x1083
#define ANDD 0x1084
#define ORD 0x108a
#define EORD 0x1088
#define MULD 0x118f
#define LDX 0x8e
#define STX 0x8f
#define CMPX 0x8c
#define LDB 0xc6
#define STB 0xc7
#define LDW 0x1086
#define STW 0x1087
#define ADDW 0x108b
#define LEAX 0x10               /* only indexed: 0x30 */

static int real;                /* it is written, not only counted */
static int depth;               /* how many words are on the stack, with D */
static int esc;                 /* in P-code: 1, or 2: S was left as it was */
static int pend;                /* D is not complete: B is to be extended, 1 with its sign, 2 with 0 */
static int flags;               /* Z and N are right for D, or if pend, for B */
static int dvar, xvar;          /* the local variable whose value D, X has, or NONE */
static int inx;                 /* the address is in X: 1, D is not touched; 2, and D is free; + xoff, xsym */
static int xoff, xsym;
static struct ins *opnd;        /* the right operand has not been loaded: it is this one */
static int taken;               /* there are pointers to local variables */
static int dead;                /* what comes next is reached only by a jump */
static int wrong;               /* this cannot be translated */
static int jumped;              /* how many jumps so far. Where they end is in reloff and relto until it is written */
#define DIRECT(frame) ((unsigned)(frame) < 1000)        /* (more could go round, below 0) */

/* jumps if not: eq ne lt le gt ge ltu leu gtu geu, for left - right, and for right - left */
static uchar unless[] = { 0x26, 0x27, 0x2c, 0x2e, 0x2f, 0x2d, 0x24, 0x22, 0x23, 0x25 };
static uchar unlessr[] = { 0x26, 0x27, 0x2f, 0x2d, 0x2c, 0x2e, 0x23, 0x25, 0x24, 0x22 };

static void raw(int v)
{
    if (real) putc(v & 255, out);
    at++;
}

/* D complete */
static void full(void)
{
    if (!pend) return;
    raw(pend == 1 ? 0x1d : 0x4f);
    flags = pend == 1;
    pend = 0;
}

/* an instruction, or a byte or two of one, that does not change the flags of D */
static void quiet(unsigned v)       /* (int has 16 bits on the CoCo, and $EC62 would be below 0) */
{
    full();
#ifndef OS9
    if (plain && (v == 0x14 || v == 0x1f06 || v == 0x1f60 || (v >> 8 == 0x10 && (v & 0xcf) != 0x83) || v >> 8 == 0x11)) fail("(this is no 6809 instruction)");
#endif
    if (v > 255) raw(v >> 8);
    raw(v);
}

static void op(unsigned v)
{
    quiet(v);
    flags = 0;
}

static void raw2(int v)
{
    raw(v >> 8);
    raw(v);
}

/* the address of variable s, and v */
static void address(int s, int v)
{
    if (s && real) reference(at, s);
    raw2(v);
}

/* what follows an indexed instruction */
static void indexed(int reg, int off, int s)
{
    if (s) { raw(0x89 | reg); address(s, off); }
    else if (off == 0) raw(0x84 | reg);
    else if (off >= -16 && off < 16) raw(reg | (off & 31));
    else if (NEAR(off)) { raw(0x88 | reg); raw(off); }
    else { raw(0x89 | reg); raw2(off); }
}

static void index_(int v, int reg, int off)
{
    op(v + 0x20);
    indexed(reg, off, 0);
}
#define local(v, a) index_(v, RU, a)

static void fixed(int v, int s, int off)
{
    op(v + 0x30);
    address(s, off);
}

static void constant(int v, int s, int w)
{
    op(v);
    address(s, w);
}

/* what the 6309 has for D: of the same length as its twin for a 6809, which sets the flags only for half of D */
static void ofd(int v, int two)
{
    op(plain ? two : v);
    if (!plain) flags = 1;
}
#define CLRD 0x104f, 0x4f5f
#define LSLD 0x1048, 0x5849
#define ASRD 0x1047, 0x4756
#define LSRD 0x1044, 0x4456
#define COMD 0x1043, 0x4353

static void negate(void)
{
    if (!plain) { op(0x1040); flags = 1; return; }
    op(0x4050); quiet(0x82); raw(0);                                            /* nega negb sbca #0 */
}

/* instruction v with what i loads */
static void operand(int v, struct ins *i)
{
    static struct ins half;
    int k;

    if (plain && (v == ANDD || v == ORD || v == EORD)) {                        /* the two halves */
        if (i->s && i->op != E_ldg) {           /* an address: there are no halves of one */
            quiet(0x3406); constant(LDD, i->s, i->a);
            op((v & 0x8f) + 0x20); raw(0xe0); op((v & 0x8f) + 0x60); raw(0xe0);
            return;
        }
        v &= 0x8f;
        half = *i;
        if (i->op == E_con && !i->s) {
            for (k = 0; k < 2; k++, v |= 0x40) {
                op(v);
                raw(k ? i->a : i->a >> 8);
            }
            return;
        }
        operand(v, &half); half.a++; operand(v | 0x40, &half);
        return;
    }
    if (i->op == E_ldl) local(v, i->a);
    else if (i->op == E_ldg) fixed(v, i->s, i->a);
    else constant(v, i->s, i->a);
}

static void push(void)
{
    full();
    if (depth) quiet(0x3406);
    depth++;
    dvar = NONE;
}

/* D has been used up */
static void pop(void)
{
    pend = 0;
    if (--depth) { quiet(0x3506); flags = 0; dvar = NONE; }
}

/* local variable a has a new value */
static void changed(int a)
{
    if (dvar != NONE && dvar - a < 2 && a - dvar < 2) dvar = NONE;
    if (xvar != NONE && xvar - a < 2 && a - xvar < 2) xvar = NONE;
}

/* something has been stored by a pointer */
static void stored(void)
{
    if (taken) dvar = xvar = NONE;
}

static void xlocal(int a)
{
    if (xvar != a) local(LDX, a);
    xvar = a;
}

/* ------------------------------------------------------------- P-code */
static void enter(int shift)
{
    if (esc) return;
    full();
    if (depth == 0 && shift) quiet(0x3262);     /* leas 2,s */
    esc = shift ? 1 : 2;
}

static void leave(void)
{
    if (!esc) return;
    raw(2 * E_nat);
    if (depth == 0 && esc == 1) raw2(0x327e);
    esc = flags = 0;
    dvar = xvar = NONE;
}

/* how the depth changes with the instructions of the second table, from lld on */
static signed char change[] = {
    1, -3, -3, -1, 2, -2, -2, -2, -2, -2, -2, -2, -2, -2, -2, 0, 0, -1, -1, -1, /* lld to lshru */
    -3, -3, -1, 1, NONE & 127,                                                  /* lcmp to push */
    -2, -2, -2, -2, 0, -3, -1, 0, 0, 0, 0,                                      /* fadd to f2ul */
    3, -5, -5, -1, 4, -4, 0, -7, -3, -4, 4,                                     /* dld to dres */
    -4, -4, -4, -4, 2, 2, -2, -2, 2, -2,                                        /* dadd to d2f */
    -1, -1, -1, 0, 0, 0 };                                                      /* addv to erng */

static void pcode(struct ins *i)
{
    int o = final(i), v = i->a, s = i->s, after = depth, extra = 0;
    char *p;

    switch (i->op) {
    case E_call: after += (v >> 8) - (v & 255) / 2; break;
    case E_calli: after += (v >> 8) - (v & 255) / 2 - 1; break;
    case E_rt:                                  /* (these always have one) */
        extra = !(i->b >> 8);
        after += 1 - (i->b & 255) / 2;
        if (v == 0) dead = 1;                   /* _exit */
        break;
    case E_mul: case E_div: case E_divu: case E_mod: case E_modu: case E_shl: case E_shr: case E_shru: after--; break;
    case E_mov: after -= 2; break;
    case E_swp: case E_chk: case E_retl: break;
    case E_push:
        if (i == code || i[-1].op != E_con) wrong = 1;
        else after += (i[-1].a + 1) / 2 - 2;
        break;
    default:
        if (i->op < 128) wrong = 1;
        else after += change[i->op - 128];
    }
    if (i->op == E_call && !esc) {
        enter(depth || after);
        if (real) reference(at | 0x4000, s);
        s = 0;
        raw2(0x9d00 + NVEC + 3);                /* jsr < */
    } else {
        if (!esc) { enter(depth || after); raw2(0x9d00 + NVEC); }
        raw(o * 2);
    }
    if (i->op == E_rt) { raw(v); raw(i->b); }
    else if (o == E_lop) raw(v * 3);
    else for (p = spec[o]; *p; p++) {
        if (*p == 'p') { if (s && real) reference(at, s); raw(0); raw(0); raw(0); }
        else if (*p == 'w') raw2(v);
        else raw(v);
    }
    depth = after;
    if (depth < 0) wrong = 1;
    if (i->op == E_retl) { esc = 0; dead = 1; }
    else if (esc == 2) leave();
    else if (extra) { leave(); pop(); }
}

/* ------------------------------------------------------------- jumps */
static int *want;               /* by label: the depth there and 1, or 0 */

static void jump(struct ins *i, int cond)
{
    full();
    if (i->flag & FAR) {
        if (cond == 0x20) raw(0x16); else { raw(0x10); raw(cond); }
        raw2(seen[i->s] - at - 2);
    } else {
        raw(cond);
        raw(seen[i->s] - at - 1);
    }
    if (jumped == 2 * MAXR) wrong = 1; else if (!real) reloff[jumped++] = at;
    if (want[i->s] == 0) want[i->s] = depth + 1;
    else if (want[i->s] != depth + 1) wrong = 1;
}

/* D has been compared: it goes, and a jump if the condition is not so */
static void jumpif(struct ins *i, int cond)
{
    pend = 0;
    if (--depth) { quiet(0x3506); dvar = NONE; flags = 0; }
    jump(i, cond);
}

/* D and constant w: condition c, as in unless */
static void compare(struct ins *i, int c, int w)
{
    if (pend == 1 && NEAR(w) && c < 6) { pend = 0; quiet(0xc1); raw(w); }
    else if (pend == 2 && BYTE(w)) {
        pend = 0;
        quiet(0xc1); raw(w);
        if (c >= 2 && c < 6) c += 4;
    } else if (w == 0 && (c == 2 || c == 5)) { quiet(0x4d); jumpif(i, c == 2 ? 0x2a : 0x2b); return; }
    else constant(CMPD, 0, w);
    jumpif(i, unless[c]);
}

/* ------------------------------------------------------------- the rest */
#define OPERAND 1               /* its right side can be a constant or a variable */
#define FROM 2                  /* from an address, a value */
#define TO 4                    /* a value to an address */
#define SHIFT 8                 /* by a constant, in place */
#define LOW 16                  /* the value's low byte is enough */
#define SMALL 32                /* its right side can be a constant from 1 to 255 */
static uchar how[256];

static void prepare(void)
{
    static uchar list[] = {
        E_addp, 1, E_sub, 1, E_mul, 1, E_addv, 1, E_subv, 1, E_and, 1, E_or, 1, E_xor, 1,
        E_jeq, 1, E_jne, 1, E_jlt, 1, E_jle, 1, E_jgt, 1, E_jge, 1, E_jltu, 1, E_jleu, 1, E_jgtu, 1, E_jgeu, 1,
        E_ldi, 2, E_ldo, 2, E_ldc, 2, E_ldu, 2, E_pinc, 2, E_incm, 2, E_pincc, 2, E_incmc, 2, E_lld, 2,
        E_sai, 4, E_sao, 4, E_sac, 4 | LOW, E_lsa, 4,
        E_shl, 8, E_shr, 8, E_shru, 8, E_divu, 8, E_modu, 8 };
    int k;

    for (k = 0; k < sizeof list; k += 2) how[list[k]] = list[k + 1];
    if (plain) how[E_mul] = SMALL;
    want = labpos;
}

/* what the instruction after i does, if no jump goes there */
static int next(struct ins *i)
{
    return i + 1 < code + n && !(i[1].flag & HERE) ? how[i[1].op] : 0;
}

/* for i, whose value is next's operand or address: it need not be loaded. How: as inx */
static int later(struct ins *i, int nx)
{
    if (depth && (nx & OPERAND || (nx & SMALL && i->op == E_con && i->s == 0 && i->a > 0 && i->a < 256))) { opnd = i; return 1; }
    if ((nx & FROM) || (depth && (nx & TO))) {
        if (nx & LOW) pend = 0;
        if (i->op == E_ldl) xlocal(i->a);
        else {
            if (i->op == E_lal) local(LEAX, i->a);
            else operand(LDX, i);
            xvar = NONE;
        }
        inx = 1;
        xoff = xsym = 0;
        return 1;
    }
    return 0;
}

static void load(struct ins *i, int nx)
{
    int k;

    if (i->op == E_con && depth && (nx & SHIFT)) {
        k = i->a;
        if (i[1].op == E_divu || i[1].op == E_modu ? k > 0 && (k & (k - 1)) == 0 : k >= 0 && k < 16) { opnd = i; return; }
    }
    if (later(i, nx)) return;
    if (i->op == E_ldl && dvar == i->a) { push(); dvar = i->a; return; }
    push();
    if (i->op == E_con && i->a == 0) ofd(CLRD);
    else operand(LDD, i);
    if (i->op == E_ldl) dvar = i->a;
    flags = i->op == E_ldl || i->op == E_ldg;
}

static void loadl(int a, int nx, struct ins *i)
{
    i->op = E_ldl; i->a = a; i->s = 0;
    load(i, nx);
}

/* X = twice local variable a. D stays; if it is free: not */
static void doubled(int a, int isfree)
{
    if (!plain) { xlocal(a); quiet(0x1030); raw(0x11); return; }                /* addr x,x */
    full();
    if (!isfree) quiet(0x3406);
    if (dvar != a) local(LDD, a);
    op(0x5849); quiet(0x1f01);
    if (!isfree) { quiet(0x3506); flags = 0; } else dvar = NONE;
}

/* v with the word at the address that is on top; the address goes. More: + this */
static void access(int v, int more)
{
    if (!inx) { full(); quiet(0x1f01); xvar = NONE; xoff = xsym = 0; }
    op(v + 0x20);
    indexed(RX, xoff + more, xsym);
}

/* and to where it came from */
static void back_(int v)
{
    op(v + 0x20);
    indexed(RX, xoff, xsym);
}

/* the address on top is used: the value comes in its place */
static void from(void)
{
    if (inx == 1) push();
    dvar = NONE;
}

/* or: the value under it is on top */
static void to(void)
{
    if (inx != 1) {
        if (!inx) { full(); quiet(0x1f01); xvar = NONE; xoff = xsym = 0; inx = 2; }
        quiet(0x3506);
        dvar = NONE;
        depth--;
    }
}

static void times(int v, int k)
{
    while (k--) op(v);
}

static void twice(int v, int two, int k) { while (k--) ofd(v, two); }

/* D and constant k */
static void mask(int k)
{
    if (k & 0xff00) {
        if (!plain) { constant(ANDD, 0, k); flags = 1; return; }
        op(0x84); raw(k >> 8);
        if ((k & 255) != 255) { op(0xc4); raw(k); }
        return;
    }
    pend = 0; op(0xc4); raw(k); pend = 2; flags = 1;
}

static void shift(struct ins *i)
{
    int k = opnd->a, o = i->op;

    if (o == E_divu || o == E_modu) {
        if (o == E_modu) { mask(k - 1); return; }
        for (o = 0; k > 1; k >>= 1) o++;
        k = o;
        o = E_shru;
    }
    if (k == 0) return;
    if (k >= 8 && o == E_shl) { pend = 0; quiet(0x1f98); op(0x5f); times(0x48, k - 8); return; }
    if (k >= 8) {
        op(0x1f89);
        times(o == E_shr ? 0x57 : 0x54, k - 8);
        pend = o == E_shr ? 1 : 2;
        flags = k > 8;
        return;
    }
    if (o == E_shl) twice(LSLD, k); else if (o == E_shr) twice(ASRD, k); else twice(LSRD, k);
}

/* the right operand: opnd, or on the stack (then it is the left one that is there, and D the right) */
static int binary(int v)
{
    if (opnd) { operand(v, opnd); return 1; }
    if (plain && (v == ANDD || v == ORD || v == EORD)) {
        v = (v & 0x8f) + 0x20;
        op(v); raw(0xe0);                       /* ,s+ */
        op(v | 0x40); raw(0xe0);
    } else {
        op(v + 0x20);
        raw(0xe1);                              /* ,s++ */
    }
    depth--;
    return 0;
}

/* an error by crun, P-code o, unless a jump by cond goes beyond it */
static void unlesserror(int cond, int o)
{
    raw(cond); raw(4);
    raw2(0x9d00 + NVEC); raw(2 * E_lop); raw((o - 128) * 3);
}

/* x = local variable a, compared with a constant or variable b: jump by condition c */
static void looped(struct ins *i, int c, int isvar)
{
    if (isvar) local(CMPX, i->b);
    else constant(CMPX, 0, i->b);
    jump(i, unless[c]);
}

/* the b bytes at a in sbuf, which come after this code, to the address on top: tfr d,y  leax text,pcr  ldw #  tfm x+,y+  jmp ,x */
static void text(int a, int b)
{
    static uchar copy[] = { 0x1f, 2, 0x30, 0x8c, 9, 0x10, 0x86, 0, 0, 0x11, 0x38, 0x12, 0x6e, 0x84 };
    int k;

    full();
    if (plain) {
        /* tfr d,y  leax text,pcr  ldb #  loop: lda ,x+  sta ,y+  decb  bne loop  jmp ,x: and if b is more than 256 all that as often */
        static uchar loop[] = { 0x1f, 2, 0x30, 0x8c, 0, 0xc6, 0, 0xa6, 0x80, 0xa7, 0xa0, 0x5a, 0x26, 0xf9 };
        int more = (b - 1) >> 8;

        loop[4] = more ? 21 : 11; loop[6] = b;
        for (k = 0; k < sizeof loop; k++) {
            if (k == 5 && more) { raw(0x86); raw(more + 1); raw2(0x3402); }     /* lda #  pshs a */
            raw(loop[k]);
        }
        if (more) { raw2(0x6ae4); raw2(0x26f5); raw2(0x3502); }                 /* dec ,s  bne loop  puls a */
        raw2(0x6e84);
    } else {
        copy[7] = b >> 8; copy[8] = b;
        for (k = 0; k < sizeof copy; k++) raw(copy[k]);
    }
    for (k = 0; k < b; k++) raw(sbuf[a + k]);
    xvar = NONE; stored(); pop();
}

static void translate(struct ins *i)
{
    static struct ins one, two;
    struct ins *r = opnd;
    int o = i->op, a = i->a, b = i->b, s = i->s, nx = next(i), k;

    if (o >= E_jeq && o <= E_jgeu) {
        k = o - E_jeq;
        if (r && r->op == E_con && r->s == 0) compare(i, k, r->a);
        else jumpif(i, binary(CMPD) ? unless[k] : unlessr[k]);
        opnd = 0;
        return;
    }
    if (o >= E_jieq && o <= E_jige) { compare(i, o - E_jieq, a); return; }
    if (o >= E_jleq && o <= E_jlge) {
        k = xvar != a;
        xlocal(a);
        if (k && b == 0 && o <= E_jlne) jump(i, unless[o - E_jleq]);
        else looped(i, o - E_jleq, 0);
        return;
    }
    if (o >= E_jvlt && o <= E_jvge) { xlocal(a); looped(i, o - E_jvlt + 2, 1); return; }
    switch (o) {
    case E_con: case E_ldl: case E_ldg: case E_lag: load(i, nx); return;
    case E_lap: push(); op(LDD); if (real) { reference(at | 0x8000u, s); about[s] |= TAKEN; } raw2(0); return;
    case E_ldl2: loadl(a, 0, &one); loadl(b, nx, &two); return;
    case E_lal:
        if (later(i, nx & (FROM | TO))) return;
        push(); local(LEAX, a); quiet(0x1f10); xvar = NONE;
        return;
    case E_stl:
        full(); changed(a); local(STD, a); dvar = a; flags = 1; pop();
        return;
    case E_tel: full(); changed(a); local(STD, a); dvar = a; flags = 1; return;
    case E_stg: full(); fixed(STD, s, a); pop(); return;
    case E_teg: full(); fixed(STD, s, a); flags = 1; return;
    case E_ldlc: push(); local(LDB, a); pend = flags = 1; return;
    case E_ldgc: push(); fixed(LDB, s, a); pend = flags = 1; return;
    case E_stlc: pend = 0; changed(a); changed(a - 1); local(STB, a); pop(); return;
    case E_stgc: pend = 0; fixed(STB, s, a); pop(); return;
    case E_ldc: case E_ldu: from(); access(LDB, 0); pend = o == E_ldc ? 1 : 2; flags = 1; break;
    case E_ldi: from(); access(LDD, 0); flags = 1; break;
    case E_ldo: from(); access(LDD, a); flags = 1; break;
    case E_lld:
        from();
        if (plain) { access(LDD, 2); quiet(0x3406); back_(LDD); flags = 1; }
        else { access(0x10cc, 0); quiet(0x1038); }
        depth++;
        break;
    case E_sai: to(); access(STD, 0); stored(); pop(); break;
    case E_sao: to(); access(STD, a); stored(); pop(); break;
    case E_sac: to(); pend = 0; access(STB, 0); stored(); pop(); break;
    case E_lsa:
        to(); full();
        if (plain) { access(STD, 0); quiet(0x3506); access(STD, 2); }
        else { quiet(0x1039); access(0x10cd, 0); }
        stored(); depth--; pop();
        break;
    case E_sti: full(); op(STD + 0x20); raw(0xf1); stored(); depth--; pop(); return;
    case E_stc: pend = 0; op(STB + 0x20); raw(0xf1); stored(); depth--; pop(); return;
    case E_tei: full(); op(STD + 0x20); raw(0xf1); stored(); depth--; flags = 1; return;
    case E_tec: full(); op(STB + 0x20); raw(0xf1); stored(); depth--; return;
    case E_lsti:
        if (plain) { op(0xae); raw(0x62); op(0xed); raw(0x84); quiet(0x3506); op(0xed); raw(2); quiet(0x3262); }
        else { quiet(0x1039); quiet(0x3510); op(0x10ed); raw(0x84); }
        xvar = NONE; stored(); depth -= 2; pop(); return;
    case E_pinc: case E_incm:
        from(); access(LDD, 0);
        if (o == E_pinc && plain) { constant(ADDD, 0, a); back_(STD); constant(SUBD, 0, a); }
        else if (o == E_pinc) { quiet(0x1f06); constant(ADDW, 0, a); back_(STW); }
        else { constant(ADDD, 0, a); back_(STD); }
        stored();
        break;
    case E_pincc: case E_incmc:
        from(); access(LDB, 0);
        if (o == E_pincc) { quiet(0x1f98); quiet(0x8b); raw(a); back_(0x87); }
        else { quiet(0xcb); raw(a); back_(STB); }
        stored();
        pend = 1; flags = 0;
        break;
    case E_adi: case E_adp:
        if (nx & (FROM | TO)) {
            full(); quiet(0x1f01); xvar = NONE; inx = 2; xoff = a; xsym = s;
            return;
        }
        constant(ADDD, s, a); dvar = NONE; flags = 1;
        return;
    case E_adl:
        op(0x30); raw(0xcb); index_(LEAX, RX, a);       /* leax d,u  leax a,x */
        xvar = dvar = NONE;
        if (nx & (FROM | TO)) { inx = 2; xoff = xsym = 0; return; }
        quiet(0x1f10);
        return;
    case E_ixg2:
        ofd(LSLD);
        if (nx & (FROM | TO)) { quiet(0x1f01); xvar = NONE; inx = 2; xoff = a; xsym = s; return; }
        constant(ADDD, s, a); dvar = NONE; flags = 1;
        return;
    case E_addl: local(ADDD, a); dvar = NONE; flags = 1; return;
    case E_subl: local(SUBD, a); dvar = NONE; flags = 1; return;
    case E_addp: binary(ADDD); opnd = 0; dvar = NONE; flags = 1; return;
    case E_sub:
        if (binary(SUBD)) flags = 1; else negate();
        opnd = 0; dvar = NONE;
        return;
    case E_addv: binary(ADDD); unlesserror(0x28, E_eovf); opnd = 0; dvar = NONE; flags = 1; return;
    case E_subv:
        if (r) operand(SUBD, r);
        else {                                  /* (-32768 is not to be negated) */
            if (plain) { quiet(0x3406); op(0xec); raw(0x62); op(0xa3); raw(0xe1); quiet(0x3262); }
            else { quiet(0x1f06); quiet(0x3506); op(0x1032); raw(0x60); }
            depth--;
        }
        unlesserror(0x28, E_eovf); opnd = 0; dvar = NONE; flags = 1;
        return;
    case E_negv:
        if (plain) { quiet(0x3406); op(LDD); raw2(0); op(0xa3); raw(0xe1); } else op(0x1040);
        unlesserror(0x28, E_eovf); dvar = NONE; flags = 1; return;
    case E_rng:
        if (a) { constant(SUBD, 0, a); dvar = NONE; }
        constant(CMPD, 0, b); unlesserror(0x25, E_erng); flags = 0;
        return;
    case E_and: binary(ANDD); opnd = 0; dvar = NONE; flags = !plain; return;
    case E_or: binary(ORD); opnd = 0; dvar = NONE; flags = !plain; return;
    case E_xor: binary(EORD); opnd = 0; dvar = NONE; flags = !plain; return;
    case E_mul:
        if (r && r->op == E_con && r->a > 0 && r->a <= 16 && (r->a & (r->a - 1)) == 0) for (k = r->a; k > 1; k >>= 1) ofd(LSLD);
        else if (plain) {                       /* by a constant that is a byte: pshs a  lda #  mul  pshs d  lda #  ldb 2,s  mul  addb ,s  tfr b,a  ldb 1,s  leas 3,s */
            quiet(0x3402); quiet(0x86); raw(r->a); raw(0x3d); raw2(0x3406); raw(0x86); raw(r->a); raw2(0xe662); raw(0x3d); raw2(0xebe4); raw2(0x1f98); raw2(0xe661); raw2(0x3263);
        } else { binary(MULD); quiet(0x1f60); }
        opnd = 0; dvar = NONE; flags = 0;
        return;
    case E_shl: case E_shr: case E_shru: case E_divu: case E_modu: shift(i); opnd = 0; dvar = NONE; return;
    case E_andi:
        mask(a);
        dvar = NONE;
        return;
    case E_neg: negate(); dvar = NONE; return;
    case E_com: ofd(COMD); dvar = NONE; return;
    case E_lsl1: ofd(LSLD); dvar = NONE; return;
    case E_sxt: if (!pend) flags = 0; pend = 1; dvar = NONE; return;
    case E_zxt: if (!pend) flags = 0; pend = 2; dvar = NONE; return;
    case E_not: constant(SUBD, 0, 1); constant(LDD, 0, 0); op(0x59); dvar = NONE; flags = 1; return;
    case E_dup: k = dvar; push(); dvar = k; return;
    case E_drop: pop(); return;
    case E_ldup: full(); quiet(0xae); raw(0xe4); quiet(0x3406); quiet(0x3410); flags = 0; xvar = NONE; depth += 2; return;
    case E_ltst: full(); binary(ORD); dvar = NONE; flags = !plain; return;
    case E_i2l:
        full();
        if (plain) { quiet(0x3406); op(0x1f89); op(0x1d); op(0x1f89); }         /* tfr a,b  sex  tfr a,b */
        else { quiet(0x1f06); op(0x14); quiet(0x1038); }
        depth++; dvar = NONE; return;
    case E_ladd:
        if (plain) {    /* pshs d  ldd 2,s  addd 6,s  std 6,s  puls d  adcb 3,s  adca 2,s  leas 4,s */
            quiet(0x3406); op(0xec62); op(0xe366); op(0xed66); op(0x3506); op(0xe963); op(0xa962); op(0x3264);
            depth -= 2; dvar = NONE;
            return;
        }
        op(LDW + 0x20); raw(0xe1); op(ADDW + 0x20); raw(0x62); op(0x10a9); raw(0xe1); op(STW + 0x20); raw(0xe4);
        depth -= 2; dvar = NONE;
        return;
    case E_inl:
    case E_incl:
        changed(a);
        if (b == 1) { op(0x6c); indexed(RU, a + 1, 0); quiet(0x26); raw(a >= -16 && a < 16 ? 2 : NEAR(a) ? 3 : 4); op(0x6c); indexed(RU, a, 0); }
        else { xlocal(a); index_(LEAX, RX, b); local(STX, a); }
        return;
    case E_incg: xvar = NONE; fixed(LDX, s, a); index_(LEAX, RX, b); fixed(STX, s, a); return;
    case E_sil:
        changed(a);
        if (!depth && b == 0) { ofd(CLRD); local(STD, a); dvar = a; flags = 1; }
        else { constant(LDX, 0, b); local(STX, a); xvar = a; }
        return;
    case E_sig: xvar = NONE; constant(LDX, 0, b); fixed(STX, s, a); return;
    case E_mvl:
        if (dvar == a) { changed(b); local(STD, b); if (dvar == NONE) dvar = b; }
        else { xlocal(a); changed(b); local(STX, b); xvar = b; }
        return;
    case E_lxc: push(); xlocal(a); op(LDB + 0x20); indexed(RX, b, s); pend = flags = 1; return;
    case E_lx2: k = dvar; push(); dvar = k; doubled(a, 1); op(LDD + 0x20); indexed(RX, b, s); xvar = dvar = NONE; flags = 1; return;
    case E_sxc: pend = 0; xlocal(a); op(STB + 0x20); indexed(RX, b, s); stored(); pop(); return;
    case E_sx2: full(); doubled(a, 0); op(STD + 0x20); indexed(RX, b, s); xvar = NONE; stored(); pop(); return;
    case E_zxc: xlocal(a); op(0x6f); indexed(RX, b, s); stored(); return;
    case E_zx2:
        doubled(a, !depth);
        if (plain) { op(0x6f); indexed(RX, b, s); op(0x6f); indexed(RX, b + 1, s); xvar = NONE; stored(); return; }
        if (depth) { quiet(0x105f); op(STW + 0x20); } else { op(0x104f); dvar = NONE; op(STD + 0x20); }
        indexed(RX, b, s); xvar = NONE; stored();
        return;
    case E_ldcp: push(); xlocal(a); op(LDB + 0x20); raw(0x80); changed(a); local(STX, a); xvar = a; pend = 1; flags = 0; return;
    case E_stcp: pend = 0; xlocal(a); op(STB + 0x20); raw(0x80); stored(); changed(a); local(STX, a); xvar = a; pop(); return;
    case E_ldip: push(); xlocal(a); op(LDD + 0x20); raw(0x81); changed(a); local(STX, a); xvar = a; return;
    case E_ldcv: push(); xlocal(a); index_(LDB, RX, 0); pend = flags = 1; return;
    case E_ldpv: push(); xlocal(a); index_(LDD, RX, 0); flags = 1; return;
    case E_ldov: push(); xlocal(a); index_(LDD, RX, b); flags = 1; return;
    case E_avl:
        if (depth && plain) { quiet(0x3406); local(LDD, a); local(ADDD, b); changed(b); local(STD, b); quiet(0x3506); flags = 0; return; }
        if (depth) { local(LDW, a); local(ADDW, b); changed(b); local(STW, b); return; }
        if (dvar != a) local(LDD, a);
        local(ADDD, b); changed(b); local(STD, b); dvar = b; flags = 1;
        return;
    case E_jmp: jump(i, 0x20); dead = 1; return;
    case E_jf: case E_jt:
        if (pend) { if (!flags) { pend = 0; quiet(0x5d); } pend = 0; }
        else if (!flags) { if (plain) { quiet(CMPD); raw2(0); } else quiet(0x104d); }
        jumpif(i, o == E_jf ? 0x27 : 0x26);
        return;
    case E_caseq:
        full();
        if (a || !flags) { quiet(CMPD); raw2(a); }
        flags = 0;
        if (--depth) { quiet(0x26); raw(i->flag & FAR ? 5 : 4); quiet(0x3506); jump(i, 0x20); }
        else jump(i, 0x27);
        depth++;
        return;
    case E_nlgt: case E_nlge: case E_nvgt: case E_nvge:
        xlocal(a); op(0x30); raw(1); changed(a); local(STX, a); xvar = a;
        looped(i, o == E_nlgt || o == E_nvgt ? 4 : 5, o >= E_nvgt);
        return;
    case E_txt: text(a, b); break;
    case E_ret: full(); raw2(0x0e00 + NVEC + 6); dead = 1; return;
    case E_retf: full(); raw2(0x0e00 + NVEC + 9); dead = 1; return;
    default: wrong = 1;
    }
    inx = 0;
}

/* those that crun does */
static int isfar(struct ins *i)
{
    if (plain && i->op == E_mul && !opnd) return 1;
    switch (i->op) {
    case E_call: case E_calli: case E_rt: case E_div: case E_mod: case E_mov: case E_swp: case E_chk: case E_retl: return 1;
    case E_shl: case E_shr: case E_shru: case E_divu: case E_modu: return !opnd;
    case E_lld: case E_lsa: case E_lsti: case E_ldup: case E_ltst: case E_i2l: case E_ladd:
    case E_addv: case E_subv: case E_negv: return 0;
    }
    return i->op >= 128 && i->op < 200;
}

/* the function once */
static void pass(int frame)
{
    struct ins *i, *end = code + n;
    int l, high = code->flag & LINE, low = code->low, first;

    for (l = 1; l <= labels; l++) want[l] = 0;
    at = nrel = lp = jumped = 0;
    firstline();
    raw2(frame + 2);
    line = lineof(code);
    linoff[nlin] = at; linline[nlin++] = line;
    raw(2 * E_nat);
    if (DIRECT(frame)) {
        raw2(NEAR(-frame - 2) ? frame + 2 <= 16 ? 0x2012 : 0x2013 : 0x2014);    /* bra */
        raw2(0x9e00 + PGW); raw2(0x3520); raw2(0x3470); raw2(0x33e4);   /* ldx <PGW  puls y  pshs x,y,u  leau ,s */
        raw(0x30); indexed(RS, -frame - 2, 0);          /* leax -frame,s */
        raw2(0x9c00 + HLIM); raw2(0x2402); raw2(0x9d00 + NVEC + 12);    /* cmpx <HLIM  bhs  jsr <  */
        raw2(0x1f14);                                   /* tfr x,s */
    }
    depth = esc = pend = flags = inx = dead = 0;
    dvar = xvar = NONE;
    opnd = 0;
    for (i = code; i <= end; i++) {
        if (i->flag & HERE) {
            leave();
            full();
            first = lp;
            do {
                l = abs(order[lp]);
                if (!want[l]) continue;
                if (dead) { depth = want[l] - 1; dead = 0; }
                else if (want[l] != depth + 1) wrong = 1;
            } while (order[lp++] > 0);
            if (dead) depth = dead = 0;         /* only from further on: the beginning of a loop, a case */
            while (first < lp) { l = abs(order[first++]); want[l] = depth + 1; seen[l] = at; }
            dvar = xvar = NONE;
            flags = 0;
        }
        if (i == end) break;
        if (real && (i->low != low || (i->flag & LINE) != high)) {
            low = i->low; high = i->flag & LINE;
            line = lineof(i);
            newline(line);
        }
        if (real && i->op == E_rng) rangeof(i);
        if (isfar(i)) pcode(i);
        else if (esc && (i->op == E_ret || i->op == E_retf)) { raw(2 * i->op); esc = 0; dead = 1; }
        else { leave(); translate(i); }
    }
}

/* a function as native code; 0: that is not possible */
static int native(int number, int frame)
{
    struct ins *i, *end = code + n;
    int more, d, k, size, last = line;
    long where = ftell(out);

    taken = wrong = real = 0;
    for (i = code; i < end; i++) { i->flag &= ~STATE; if (i->op == E_lal || i->op == E_adl) taken = 1; }
    do {
        pass(frame);
        more = k = 0;
        for (i = code; i < end && !wrong; i++) {
            if (!isjump(i->op)) continue;
            d = seen[i->s] - reloff[k++];
            if (!NEAR(d) && !(i->flag & FAR)) { i->flag |= FAR; more = 1; }
        }
    } while (more && !wrong);
    size = at;
#ifndef OS9
    if (wrong) fprintf(stderr, "c2n: %s stays P-code\n", name);
#endif
    if (!wrong && size <= 7680) {
        real = 1;
        pass(frame);
        if (at != size) fail("(c2n is wrong here)");
        for (d = 1; d <= labels; d++) seen[d] = 0;
        define(number, 1 | flt | (DIRECT(frame) ? 32 : 0), at, where);
        writelists();
    } else wrong = 1;
    at = -1;
    line = last;
    return !wrong;
}

/* the functions that are to be native: all, or those that a file names */
static char *chosen = 0;

static void choose(char *file)
{
    FILE *f = fopen(file, "r");
    int c, k = 0;

    if (!f) { fprintf(stderr, "c2n: cannot open %s\n", file); exit(1); }
    chosen = room(CHOSEN);
    do {
        c = getc(f);
        if (k > CHOSEN - 2) fail("too many names");
        if (c == EOF || c == ' ' || c == '\n' || c == '\r') { if (k && chosen[k - 1]) chosen[k++] = 0; }
        else chosen[k++] = c;
    } while (c != EOF);
    fclose(f);
}

static int ischosen(void)
{
    char *p;

    if (!chosen) return 1;
    for (p = chosen; *p; p += strlen(p) + 1) if (strcmp(p, name) == 0) return 1;
    return 0;
}
