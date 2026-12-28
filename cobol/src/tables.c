/* Indexed and relative files are tables of xBase: which fields a record gets, and what the runtime must know: struct table of ../lib/table.h */
#include "cob.h"

#define FIELDS 128                      /* what dBASE III has */
#define RECORD 4000
#define KEYLEN 100

struct col { char name[11]; uchar type, len, dec; unsigned at, bytes; unsigned desc; int item; };  /* desc, item: 0: characters as they are */
static struct col *cols;
static int ncols, room1;                /* room1: 0: they are only counted */
static uchar *plainly;                  /* a bit for each item that is a field, or a group of them */
static int first, last;                 /* the file's items */
static int over;                        /* some of the places have another description, too */

struct akey akeys[KEYS + 1];
int nakeys = 0;
static struct { uchar file; int line; unsigned end; } cuts[40];  /* START compares up to there */
static int ncuts = 0;

void newtables(void) { nakeys = ncuts = 0; }

static int elementary(struct item *i) { return i->type != F_GROUP && i->type < F_COND && !(i->flags & INDEX); }

/* a name for a field, as xBase has them. no: numbers behind it, or "" */
static void named1(char *to, unsigned name, char *no)
{
    char s[256];
    int k, j, n;

    if (name) fetch(name, s); else strcpy(s, "FILLER");
    for (k = 0; s[k]; k++) if (s[k] == '-') s[k] = '_';
    if (!isalpha(s[0] & 255)) { memmove(s + 1, s, strlen(s) + 1); *s = 'F'; }
    for (n = 1; ; n++) {
        char e[12];

        strcpy(e, no);
        if (n > 1) sprintf(e + strlen(e), *no ? "_%d" : "%d", n);       /* there is one already */
        if (strlen(e) > 8) error("this name is too long for a field, with its numbers", s);
        k = 10 - strlen(e); if (k > (int)strlen(s)) k = strlen(s);
        while (k > 1 && s[k - 1] == '_') k--;
        memcpy(to, s, k); strcpy(to + k, e);
        for (j = 0; j < ncols && strcmp(cols[j].name, to) != 0; j++) ;
        if (j == ncols) return;
    }
}

/* the bytes from the beginning of item k to the end of its last one, if there are more */
static unsigned span(int k)
{
    unsigned n = item(k)->size;

    for (; k; k = item(k)->parent) if (item(k)->occurs) n += (item(k)->occurs - 1) * item(k)->size;
    return n;
}

/* is there something else in the place of item k that is not the same kind of number? */
static int shared(int k)
{
    struct item *i = item(k), *j;
    int m;
    unsigned end = i->at + span(k);

    if (over) for (m = first; m <= last; m++) {
        if (plainly[(m - first) >> 3] & 1 << (m - first & 7)) continue;
        j = item(m);
        if (!elementary(j) || j->at >= end || j->at + span(m) <= i->at) continue;
        if (j->type == F_DISP && i->type == F_DISP && !((j->flags | i->flags) & SIGNED) && !j->scale && !i->scale) continue;
        if (j->at == i->at && j->type == i->type && j->size == i->size && !((j->flags ^ i->flags) & (SIGNED | SEPARATE | LEADING)) && j->digits == i->digits && j->scale == i->scale) continue;
        return 1;
    }
    return 0;
}

static struct col *another(void)
{
    if (++ncols > FIELDS) error("this record has more than 128 fields", 0);
    return room1 ? cols + ncols - 1 : 0;
}

/* so many characters: a field has 254 at most */
static void characters(unsigned at, unsigned n, unsigned name, char *no)
{
    unsigned m;
    struct col *c;

    for (; n; n -= m, at += m) {
        m = n > 254 ? 254 : n;
        if ((c = another()) == 0) continue;
        ncols--; named1(c->name, name, no); ncols++;
        c->type = 'C'; c->len = m; c->at = at; c->bytes = m;
    }
}

