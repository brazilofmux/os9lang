/* SPECIAL-NAMES, and the PROGRAM COLLATING SEQUENCE */
#include "cob.h"

int currency = '$', symbols = 0, highest = 255, lowest = 256;
#define NAMES 40
enum { SYMBOL, CLASS, ALPHABET, DEVICE };
static struct { unsigned name; uchar kind; int what; } names[NAMES];    /* what: the character; the number of its data (an alphabet: 0 if it is ours) */
static int nnames = 0, sequence = 0;    /* the alphabet of the program, a name in keep's memory */
static int known = -1;                  /* the number of its table, -1: not looked for */

void newspecial(void)
{
    currency = '$'; symbols = 0; highest = 255; lowest = 256;
    nnames = sequence = 0; known = -1;
    pointis = '.'; crtname = cursorname = 0;
}

static int find(int kind)
{
    char s[256];
    int k;

    for (k = 0; k < nnames; k++) if (names[k].kind == kind) { fetch(names[k].name, s); if (strcmp(s, tbuf) == 0) return k + 1; }
    return 0;
}

static void add(unsigned name, int kind, int what)
{
    if (nnames == NAMES) fatal("there are too many names here", 0);
    names[nnames].name = name; names[nnames].kind = kind; names[nnames++].what = what;
    symbols = 1;
}

int symbolic(void) { int k = tok == T_NAME ? find(SYMBOL) : 0; return !k ? 0 : names[k - 1].what ? names[k - 1].what : 256; }
int classnamed(void) { int k = find(CLASS); return k ? names[k - 1].what : 0; }

static char *devices[] = { "SYSIN", "SYSIPT", "SYSOUT", "SYSLIST", "SYSLST", "SYSPUNCH", "SYSERR", "CONSOLE", "PRINTER", 0 };
static int isdevice(void)
{
    int k;

    if (tok == T_NAME) for (k = 0; devices[k]; k++) if (strcmp(devices[k], tbuf) == 0) return 1;
    return 0;
}
int mnemonic(void) { return isdevice() || find(DEVICE); }

static unsigned aname(void)
{
    unsigned n;

    have(W_IS);
    if (tok != T_NAME) error("a name is missing", tbuf);
    n = keep(tbuf, tlen);
    next();
    return n;
}

/* a literal's character: also its number, from 1 on */
static int onechar(void)
{
    int c = figure(tok);

    if (c) c &= 255;
    else if (tok == T_STR && tlen == 1) c = *tbuf & 255;
    else if (tok == T_NUM && !strchr(tbuf, '.') && atoi(tbuf) > 0 && atoi(tbuf) < 257) c = atoi(tbuf) - 1;
    else error("a character is missing", tbuf);
    next();
    return c;
}

/* the characters named here, one after another, into places of a table of 256: how is 0 for a class: 1 for each; else in which order they come */
static int characters(uchar *t, int how)
{
    int n = 0, a, b, k, some = 0;

    memset((char *)t, 0, 256);
    for (;;) {
        if (tok == T_STR && tlen != 1) {
            for (k = 0; k < tlen; k++) { a = tbuf[k] & 255; if (how && !t[a]) t[a] = ++n; else if (!how) t[a] = 1; }
            next(); some = 1;
            continue;
        }
        if (tok != T_STR && tok != T_NUM && !figure(tok)) break;
        a = onechar(); some = 1;
        if (tok == W_THRU || tok == W_THROUGH) {
            next();
            b = onechar();
            for (k = a; ; k += a < b ? 1 : -1) { if (how) t[k] = ++n; else t[k] = 1; if (k == b) break; }
            continue;
        }
        if (how) t[a] = ++n; else t[a] = 1;
        while (how && have(W_ALSO)) t[onechar()] = n;
    }
    if (!some) error("a literal is missing", tbuf);
    if (how) for (k = 0; k < 256; k++) if (!t[k]) t[k] = ++n;       /* the others follow. (Never more than 256: 256 is 0, and made less below) */
    if (how) for (k = 0; k < 256; k++) t[k]--;
    return n;
}

static int table(uchar *t)
{
    int k, g = ++things;

    begindata(g);
    for (k = 0; k < 256; k++) databyte(t[k]);
    enddata();
    return g;
}

static void alphabet(void)
{
    uchar t[256];
    unsigned n = aname();

    have(W_IS);
    if (is("NATIVE") || is("STANDARD-1") || is("STANDARD-2")) { next(); add(n, ALPHABET, 0); return; }
    if (tok == T_NAME) error("this alphabet is not known", tbuf);
    characters(t, 1);
    add(n, ALPHABET, table(t));
    if (n && sequence) {
        char s[256], q[256];
        int k, hi = -1, lo = 256;

        fetch(sequence, s); fetch(n, q);
        if (strcmp(s, q)) return;
        for (k = 0; k < 256; k++) { if (t[k] < lo) lo = t[lowest = k]; if (t[k] >= hi) hi = t[highest = k]; }
        if (!lowest) lowest = 256;
        if (!highest) highest = 256;
    }
}

