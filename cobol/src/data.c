/* DATA DIVISION: items, pictures, where each is, and what is in them at the beginning */
#include "cob.h"

#define LEVELS 49
#define CHUNK 32
#define CHUNKS 64
static struct item *chunks[CHUNKS];
int nitems = 0;                         /* the last one's number: they begin with 1 */
static int heads[128];
static unsigned total = 0;              /* bytes in the storage */
static int infile = 0;                  /* the file whose records these are */
static int inlinkage = 0;
static int firstone = 0;                /* an item was declared */
int nlinks = 0;
struct tkey tkeys[TKEYS];
int ntkeys = 0;
#define ODOS 20
static struct { int table; unsigned name, least; int line; } odos[ODOS];
static int nodos = 0;

/* Programs in programs: the items of those around this one stay, for what is GLOBAL. Those of this one begin with firstitem */
#define DEEP 8
static int firsts[DEEP], deep = 0, firstitem = 1;
#define GLOBALS 60
static struct { uchar deep, base; int item, thing; unsigned at; } globals[GLOBALS];     /* thing, at: where, for its own program; base: or its number there */
static int nglobals = 0;
static struct { int item, base; } externs[40];      /* item 0: RETURN-CODE; -1: SWITCH-0 and so on */
static int nexterns = 0;

struct item *item(int k) { return chunks[(unsigned)k / CHUNK] + (unsigned)k % CHUNK; }

int newitem(void)
{
    int k = ++nitems;

    if (k / CHUNK == CHUNKS) fatal("there are too many items", 0);
    if (!chunks[k / CHUNK]) chunks[k / CHUNK] = (struct item *)room(CHUNK * sizeof(struct item));
    memset((char *)item(k), 0, sizeof(struct item));
    return k;
}

int hashof(char *s)
{
    unsigned h = 0;

    while (*s) h = (h * 5 + (*s++ & 255)) & 0x7fff;
    return (h ^ h >> 7) & 255;
}

void nameit(int k)
{
    struct item *i = item(k);

    i->name = keep(tbuf, tlen);
    i->hash = hashof(tbuf);
    i->link = heads[i->hash & 127];
    heads[i->hash & 127] = k;
}

static void relink(int k)
{
    struct item *i = item(k);

    if (!i->name) return;
    i->link = heads[i->hash & 127];
    heads[i->hash & 127] = k;
}

/* an address that is not the caller's, but set when the program begins */
static int newlink(void) { if (nlinks == 250) fatal("there are too many items that come from elsewhere", 0); return ++nlinks; }

static void isglobal(int k)
{
    if (nglobals == GLOBALS) fatal("there are too many GLOBAL items", 0);
    globals[nglobals].deep = deep; globals[nglobals++].item = k;
}

/* RETURN-CODE is there if the program wants it */
static int returncode(char *s)
{
    int k;
    struct item *i;

    if (strcmp(s, "RETURN-CODE")) return 0;
    if (nexterns == 40) fatal("there are too many EXTERNAL items", 0);
    k = newitem(); i = item(k);
    i->name = keep(s, strlen(s)); i->hash = hashof(s);
    relink(k);
    i->level = 77; i->type = F_COMP5; i->flags = SIGNED; i->size = 4; i->digits = 9;
    i->base = newlink();
    externs[nexterns].item = 0; externs[nexterns++].base = i->base;
    return k;
}

int isitem(void)
{
    char s[256];
    int k, h = hashof(tbuf);

    for (k = heads[h & 127]; k; k = item(k)->link) if (item(k)->hash == h) { fetch(item(k)->name, s); if (strcmp(s, tbuf) == 0) return k; }
    return returncode(tbuf);
}

int itemnamed(unsigned name)
{
    char s[256];
    int k;

    strcpy(s, tbuf);
    fetch(name, tbuf);
    k = isitem();
    if (!k) error("this name of SPECIAL-NAMES is not known", tbuf);
    strcpy(tbuf, s);
    return k;
}

/* the first item of the program that has item k */
static int firstof(int k)
{
    int d = deep;

    while (d && firsts[d] > k) d--;
    return firsts[d];
}

/* the item with the name first, which is in groups with the n names */
static int lookup(char *first, unsigned *names, int n)
{
    char s[256], t[256];
    int h = hashof(first), k, found = 0, up, j;

    for (k = heads[h & 127]; k; k = item(k)->link) {
        if (item(k)->hash != h) continue;
        fetch(item(k)->name, s);
        if (strcmp(s, first)) continue;
        for (up = item(k)->parent, j = 0; j < n && up; up = item(up)->parent) {
            if (!item(up)->name) continue;
            fetch(item(up)->name, s); fetch(names[j], t);
            if (strcmp(s, t) == 0) j++;
        }
        if (j == n - 1 && (up = filewith(k)) != 0) {    /* a file's name can be the last of them */
            fetch(files[up].name, s); fetch(names[j], t);
            if (strcmp(s, t) == 0) j++;
        }
        if (j < n) continue;
        if (found && k < firstof(found)) break;         /* it is that of a program around this one */
        if (found) error("there is more than one of this name; say in which group (OF)", first);
        found = k;
    }
    if (!found && !n) found = returncode(first);
    if (!found) error("this name is not known", first);
    return found;
}