static void walk(int k, unsigned at, char *no)
{
    struct item *i = item(k);
    struct col *c;
    unsigned next1;
    int j, n;

    if (!room1) plainly[(k - first) >> 3] |= 1 << (k - first & 7);
    if (i->type == F_GROUP) {
        next1 = i->at;                          /* where the next one begins, in the first of them */
        for (j = k + 1; j <= last && (item(j)->parent >= k || item(j)->flags & INDEX); j++) {
            struct item *q = item(j);

            if (q->parent != k || q->type >= F_COND || q->flags & INDEX) continue;
            if (q->at < next1) { over = 1; continue; }          /* it redefines */
            if (q->at > next1) characters(at + (next1 - i->at), q->at - next1, 0, no);
            next1 = q->at + q->size * (q->occurs ? q->occurs : 1);
            if (!q->occurs) walk(j, at + (q->at - i->at), no);
            else for (n = 0; n < q->occurs; n++) {
                char s[24];

                if (n > FIELDS) error("this record has more than 128 fields", 0);
                sprintf(s, *no ? "%s_%d" : "%s%d", no, n + 1);
                walk(j, at + (q->at - i->at) + n * q->size, s);
            }
        }
        if (next1 < i->at + i->size) characters(at + (next1 - i->at), i->at + i->size - next1, 0, no);
        return;
    }
    if (i->type < F_DISP) { characters(at, i->size, i->name, no); return; }
    if (!room1) { another(); return; }
    if (shared(k)) { characters(at, i->size, i->name, no); return; }
    n = i->digits - i->scale;                   /* digits before the point */
    if (n < 1) n = 1;
    if (i->scale > 0) n += i->scale + 1;
    if (i->flags & SIGNED) n++;
    if (n > 19) { char s[256]; if (i->name) fetch(i->name, s); else *s = 0; error("this number is too long for a table: it has 19 characters at most", s); }
    c = another();
    ncols--; named1(c->name, i->name, no); ncols++;
    c->type = 'N'; c->len = n; c->dec = i->scale > 0 ? i->scale : 0; c->at = at; c->bytes = i->size;
    c->desc = describe(itemopnd(k)); c->item = k;
}

/* does it cut a number? a is what it is, for the error */
static struct col *upto(unsigned end)
{
    int k;

    for (k = 0; k < ncols; k++) if (cols[k].item && cols[k].at < end && cols[k].at + cols[k].bytes > end) return cols + k;
    return 0;
}

static void checkkey(struct akey *q)
{
    struct col *c;
    int k, n = 0, m = 0, text = 0, sign = 0;

    if (upto(q->at) || upto(q->at + q->size)) error("this key begins or ends inside of a number", 0);
    for (k = 0, c = cols; k < ncols; k++, c++) if (c->at < q->at + q->size && c->at + c->bytes > q->at) {
        n++;
        text += strlen(c->name) + 20;
        if (c->item) { m += c->len; if (item(c->item)->flags & SIGNED) sign = 1; }
        else {
            unsigned from = c->at < q->at ? q->at : c->at, to = c->at + c->bytes;
            if (to > q->at + q->size) to = q->at + q->size;
            m += to - from;
        }
    }
    if (n > 1 && sign) error("a number in a key of several fields must not have a sign", 0);
    if (m > KEYLEN) error("this key is too long: 100 characters at most", 0);
    if (text > 200 + 9 * n) error("this key has too many fields", 0);
}

/* the names in SELECT are known now */
void keysknown(void)
{
    static int k;
    struct akey *q;
    struct afile *f;
    int j;

    if (setjmp(again)) k++; else k = 1;
    for (; k <= nakeys; k++) {
        used = 0;
        q = akeys + k; f = files + q->file;
        errorline = f->line;
        if (!f->first) continue;
        j = laterfind(q->name);
        if (item(j)->type >= F_COND || filewith(j) != q->file) error("a key must be in the file's record", 0);
        itemopnd(j);
        for (q->at = j; q->at; q->at = item(q->at)->parent) if (item(q->at)->occurs) error("a key cannot be in a table", 0);
        q->at = item(j)->at - f->at; q->size = item(j)->size;
    }
    if (setjmp(again)) k++; else k = 1;
    for (; k <= nfiles; k++) {
        f = files + k;
        errorline = f->line;
        if (f->org < INDEXED || !f->first) continue;
        if (f->org == INDEXED && !f->prime) continue;
        if (f->org == RELATIVE && f->access && !f->relkey) error("RELATIVE KEY is missing", 0);
        if (f->relkey) {
            j = laterfind(f->relkey);
            if (item(j)->type < F_DISP || item(j)->type > F_PACK || item(j)->scale) error("RELATIVE KEY must be a whole number", 0);
            if (filewith(j) == k) error("RELATIVE KEY must not be in the file's record", 0);
        }
    }
    errorline = 0;
}