void collating(void)
{
    next(); have(W_IS);
    if (tok != T_NAME) error("the name of an alphabet is missing", tbuf);
    sequence = keep(tbuf, tlen);
    next();
}

int ordernamed(void)
{
    int k;

    if (tok != T_NAME) error("the name of an alphabet is missing", tbuf);
    if (is("NATIVE") || is("STANDARD-1") || is("STANDARD-2")) { next(); return 0; }
    k = find(ALPHABET);
    if (!k) error("there is no ALPHABET of this name", tbuf);
    next();
    return names[k - 1].what;
}

int order(void)
{
    char s[256];
    int k;

    if (known < 0) {
        known = 0;
        if (sequence) {
            fetch(sequence, s);
            for (k = 0; k < nnames; k++) if (names[k].kind == ALPHABET) { char t[256]; fetch(names[k].name, t); if (strcmp(s, t) == 0) break; }
            if (k == nnames) error("there is no ALPHABET of this name for the PROGRAM COLLATING SEQUENCE", s);
            known = names[k].what;
        }
    }
    return known;
}

/* SWITCH-1 IS name ON STATUS IS condition OFF STATUS IS condition: a field with 0 or 1 */
static void aswitch(void)
{
    int k, on, c;
    char v[4];

    k = atoi(strrchr(tbuf, '-') + 1);
    if (k > 15) error("this is no switch", tbuf);
    k = external1(k);
    next(); have(W_IS);
    if (tok == T_NAME) { nameit(k); next(); }
    while (tok == W_ON || tok == W_OFF) {
        on = tok == W_ON;
        next(); have(W_STATUS); have(W_IS);
        if (tok != T_NAME) error("the name of a condition is missing", tbuf);
        c = newitem();
        nameit(c);
        item(c)->level = 88; item(c)->type = F_COND; item(c)->parent = k;
        { unsigned h = keep(on ? "S1" : "S0", 2); v[0] = h >> 8; v[1] = h; v[2] = v[3] = 0; }
        item(c)->value = keep(v, 4);
        next();
    }
}

static int isswitch(void) { return tok == T_NAME && (strncmp(tbuf, "SWITCH-", 7) == 0 || strncmp(tbuf, "UPSI-", 5) == 0); }

static void symbolics(void)
{
    unsigned n[20];
    int k, m;

    if (is("CHARACTER")) next(); else have(W_CHARACTERS);
    do {
        for (k = 0; tok == T_NAME && k < 20; k++) n[k] = keep(tbuf, tlen), next();
        have(W_IS); have(W_ARE);
        for (m = 0; m < k; m++) { if (tok != T_NUM) error("the number of a character is missing", tbuf); add(n[m], SYMBOL, onechar()); }
    } while (tok == T_NAME && !is("ALPHABET") && !is("CLASS") && !is("CRT") && !is("CURSOR") && !is("SYMBOLIC") && !is("C01") && !is("FORMFEED") && !isswitch() && !isdevice());
}

void special(void)
{
    uchar t[256];
    unsigned n;

    next(); want('.', "a period is missing");
    while (tok != W_DATA && tok != W_PROCEDURE && tok != W_INPUT_OUTPUT && tok != T_END) {
        if (is("CRT")) { next(); want(W_STATUS, "STATUS is missing"); crtname = aname(); }
        else if (is("C01") || is("FORMFEED")) { next(); pagename = aname(); }
        else if (is("CURSOR")) { next(); cursorname = aname(); }
        else if (isdevice()) { next(); if (tok == W_IS || tok == T_NAME) add(aname(), DEVICE, 0); }
        else if (is("ALPHABET")) { next(); alphabet(); }
        else if (is("CLASS")) { next(); n = aname(); have(W_IS); characters(t, 0); add(n, CLASS, table(t)); }
        else if (is("SYMBOLIC")) { next(); symbolics(); }
        else if (isswitch()) aswitch();
        else if (have(W_CURRENCY)) {
            have(W_SIGN); have(W_IS);
            if (tok != T_STR || tlen != 1 || isdigit(*tbuf & 255) || strchr("ABCDPRSVXZ*+-,.;()\"/= ", *tbuf)) error("this cannot be the currency sign", tbuf);
            currency = toupper(*tbuf & 255);
            next();
        } else if (have(W_DECIMAL_POINT)) { have(W_IS); want(W_COMMA, "COMMA is missing"); pointis = ','; }
        else if (!have('.')) fatal("this is not known yet in SPECIAL-NAMES", tbuf);
    }
}