/* the item of that name, which is in groups with the names that follow it */
int finditem(void)
{
    unsigned names[LEVELS];
    int n = 0;
    char first[62];

    strcpy(first, tbuf);
    next();
    while (tok == W_OF || tok == W_IN) {
        next();
        if (tok != T_NAME || n == LEVELS) error("the name of a group is missing", tbuf);
        names[n++] = keep(tbuf, tlen);
        next();
    }
    return lookup(first, names, n);
}

/* the same for a name that is needed before it is known: it is kept, with a blank between it and each group */
unsigned latername(void)
{
    char s[256];
    int n = 0;

    for (;;) {
        if (tok != T_NAME) error("a name is missing", tbuf);
        if (n + tlen > 250) error("this is too long", 0);
        memcpy(s + n, tbuf, tlen); n += tlen;
        next();
        if (tok != W_OF && tok != W_IN) return keep(s, n);
        next();
        s[n++] = ' ';
    }
}

int laterfind(unsigned name)
{
    char s[256], *p, *q;
    unsigned names[LEVELS];
    int n = 0;

    fetch(name, s);
    for (p = strchr(s, ' '); p && n < LEVELS; p = q) {
        *p++ = 0;
        q = strchr(p, ' ');
        names[n++] = keep(p, q ? (int)(q - p) : (int)strlen(p));
    }
    return lookup(s, names, n);
}

/* Sizes have 16 bits on the CoCo, and a program has less room than this anyway */
#define MOST 60000u
static unsigned sum(unsigned a, unsigned b) { if (a > MOST || b > MOST - a) fatal("there is no room for so much data", 0); return a + b; }

/* ---- PICTURE */
/* screen: AA99 is not only text then, but says what can be typed */
void picture(struct item *i, int screen)
{
    char *p, e[LONGEST + 2];
    unsigned n, size = 0;
    int c, len = 0, digits = 0, frac = 0, point = 0, x = 0, a = 0, nine = 0, edit = 0, insertion = 0, ps = 0, fl = 0, before = 0, k;
    char fixed[4];

    for (p = tbuf, k = 0; *p; p++) {            /* inside of the compiler the point is a point, and the sign is $ */
        if (*p == '(') k = 1; else if (*p == ')') k = 0;
        if (k) continue;
        if (pointis == ',') { if (*p == ',') *p = '.'; else if (*p == '.') *p = ','; }
        if (currency != '$') { if (*p == '$') goto bad; if (*p == currency) *p = '$'; }
    }
    fixed[0] = fixed[1] = fixed[2] = 0;                 /* how many + - $ */
    for (p = tbuf; (c = *p) != 0; ) {
        p++;
        n = 1;
        if ((c == 'C' && *p == 'R') || (c == 'D' && *p == 'B')) {
            if (len > LONGEST - 2) goto toolong;
            e[len++] = c; e[len++] = *p++;
            size += 2; edit = 1;
            continue;
        }
        if (*p == '(') {
            for (n = 0, p++; isdigit(*p & 255); p++) { if (n >= MOST / 10) goto toolong; n = n * 10 + (*p - '0'); }
            if (*p != ')' || !n) goto bad;
            if (n > LONGEST && c != 'X' && c != 'A') goto toolong;
            p++;
        }
        switch (c) {
        case 'S': if (p != tbuf + 1) goto bad; i->flags |= SIGNED; continue;
        case 'V': if (point) goto bad; point = 1; continue;
        case 'P':
            if (!digits && !point) point = 2;           /* PP99: they are behind the point */
            ps += n;
            if (point) frac += n; else before += n;
            continue;
        case '.': if (point) goto bad; point = 1; edit = 1; break;
        case '9': nine = 1; digits += n; if (point) frac += n; break;
        case 'X': x = 1; break;
        case 'A': a = 1; break;
        case 'Z': case '*': edit = 1; digits += n; if (point) frac += n; break;
        case '+': case '-': case '$':
            edit = 1;
            k = c == '+' ? 0 : c == '-' ? 1 : 2;
            if (fixed[k]) { digits += n; if (point) frac += n; fl = 1; }
            else { fixed[k] = 1; if (n > 1) { digits += n - 1; if (point) frac += n - 1; fl = 1; } }
            break;
        case 'B': case '0': case '/': case ',': insertion = 1; break;
        default: goto bad;
        }
        size = sum(size, n);
        if (c == 'X' || c == 'A' || c == '9') { if (n > (unsigned)(LONGEST - len)) { len = LONGEST + 1; continue; } }
        else if (n > (unsigned)(LONGEST - len)) goto toolong;
        if (len <= LONGEST) while (n--) e[len++] = c;
    }
    if (!size) goto bad;
    if (x || a) {
        if (edit || point || ps || i->flags & SIGNED) goto bad;
        i->type = insertion || (screen && x + a + nine > 1) ? F_ANED : x || nine ? F_ALNUM : F_ALPHA;
    } else if (edit || insertion) {
        if (i->flags & SIGNED) goto bad;
        i->type = F_NED;
        if (!digits) goto bad;
    } else i->type = F_DISP;
    if (!x && !a && digits + ps > 18) error("a number can have 18 digits", tbuf);
    if (i->type == F_NED || i->type == F_ANED) {
        if (len > LONGEST) goto toolong;
        i->pic = keep(e, len);
    }
    i->size = size;
    if (i->type >= F_NED) { i->digits = digits; i->scale = frac - before; }
    (void)fl;
    return;
bad:
    error("this is no picture", tbuf);
toolong:
    error("this picture is too long", tbuf);
}