/* the key of file f that item k is: its number, from 0 on; or -1. part: it need only be how a key begins */
int keywith(int f, int k, int part)
{
    int j, n = 0;
    unsigned at = item(k)->at - files[f].at;

    if (filewith(k) != f) return -1;
    for (j = 1; j <= nakeys; j++) if (akeys[j].file == f) {
        if (akeys[j].at == at && (akeys[j].size == item(k)->size || (part && item(k)->size < akeys[j].size))) {
            if (akeys[j].size != item(k)->size) {
                int c;

                for (c = 0; c < ncuts && (cuts[c].file != f || cuts[c].end != at + item(k)->size); c++) ;
                if (c < ncuts) return n;
                if (ncuts == 40) fatal("too many START with a part of a key", 0);
                cuts[ncuts].file = f; cuts[ncuts].line = line; cuts[ncuts++].end = at + item(k)->size;
            }
            return n;
        }
        n++;
    }
    return -1;
}

/* struct table for file k: its number. rel: RELATIVE KEY */
void writetable(int k, struct opnd *rel)
{
    struct afile *f = files + k;
    struct col *c;
    int j, main1 = 0, n, m;

    first = f->first; over = 0;
    for (j = f->first; j <= f->last; j++) if (!item(j)->parent && item(j)->type < F_COND && !(item(j)->flags & INDEX)) {
        if (main1) over = 1;
        if (!main1 || item(j)->size > item(main1)->size) main1 = j;
    }
    for (last = f->last; last < nitems && (item(last + 1)->parent || item(last + 1)->flags & INDEX); last++) ;
    plainly = (uchar *)temp((last - first) / 8 + 1);
    ncols = room1 = 0;
    walk(main1, 0, "");
    if (item(main1)->size < f->size) characters(item(main1)->size, f->size - item(main1)->size, 0, "");
    if (cols) free(cols);
    cols = (struct col *)calloc(ncols * 2 > FIELDS ? FIELDS : ncols * 2 + 2, sizeof(struct col));     /* (a number as characters can need two) */
    if (!cols) fatal("there is no memory", 0);
    ncols = 0; room1 = 1;
    walk(main1, 0, "");
    if (item(main1)->size < f->size) characters(item(main1)->size, f->size - item(main1)->size, 0, "");
    for (n = 1, j = 0; j < ncols; j++) n += cols[j].len;
    if (n > RECORD) error("this record is too long for a table: 4000 characters at most", 0);
    for (n = 0, j = 1; j <= nakeys; j++) if (akeys[j].file == k) { checkkey(akeys + j); n++; }
    for (j = 0; j < ncuts; j++) if (cuts[j].file == k && upto(cuts[j].end)) { errorline = cuts[j].line; error("this part of a key ends inside of a number", 0); }
    /* */
    begindata(f->table);
    databyte(f->access); databyte(ncols); databyte(n); databyte(f->sharing);
    m = 58 + 2 * ncols;                         /* struct table, with tlen for all */
    dataaddress(f->table, m + 10 * n);
    dataaddress(f->table, m);
    if (rel) { dataaddress(storage, rel->at); datablock(rel->desc); } else { dataword(0); dataword(0); }
    for (j = 12; j < m; j++) databyte(0);
    for (j = 1; j <= nakeys; j++) if (akeys[j].file == k) {
        dataword(akeys[j].at); dataword(akeys[j].size); databyte(akeys[j].dups);
        for (n = 0; n < 5; n++) databyte(0);
    }
    for (j = 0, c = cols; j < ncols; j++, c++) {
        for (n = 0; n < 11; n++) databyte(c->name[n]);
        databyte(c->type); databyte(c->len); databyte(c->dec);
        dataword(c->at);
        if (c->item) datablock(c->desc); else dataword(0);
    }
    enddata();
}
