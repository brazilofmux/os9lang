/* DATA DIVISION: items, pictures, where each is, and what is in them at the beginning */
#include "cob.h"

#define CHUNK 32
#define CHUNKS 64
static struct item *chunks[CHUNKS];
int nitems = 0;                         /* the last one's number: they begin with 1 */
static int heads[128];
static unsigned total = 0;              /* bytes in the storage */
static int infile = 0;                  /* the file whose records these are */

struct item *item(int k) { return chunks[(unsigned)k / CHUNK] + (unsigned)k % CHUNK; }

int newitem(void)
{
    int k = ++nitems;

    if (k / CHUNK == CHUNKS) fatal("there are too many items", 0);
    if (!chunks[k / CHUNK]) chunks[k / CHUNK] = (struct item *)room(CHUNK * sizeof(struct item));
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

int isitem(void)
{
    char s[256];
    int k, h = hashof(tbuf);

    for (k = heads[h & 127]; k; k = item(k)->link) if (item(k)->hash == h) { fetch(item(k)->name, s); if (strcmp(s, tbuf) == 0) return k; }
    return 0;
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
        if (found) error("there is more than one of this name; say in which group (OF)", first);
        found = k;
    }
    if (!found) error("this name is not known", first);
    return found;
}

/* the item of that name, which is in groups with the names that follow it */
int finditem(void)
{
    unsigned names[12];
    int n = 0;
    char first[62];

    strcpy(first, tbuf);
    next();
    while (tok == W_OF || tok == W_IN) {
        next();
        if (tok != T_NAME || n == 12) error("the name of a group is missing", tbuf);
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
    unsigned names[12];
    int n = 0;

    fetch(name, s);
    for (p = strchr(s, ' '); p && n < 12; p = q) {
        *p++ = 0;
        q = strchr(p, ' ');
        names[n++] = keep(p, q ? (int)(q - p) : (int)strlen(p));
    }
    return lookup(s, names, n);
}

/* ---- PICTURE */
/* screen: AA99 is not only text then, but says what can be typed */
void picture(struct item *i, int screen)
{
    char *p, e[LONGEST + 2];
    unsigned n, size = 0;
    int c, len = 0, digits = 0, frac = 0, point = 0, x = 0, a = 0, nine = 0, edit = 0, insertion = 0, ps = 0, fl = 0, before = 0, k;
    char fixed[4];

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
            for (n = 0, p++; isdigit(*p & 255); p++) n = n * 10 + (*p - '0');
            if (*p != ')' || !n) goto bad;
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
        size += n;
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
    if (!x && !a && digits > 18) error("a number can have 18 digits", tbuf);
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
static unsigned valueof(void)
{
    char s[LONGEST + 4];
    int neg = 0, k;

    if (tok == W_ALL) { next(); if (tok != T_STR) error("a literal is missing", tbuf); *s = 'A'; memcpy(s + 1, tbuf, tlen); k = tlen; next(); return keep(s, k + 1); }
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
    switch (tok) {
    case W_ZERO: case W_ZEROS: case W_ZEROES: s[1] = '0'; break;
    case W_SPACE: case W_SPACES: s[1] = ' '; break;
    case W_QUOTE: case W_QUOTES: s[1] = '"'; break;
    case W_HIGH_VALUE: case W_HIGH_VALUES: s[1] = '\377'; break;
    case W_LOW_VALUE: case W_LOW_VALUES: s[1] = 0; break;
    default: error("a value is missing", tbuf);
    }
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
#define LEVELS 20
static int open1[LEVELS], nopen = 0;    /* the groups that we are in */
static uchar usages[LEVELS];            /* and the usage that each gives to what is in it */

static unsigned whole(struct item *i) { return i->occurs ? i->size * i->occurs : i->size; }

/* the group (or item) on top has ended */
static void close1(void)
{
    int k = open1[--nopen];
    struct item *i = item(k), *g;
    unsigned end;

    if (i->type == F_GROUP && !i->size) error("this group has nothing in it, or a picture is missing", 0);
    end = i->at + whole(i);
    if (end < i->at) error("there is no room for so much data", 0);
    if (nopen) {
        g = item(open1[nopen - 1]);
        if (end - g->at > g->size) g->size = end - g->at;
    } else if (end > total) total = end;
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
    default: return 0;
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
    if (*s == 'S' && i->type == F_DISP) error("the VALUE of a number must be a number", 0);
    if (*s == 'N' && i->type != F_DISP) error("this VALUE must be a literal in quotes", 0);
    if (*s == 'S' && haspic && n > i->size) error("this VALUE is longer than its item", 0);
}

static void entry1(void)
{
    int level, k, up = 0, usage = 0, before = nopen, haspic = 0, index;
    struct item *i;
    unsigned at, n;

    if (tok != T_NUM) error("the number of a level is missing", tbuf);
    level = atoi(tbuf);
    if (strchr(tbuf, '.') || !((level > 0 && level < 50) || level == 77 || level == 88 || level == 66)) error("this is no level", tbuf);
    if (level == 66) error("RENAMES is not known here", 0);
    k = nitems;
    next();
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
        if (item(up)->flags & INDEX && usages[nopen - 1] == 100) {      /* a group of them */
            item(up)->type = F_GROUP; item(up)->flags &= ~(SIGNED | INDEX); item(up)->size = 0;
        }
        if (item(up)->type != F_GROUP) error("an item with a picture cannot have others in it", 0);
        usage = usages[nopen - 1];
        at = item(up)->at + item(up)->size;
    } else at = infile ? files[infile].at : total;
    k = newitem();
    i = item(k);
    i->level = level; i->parent = up; i->at = at;
    if (up) i->flags = item(up)->flags & REDEF;
    else if (infile) {
        if (level != 1) error("a file has records of level 01", 0);
        if (files[infile].first || sharing(infile)) i->flags = REDEF;
        if (!files[infile].first) files[infile].first = k;        /* all of them are in the same place */
        files[infile].last = k;
    }
    if (tok == T_NAME) { nameit(k); next(); } else have(W_FILLER);
    if (nopen == LEVELS) error("too many groups in groups", 0);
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
        case W_USAGE:
            next(); have(W_IS);
            if (!(usage = usageword())) error("this usage is not known", tbuf);
            continue;
        case W_VALUE: case W_VALUES:
            next(); have(W_IS); have(W_ARE);
            i->value = valueof();
            if (infile) error("a record of a file can have no VALUE", 0);
            if (i->flags & REDEF) error("what redefines something can have no VALUE", 0);
            continue;
        case W_OCCURS:
            next();
            if (tok != T_NUM || strchr(tbuf, '.')) error("a number is missing", tbuf);
            n = atoi(tbuf);
            if (!n || level == 1 || level == 77) error("OCCURS cannot be here", 0);
            i->occurs = n;
            next();
            if (tok == W_TO || tok == W_DEPENDING) error("OCCURS ... DEPENDING is not known yet", 0);
            have(W_TIMES);
            continue;
        case W_ASCENDING: case W_DESCENDING:
            next(); have(W_KEY); have(W_IS);
            while (tok == T_NAME) next();
            continue;
        case W_INDEXED:
            next(); have(W_BY);
            do { indexname(); i = item(k); } while (tok == T_NAME);
            continue;
        case W_SIGN: case W_LEADING: case W_TRAILING:
            if (have(W_SIGN)) have(W_IS);
            if (have(W_LEADING)) i->flags |= LEADING; else want(W_TRAILING, "LEADING or TRAILING is missing");
            if (have(W_SEPARATE)) { have(W_CHARACTERS); if (tok == T_NAME && strcmp(tbuf, "CHARACTER") == 0) next(); i->flags |= SEPARATE; }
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
        return;
    }
    usages[nopen - 1] = usage;
    checkvalue(i, haspic);
    if (!haspic) return;
    if (usage && usage != F_DISP) i->type = i->type == F_DISP ? usage : 100;
    aspicture(i);
}

void aspicture(struct item *i)
{
    unsigned n;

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
    for (k = 1; k <= nitems; k++) if (item(k)->flags & INDEX) { item(k)->at = total; total += 2; }
}

/* an item that is in no group and that the program does not declare */
int plain(char *name, int type, int size, int digits)
{
    char s[62];
    int k = newitem();
    struct item *i = item(k);

    strcpy(s, tbuf);
    strcpy(tbuf, name); tlen = strlen(name);
    nameit(k);
    strcpy(tbuf, s); tlen = strlen(s);
    i->level = 77; i->type = type; i->size = size; i->digits = digits; i->at = total;
    total += size;
    return k;
}

/* FD: what comes now are its records. 0: the last one's are there */
static void filerecords(int k)
{
    while (nopen) close1();
    if (infile) {
        endfile(infile);
        if (files[infile].at + files[infile].size > total) total = files[infile].at + files[infile].size;
        if (files[infile].linage) files[infile].counter = plain("LINAGE-COUNTER", F_COMP, 2, 4);
    }
    infile = k;
    if (k) files[k].at = sharing(k) ? files[sharing(k)].at : total;
}

void datadivision(void)
{
    if (setjmp(again)) {
        used = 0;
        if (nopen && item(nitems)->type == F_GROUP && !item(nitems)->size) {     /* so that there is no other error for it */
            item(nitems)->type = F_ALNUM; item(nitems)->size = 1; item(nitems)->flags |= WRONG;
        }
        while (tok != '.' && tok != T_END) next();
        next();
    }
    for (;;) {
        switch (tok) {
        case W_FILE:
            if (ended || nitems) fatal("FILE SECTION must be the first one", 0);
            next(); want(W_SECTION, "SECTION is missing"); want('.', "a period is missing");
            continue;
        case W_FD: filerecords(0); filerecords(filedescription()); want('.', "a period is missing"); continue;
        case W_WORKING_STORAGE:
            if (ended) fatal("SCREEN SECTION must be the last one", 0);
            filerecords(0);
            next(); want(W_SECTION, "SECTION is missing"); want('.', "a period is missing");
            continue;
        case T_NUM: if (ended) screens(); else entry(); continue;
        case W_SCREEN:
            next(); want(W_SECTION, "SECTION is missing"); want('.', "a period is missing");
            filerecords(0); endofitems();
            continue;
        case W_PROCEDURE: case T_END: filerecords(0); endofitems(); filesknown(); return;
        case W_LINKAGE: case W_REPORT: case W_LOCAL_STORAGE:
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
            if (i->flags & JUST) { some(' ', size - n); bytes(s + 1, n); }
            else { bytes(s + 1, n); some(' ', size - n); }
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
    for (k = 1; k <= nitems; k++) {
        if (item(k)->parent || item(k)->flags & (REDEF | INDEX) || item(k)->type >= F_COND) continue;
        some(' ', item(k)->at - place);
        one(k);
    }
    some(0, total - place);
    fills();
    databyte(-2);
    enddata();
    putc(O_bss, out); putc(storage >> 8, out); putc(storage, out); putc(total >> 8, out); putc(total, out);
}