/* ---- VALUE. A character, then: S text, N number, F the character of a figurative constant, A text again and again */
unsigned valueof(void)
{
    char s[LONGEST + 4];
    int neg = 0, k = 0;

    if (tok == W_ALL) next();
    else k = -1;
    if (tok == T_STR && k != -1) { if (tok != T_STR) error("a literal is missing", tbuf); *s = 'A'; memcpy(s + 1, tbuf, tlen); k = tlen; next(); return keep(s, k + 1); }
    if (tok == '+' || tok == '-') { neg = tok == '-'; next(); if (tok != T_NUM) error("a number is missing", tbuf); }
    if (tok == T_STR || tok == T_NUM) {
        s[0] = tok == T_STR ? 'S' : 'N';
        k = 1;
        if (neg) s[k++] = '-';
        if (k + tlen > 254) error("this literal is too long", 0);
        memcpy(s + k, tbuf, tlen); k += tlen;
        next();
        return keep(s, k);
    }
    s[0] = 'F';
    k = figure(tok);
    if (!k) error("a value is missing", tbuf);
    s[1] = k;
    next();
    return keep(s, 2);
}

/* those of level 88: pairs of numbers, the second 0 if there is no THRU; in one text of 4 bytes for each */
static void condition88(int k)
{
    uchar v[252];
    int n = 0;
    unsigned h;

    next();
    if (tok != W_VALUE && tok != W_VALUES) error("VALUE is missing", tbuf);
    next();
    have(W_IS); have(W_ARE);
    do {
        if (n > 244) error("there are too many values", 0);
        h = valueof(); v[n++] = h >> 8; v[n++] = h;
        h = 0;
        if (tok == W_THRU || tok == W_THROUGH) { next(); h = valueof(); }
        v[n++] = h >> 8; v[n++] = h;
    } while (tok != '.' && tok != T_END);
    item(k)->value = keep((char *)v, n);
}

/* ---- items */
static int open1[LEVELS], nopen = 0;    /* the groups that we are in */
static uchar signs[LEVELS];             /* the SIGN clause of each: 128 and the flags */
static uchar usages[LEVELS];            /* and the usage that each gives to what is in it */

static unsigned whole(struct item *i) { if (!i->occurs) return i->size; if (i->size > MOST / i->occurs) fatal("there is no room for so much data", 0); return i->size * i->occurs; }

/* the group (or item) on top has ended */
static void close1(void)
{
    int k = open1[--nopen];
    struct item *i = item(k), *g;
    unsigned end;

    if (i->type == F_GROUP && !i->size) error("this group has nothing in it, or a picture is missing", 0);
    end = sum(i->at, whole(i));
    if (nopen) {
        g = item(open1[nopen - 1]);
        if (end - g->at > g->size) g->size = end - g->at;
    } else if (!i->base && end > total) total = end;
}

static unsigned many(void) { if (tlen > 5 || atol(tbuf) > 32767L) error("this number is too large", tbuf); return atoi(tbuf); }

/* the usages that have a size of their own and no picture: 101 and up, 1 more for each size, 4 more without a sign. BINARY-SHORT is in the
 * standard of 2002, SIGNED-SHORT is GnuCOBOL's */
static int binaryword(void)
{
    static char *sizes[] = { "SHORT", "LONG", "DOUBLE", "INT" };
    int k, how = strncmp(tbuf, "BINARY-", 7) == 0 ? 0 : strncmp(tbuf, "SIGNED-", 7) == 0 ? 1 : strncmp(tbuf, "UNSIGNED-", 9) == 0 ? 2 : 3;
    char *s = tbuf + (how == 2 ? 9 : 7);

    if (tok != T_NAME || how == 3) return 0;
    for (k = 0; strcmp(sizes[k], s); k++) if (k == 3) return 0;
    if (how ? k == 2 : k == 3) return 0;
    k = k == 3 ? 102 : how && k ? 103 : 101 + k;      /* (GnuCOBOL's LONG has 8 bytes, that of the standard 4) */
    next();
    if (how == 2 || (!how && is("UNSIGNED"))) k += 4;
    if (!how && !maybe("UNSIGNED")) maybe("SIGNED");
    return k;
}

static int usageword(void)
{
    int t = tok;

    switch (t) {
    case W_DISPLAY: t = F_DISP; break;
    case W_COMP: case W_COMPUTATIONAL: case W_BINARY: case W_COMP_4: case W_COMPUTATIONAL_4: t = F_COMP; break;
    case W_COMP_5: case W_COMPUTATIONAL_5: t = F_COMP5; break;
    case W_COMP_3: case W_COMPUTATIONAL_3: case W_PACKED_DECIMAL: t = F_PACK; break;
    case W_INDEX: t = 100; break;
    default: return binaryword();
    }
    next();
    return t;
}

static void indexname(void)
{
    int k;
    struct item *i;

    if (tok != T_NAME) error("the name of an index is missing", tbuf);
    k = newitem();
    nameit(k);
    i = item(k);
    i->level = 77; i->type = F_COMP5; i->flags = SIGNED | INDEX;
    i->size = 2; i->digits = 5;
    next();
}

static void checkvalue(struct item *i, int haspic)
{
    char s[256];
    int n;

    if (!i->value) return;
    n = fetch(i->value, s) - 1;
    if (*s == 'S' && i->type == F_DISP && !(i->flags & BLANKZERO)) error("the VALUE of a number must be a number", 0);
    if (*s == 'N' && i->type != F_DISP) error("this VALUE must be a literal in quotes", 0);
    if (*s == 'S' && haspic && n > i->size) error("this VALUE is longer than its item", 0);
}

/* 66 name RENAMES a [THRU b] */
static void renames(void)
{
    int k, a, b, up;
    struct item *i;

    if (tok != T_NAME) error("a name is missing", tbuf);
    while (nopen > 1) close1();
    up = nopen ? *open1 : 0;
    k = newitem();
    nameit(k);
    i = item(k);
    i->level = 66; i->type = F_ALNUM; i->size = 1;
    i->flags = REDEF;
    next(); want(W_RENAMES, "RENAMES is missing");
    a = b = finditem();
    if (tok == W_THRU || tok == W_THROUGH) { next(); b = finditem(); }
    if (!up || item(a)->base != item(up)->base || item(a)->at < item(up)->at || item(b)->at + item(b)->size < item(a)->at) error("this cannot be renamed here", 0);
    *i = *item(k);
    if (a == b) { i->type = item(a)->type; i->flags = item(a)->flags | REDEF; i->digits = item(a)->digits; i->scale = item(a)->scale; i->pic = item(a)->pic; }
    else i->type = F_GROUP;
    i->parent = up; i->at = item(a)->at; i->size = item(b)->at + item(b)->size - i->at; i->base = item(a)->base;
}

/* a table with DEPENDING, if there is one in the 01 of item k: the last one */
static int odoin(int k)
{
    int j, t;

    while (item(k)->parent) k = item(k)->parent;
    for (j = nodos - 1; j >= 0; j--) { for (t = odos[j].table; item(t)->parent; t = item(t)->parent) continue; if (t == k) return j; }
    return -1;
}

unsigned shortest(int k)
{
    int j = nodos ? odoin(k) : -1;

    return j < 0 ? item(k)->size : item(k)->size - (item(odos[j].table)->occurs - odos[j].least) * item(odos[j].table)->size;
}

/* now all names are known: DEPENDING ON */
static void resolveodo(void)
{
    static int j;
    int k, up;

    if (setjmp(again)) j++; else j = 0;
    for (; j < nodos; j++) {
        errorline = odos[j].line;
        k = laterfind(odos[j].name);
        if (item(k)->type < F_DISP || item(k)->type > F_PACK || item(k)->scale > 0) error("DEPENDING needs a whole number", 0);
        for (up = k; up; up = item(up)->parent) if (item(up)->occurs) error("DEPENDING cannot have a subscript", 0);
        item(odos[j].table)->odo = k;
        for (up = item(odos[j].table)->parent; up; up = item(up)->parent) item(up)->odo = odos[j].table;
    }
    errorline = 0;
}

static void entry1(void)
{
    int level, k, up = 0, usage = 0, before = nopen, haspic = 0, index, deep;
    struct item *i;
    unsigned at, n;

    if (tok != T_NUM) error("the number of a level is missing", tbuf);
    level = atoi(tbuf);
    if (strchr(tbuf, '.') || !((level > 0 && level < 50) || level == 77 || level == 88 || level == 66)) error("this is no level", tbuf);
    k = nitems;
    next();
    if (level == 66) { renames(); return; }
    if (level == 88) {
        if (!k) error("level 88 needs an item", 0);
        while (k && (item(k)->type == F_COND || item(k)->flags & INDEX)) k--;
        up = k;
        k = newitem();
        if (tok != T_NAME) error("a name is missing", tbuf);
        nameit(k);
        i = item(k);
        i->level = 88; i->type = F_COND; i->parent = up;
        condition88(k);
        return;
    }
    while (nopen && (level == 77 || item(open1[nopen - 1])->level >= level)) close1();
    if (level != 1 && level != 77 && !nopen) error("this item is in no group", 0);
    (void)before;
    if (nopen) {
        up = open1[nopen - 1];
        if (item(up)->type == F_COMP5 && usages[nopen - 1] >= 100) {      /* a group of them */
            item(up)->type = F_GROUP; item(up)->flags &= ~SIGNED; item(up)->size = 0;
            at = item(up)->at;
        }
        if (item(up)->type != F_GROUP) error("an item with a picture cannot have others in it", 0);
        usage = usages[nopen - 1];
        at = item(up)->at + item(up)->size;
        if (nodos && (index = odoin(up)) >= 0) {
            int t = odos[index].table;

            for (n = 0; n < nopen && open1[n] != t; n++) ;
            if (n == nopen) error("nothing can be behind a table with DEPENDING", 0);
        }
    } else at = infile ? files[infile].at : inlinkage ? 0 : total;
    k = newitem(); firstone = 1;
    i = item(k);
    i->level = level; i->parent = up; i->at = at;
    if (up) { i->flags = item(up)->flags & REDEF; i->base = item(up)->base; }
    else if (inlinkage) { i->base = newlink(); }
    else if (infile) {
        if (level != 1) error("a file has records of level 01", 0);
        if (files[infile].first || sharing(infile)) i->flags = REDEF;
        if (!files[infile].first) files[infile].first = k;        /* all of them are in the same place */
        files[infile].last = k;
    }
    if (tok == T_NAME) { nameit(k); next(); } else have(W_FILLER);
    if (nopen == LEVELS) error("too many groups in groups", 0);
    signs[nopen] = up ? signs[nopen - 1] : 0;
    open1[nopen] = k; usages[nopen++] = usage;
    while (tok != '.') {
        switch (tok) {
        case W_REDEFINES: {
            int j;
            char s[256];

            next();
            if (tok != T_NAME) error("a name is missing", tbuf);
            for (j = k - 1; j; j--) {           /* the last one of that name with this level in this group */
                if (item(j)->level != level || item(j)->parent != up || !item(j)->name) continue;
                fetch(item(j)->name, s);
                if (strcmp(s, tbuf) == 0) break;
            }
            if (!j) error("this cannot be redefined from here", tbuf);
            i->at = item(j)->at;
            i->flags |= REDEF;
            if (item(j)->base && !up) { nlinks--; i->base = item(j)->base; }
            next();
            continue;
        }
        case W_PIC: case W_PICTURE:
            picword();
            if (tok != T_STR || !tlen) error("a picture is missing", 0);
            picture(i, 0);
            haspic = 1;
            next();
            continue;
        case W_IS:
            next();
            if (tok != W_GLOBAL && tok != W_EXTERNAL) error("this clause is not known", tbuf);
            continue;
        case W_GLOBAL:
            next();
            if (up || !i->name) error("only an item of level 01 with a name can be GLOBAL", 0);
            isglobal(k);
            continue;
        case W_EXTERNAL:
            next();
            if (up || infile || inlinkage || !i->name || level != 1 || i->flags & REDEF) error("only an item of level 01 in WORKING-STORAGE can be EXTERNAL", 0);
            if (nexterns == 40) error("there are too many EXTERNAL items", 0);
            if (!i->base) { i->base = newlink(); i->at = 0; externs[nexterns].item = k; externs[nexterns++].base = i->base; }
            continue;
        case W_USAGE:
            next(); have(W_IS);
            if (!(usage = usageword())) error("this usage is not known", tbuf);
            continue;
        case W_VALUE: case W_VALUES:
            next(); have(W_IS); have(W_ARE);
            i->value = valueof();
            if (item(k)->base && !inlinkage) error("what is EXTERNAL can have no VALUE", 0);
            if (infile || inlinkage) error("what is in a file or comes from the caller can have no VALUE", 0);
            if (i->flags & REDEF) error("what redefines something can have no VALUE", 0);
            continue;
        case W_OCCURS:
            next();
            if (tok != T_NUM || strchr(tbuf, '.')) error("a number is missing", tbuf);
            n = many();
            if (level == 1 || level == 77) error("OCCURS cannot be here", 0);
            for (index = up, deep = 1; index; index = item(index)->parent) if (item(index)->occurs && ++deep > DIMS) error("a table can have seven dimensions", 0);
            next();
            {
                unsigned least = n;

                if (have(W_TO)) { if (tok != T_NUM || strchr(tbuf, '.')) error("a number is missing", tbuf); n = many(); if (n < least) error("this must be more than the number before it", tbuf); next(); }
                if (!n) error("OCCURS needs a number above 0", 0);
                i->occurs = n;
                have(W_TIMES);
                if (tok == W_DEPENDING) {
                    next(); have(W_ON);
                    if (nodos == ODOS) error("there are too many tables with DEPENDING", 0);
                    for (index = up; index; index = item(index)->parent) if (item(index)->occurs) error("a table with DEPENDING cannot be in another table", 0);
                    odos[nodos].table = k; odos[nodos].least = least; odos[nodos].line = line;
                    odos[nodos].name = latername(); nodos++;
                } else if (n != least) error("DEPENDING is missing", tbuf);
            }
            continue;
        case W_ASCENDING: case W_DESCENDING:
            index = tok == W_DESCENDING;
            next(); have(W_KEY); have(W_IS);
            while (tok == T_NAME) {
                if (ntkeys == TKEYS) error("there are too many keys", 0);
                tkeys[ntkeys].table = k; tkeys[ntkeys].down = index; tkeys[ntkeys].name = latername(); ntkeys++;
            }
            continue;
        case W_INDEXED:
            next(); have(W_BY);
            do { indexname(); i = item(k); } while (tok == T_NAME);
            continue;
        case W_SIGN: case W_LEADING: case W_TRAILING:
            if (have(W_SIGN)) have(W_IS);
            index = 128;
            if (have(W_LEADING)) index |= LEADING; else want(W_TRAILING, "LEADING or TRAILING is missing");
            if (have(W_SEPARATE)) { have(W_CHARACTERS); if (tok == T_NAME && strcmp(tbuf, "CHARACTER") == 0) next(); index |= SEPARATE; }
            signs[nopen - 1] = index;
            continue;
        case W_JUST: case W_JUSTIFIED: next(); have(W_RIGHT); i->flags |= JUST; continue;
        case W_BLANK: next(); have(W_WHEN); if (!have(W_ZERO) && !have(W_ZEROS)) want(W_ZEROES, "ZERO is missing"); i->flags |= BLANKZERO; continue;
        case W_SYNC: case W_SYNCHRONIZED: next(); if (!have(W_LEFT)) have(W_RIGHT); continue;
        default:
            index = usageword();
            if (!index) error("a period is missing, or this clause is not known", tbuf);
            usage = index;
        }
    }
    i = item(k);
    if (usage == 100) {
        if (haspic) error("an index has no picture", 0);
        i->type = F_COMP5; i->flags |= SIGNED; i->size = 2; i->digits = 5;
        usages[nopen - 1] = usage;
        return;
    }
    usages[nopen - 1] = usage;
    if (usage > 100) {
        if (haspic) error("this usage has no picture", 0);
        usage -= 101; i->type = F_COMP5; if (!(usage & 4)) i->flags |= SIGNED;
        i->size = 2 << (usage & 3); i->digits = (usage & 3) == 0 ? 5 : (usage & 3) == 1 ? 10 : 19;
        if (i->value) { char s[256]; fetch(i->value, s); if (*s == 'S' || *s == 'A') error("the VALUE of a number must be a number", 0); }
        return;
    }
    checkvalue(i, haspic);
    if (!haspic) return;
    i->flags |= signs[nopen - 1] & (SEPARATE | LEADING);
    if (usage && usage != F_DISP) i->type = i->type == F_DISP ? usage : 100;
    aspicture(i);
}

void aspicture(struct item *i)
{
    unsigned n;

    if (i->flags & JUST && i->type != F_ALPHA && i->type != F_ALNUM) error("JUSTIFIED is only for texts", 0);
    if (i->flags & BLANKZERO && i->type == F_DISP) {    /* then it is an edited one */
        char s[20];

        if (i->flags & SIGNED || i->scale) error("BLANK WHEN ZERO cannot be here", 0);
        memset(s, '9', i->digits);
        i->pic = keep(s, i->digits);
        i->type = F_NED;
    }
    if (i->type == 100) error("this usage is only for numbers", 0);
    if (i->type > F_DISP) {
        n = i->digits;
        if (i->type == F_PACK) i->size = n / 2 + 1;
        else i->size = n <= 4 ? 2 : n <= 9 ? 4 : 8;
        if (i->type == F_COMP5) i->digits = n <= 4 ? 5 : n <= 9 ? 10 : 19;
        i->flags &= ~(SEPARATE | LEADING);
    } else if (i->type == F_DISP) {
        if (!(i->flags & SIGNED)) i->flags &= ~(SEPARATE | LEADING);
        if (i->flags & SEPARATE) i->size++;
    }
}

static void entry(void)
{
    entry1();
    want('.', "a period is missing");
}

/* the indexes are not between the items of a group: they get their places at the end */
static int ended = 0;
void endofitems(void)
{
    int k;

    if (ended) return;
    ended = 1;
    while (nopen) close1();
    for (k = firstitem; k <= nitems; k++) if (item(k)->flags & INDEX) { item(k)->at = newplace(2); }
    resolveodo();
}

unsigned newplace(unsigned n)
{
    unsigned at = total;

    total = sum(at, n);
    return at;
}

int additem(unsigned name, int parent)
{
    char s[256];
    int k = newitem();
    struct item *i = item(k);

    i->parent = parent; i->at = total;
    if (name) { i->name = name; fetch(name, s); i->hash = hashof(s); relink(k); }
    return k;
}

/* an item that is in no group and that the program does not declare */
int plain(char *name, int type, int size, int digits)
{
    char s[62];
    int k = newitem();
    struct item *i = item(k);

    strcpy(s, tbuf);
    if (name != tbuf) strcpy(tbuf, name);
    tlen = strlen(name);
    nameit(k);
    strcpy(tbuf, s); tlen = strlen(s);
    i->level = 77; i->type = type; i->size = size; i->digits = digits; i->at = newplace(size);
    return k;
}

/* FD: what comes now are its records. 0: the last one's are there */
static void filerecords(int k)
{
    while (nopen) close1();
    if (infile) {
        endfile(infile);
        { unsigned end = sum(files[infile].at, files[infile].size); if (end > total) total = end; }
        if (files[infile].linage) files[infile].counter = plain("LINAGE-COUNTER", F_COMP, 2, 4);
    }
    infile = k;
    if (k) files[k].at = sharing(k) ? files[sharing(k)].at : total;
}

static int inreports = 0;

void datadivision(void)
{
    if (setjmp(again)) {
        if (!inreports) used = 0;               /* (what is known of them is in temp's memory) */
        if (nopen && item(nitems)->type == F_GROUP && !item(nitems)->size) {     /* so that there is no other error for it */
            item(nitems)->type = F_ALNUM; item(nitems)->size = 1; item(nitems)->flags |= WRONG;
        }
        while (tok != '.' && tok != T_END) next();
        next();
    }
    for (;;) {
        switch (tok) {
        case W_FILE:
            if (ended || firstone) fatal("FILE SECTION must be the first one", 0);
            next(); want(W_SECTION, "SECTION is missing"); want('.', "a period is missing");
            continue;
        case W_FD: filerecords(0); filerecords(filedescription(0)); want('.', "a period is missing"); continue;
        case W_WORKING_STORAGE:
            if (ended) fatal("SCREEN SECTION and REPORT SECTION must be the last ones", 0);
            filerecords(0);
            next(); want(W_SECTION, "SECTION is missing"); want('.', "a period is missing");
            while (nopen) close1();
            inlinkage = 0;
            continue;
        case T_NUM: if (inreports) reportentry(); else if (ended) screens(); else entry(); continue;
        case T_NAME:
            if (!ended && !inreports && is("SD")) { filerecords(0); filerecords(filedescription(1)); want('.', "a period is missing"); continue; }
            if (!inreports || !is("RD")) break; rd(); continue;
        case W_SCREEN:
            next(); want(W_SECTION, "SECTION is missing"); want('.', "a period is missing");
            filerecords(0); endofitems();
            if (inreports) { endreports(); inreports = 0; }
            datadivision();                     /* (as endofitems used the way back from errors) */
            return;
        case W_REPORT:
            next(); want(W_SECTION, "SECTION is missing"); want('.', "a period is missing");
            filerecords(0); endofitems();
            inreports = 1; used = 0;
            datadivision();
            return;
        case W_PROCEDURE: case T_END: filerecords(0); endofitems(); endreports(); inreports = 0; filesknown(); return;
        case W_LINKAGE:
            if (ended) fatal("SCREEN SECTION and REPORT SECTION must be the last ones", 0);
            filerecords(0);
            next(); want(W_SECTION, "SECTION is missing"); want('.', "a period is missing");
            while (nopen) close1();
            inlinkage = 1;
            continue;
        case W_LOCAL_STORAGE:
            fatal("this section is not known yet", tbuf);
        }
        error("this cannot be here", tbuf);
    }
}

/* ---- the beginning: a list for cb_init in ../lib/run.c */
static unsigned place, nfill;           /* what is written so far, with nfill times fillchar */
static int fillchar;

static void fills(void)
{
    if (nfill) { databyte(0); databyte(fillchar); dataword(nfill); }
    nfill = 0;
}

static void some(int c, unsigned n)
{
    if (!n) return;
    if (nfill && fillchar != c) fills();
    fillchar = c;
    nfill += n;
    place += n;
}

static void bytes(char *s, unsigned n)
{
    unsigned k;

    fills();
    place += n;
    while (n) {
        k = n > 120 ? 120 : n;
        databyte(k);
        for (n -= k; k; k--) databyte(*s++);
    }
}

static void one(int k)
{
    struct item *i = item(k);
    char s[256], d[20], b[20];
    int n = 0, neg = 0, j, m, f;
    unsigned size;
    char *p;

    size = i->size;
    if (i->value) {
        n = fetch(i->value, s);
        if (*s == 'F' && !(s[1] == '0' && i->type >= F_DISP)) { some(s[1] & 255, size); return; }
        if (*s == 'A') { for (m = 0; size; size--) { some(s[1 + m] & 255, 1); if (++m == n - 1) m = 0; } return; }
        if (*s == 'S') {
            n--;
            bytes(s + 1, n); some(' ', size - n);       /* (JUSTIFIED is for MOVE) */
            return;
        }
        if (*s == 'F') n = 0;                           /* ZERO */
    } else if (i->type == F_GROUP) {
        unsigned from;

        for (j = k + 1; j <= nitems; j++) {
            if (item(j)->parent != k || item(j)->type == F_COND || item(j)->flags & (REDEF | INDEX)) continue;
            some(' ', item(j)->at - place);             /* where something larger redefines */
            from = place;
            one(j);
            m = item(j)->occurs;
            if (m > 1) {
                from = place - from;
                if (nfill >= from) some(fillchar, from * (m - 1));      /* all of it the same character */
                else { fills(); databyte(-1); dataword(from * (m - 1)); dataword(from); place += from * (m - 1); }
            }
        }
        some(' ', i->at + size - place);
        return;
    }
    if (i->type < F_DISP) { some(' ', size); return; }
    /* a number: its digits, then as the field has them */
    memset(d, '0', 20);
    m = i->digits;
    if (n) {
        p = s + 1; s[n] = 0;
        if (*p == '-') { neg = 1; p++; }
        for (f = 0; p[f] && p[f] != '.'; f++) ;
        for (j = m - i->scale - f; *p; p++) if (*p != '.') {
            if (j >= 0 && j < m) d[j] = *p; else if (*p != '0') warn("this VALUE does not fit into its item", 0);
            j++;
        }
        if (neg && !(i->flags & SIGNED)) { warn("this VALUE needs an item with S", 0); neg = 0; }
    }
    switch (i->type) {
    case F_DISP:
        if (i->flags & SEPARATE) { if (i->flags & LEADING) { memmove(d + 1, d, m); d[0] = neg ? '-' : '+'; } else d[m] = neg ? '-' : '+'; }
        else if (neg) d[i->flags & LEADING ? 0 : m - 1] |= 0x40;
        break;
    case F_PACK:
        memcpy(b, d, 20); memset(d, 0, 20);
        for (f = !(m & 1), j = 0; j < m; j++, f++) d[f >> 1] |= f & 1 ? b[j] & 15 : (b[j] & 15) << 4;
        d[f >> 1] |= neg ? 13 : i->flags & SIGNED ? 12 : 15;
        break;
    default:
        memset(b, 0, 20);
        for (j = 0; j < m; j++) for (n = d[j] - '0', f = size - 1; f >= 0; f--) { n += (b[f] & 255) * 10; b[f] = n; n >>= 8; }
        if (neg) for (n = 1, f = size - 1; f >= 0; f--) { n += ~b[f] & 255; b[f] = n; n >>= 8; }
        memcpy(d, b, 20);
    }
    for (j = 1; j < size && d[j] == d[0]; j++) ;
    if (j == size) some(d[0] & 255, size); else bytes(d, size);
}

/* writes the list, and says how large the storage is */
void initial(void)
{
    int k;

    begindata(beginning = ++things);
    place = nfill = 0;
    for (k = firstitem; k <= nitems; k++) {
        if (item(k)->parent || item(k)->flags & (REDEF | INDEX) || item(k)->type >= F_COND || item(k)->base) continue;
        some(' ', item(k)->at - place);
        one(k);
    }
    some(0, total - place);
    fills();
    databyte(-2);
    enddata();
    putc(O_bss, out); putc(storage >> 8, out); putc(storage, out); putc(total >> 8, out); putc(total, out);
}

/* ---- programs in programs */
static int begins(int k) { return item(k)->level == 1 || (item(k)->level == 77 && !(item(k)->flags & INDEX)); }

/* what follows item k in the 01 with the number first (or index: nothing); 0: that was the last one */
static int nextof(int k, int first, int end)
{
    if (item(first)->flags & INDEX) return 0;
    for (k++; k < end && !begins(k); k++) if (!(item(k)->flags & INDEX)) return k;
    return 0;
}

void newdata(int level)
{
    int k, j;

    memset((char *)heads, 0, sizeof heads);
    if (level >= DEEP) fatal("too many programs in programs", 0);
    if (level > deep) { firsts[level] = nitems + 1; }           /* (each is left after its last item) */
    else nitems = firsts[level] - 1;
    if (!level) { firsts[0] = 1; nitems = 0; }
    deep = level; firstitem = firsts[level];
    newreports(); inreports = 0;
    total = 0; infile = inlinkage = firstone = nlinks = ntkeys = nodos = nopen = ended = 0; nexterns = 0;
    while (nglobals && globals[nglobals - 1].deep >= level) nglobals--;
    for (j = 0; j < nglobals; j++) {
        uchar base = newlink();

        for (k = globals[j].item; k; k = nextof(k, globals[j].item, firstitem)) { item(k)->base = base; relink(k); }
    }
}

/* the function that is called each time that the program begins. The items of this one that are GLOBAL are now as those in it want them */
void setlinks(void)
{
    int j, k, end = nitems + 1;
    unsigned at;
    char s[256];

    for (j = 0; j < nexterns; j++) {
        k = externs[j].item;
        if (!k) opg(O_lag, extvar("cb_rc"), 0);
        else if (k < 0) opg(O_lag, extvar("cb_switch"), -k - 1);
        else {
            fetch(item(k)->name, s);
            op1(O_con, whole(item(k))); opb(O_lag, textdata(s, strlen(s) + 1));
            call("cb_external", 2, 1);
        }
        opg(O_stg, linkage, (externs[j].base - 1) * 2);
    }
    for (j = 0; j < nglobals; j++) if (globals[j].deep == deep && !(item(globals[j].item)->flags & INDEX)) {    /* and the indexes of its tables */
        for (k = globals[j].item + 1; k < end && !begins(k); k++) {
            if (item(k)->flags & INDEX) isglobal(k);
            if (item(k)->odo) error("a table with DEPENDING cannot be GLOBAL", 0);
        }
    }
    for (j = 0; j < nglobals; j++) {
        if (globals[j].deep == deep) {
            k = globals[j].item;
            globals[j].base = item(k)->base; globals[j].at = at = item(k)->at;
            globals[j].thing = item(k)->base ? linkage : storage;
            for (; k; k = nextof(k, globals[j].item, end)) item(k)->at -= at;
            continue;
        }
        if (globals[j].base) { opg(O_ldg, globals[j].thing, (globals[j].base - 1) * 2); if (globals[j].at) op1(O_adi, globals[j].at); }
        else opg(O_lag, globals[j].thing, globals[j].at);
        opg(O_stg, linkage, (item(globals[j].item)->base - 1) * 2);
    }
}

int usesrc(void) { int j; for (j = 0; j < nexterns; j++) if (!externs[j].item) return 1; return 0; }
int needslinks(void) { return nexterns || nglobals; }

int external1(int n)
{
    int k = newitem();
    struct item *i = item(k);

    if (nexterns == 40) fatal("there are too many EXTERNAL items", 0);
    i->level = SWITCH; i->type = F_ALNUM; i->size = 1; i->base = newlink();
    externs[nexterns].item = -1 - n; externs[nexterns++].base = i->base;
    return k;
}
