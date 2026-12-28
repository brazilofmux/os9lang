/* Tables: .dbf files as dBASE III writes them, in ten areas */
#include "xb.h"
#include "table.h"
#include "text.h"
#include "memo.h"
#include "codes.h"
#include "ndx.h"
#include "prog.h"
#ifdef OS9
#include <far.h>
#endif

struct area *areas[AREAS + 1], *here = 0;
int current = 0;                        /* the area that is selected */
static byte stamps = 0;

static unsigned low(char *s) { return (s[0] & 255) | (s[1] & 255) << 8; }
static void setlow(char *s, unsigned v) { s[0] = v; s[1] = v >> 8; }

void select1(int k) { current = k; here = areas[k]; }
struct area *needed(void)
{
    if (!here) error(E_NOTABLE);
    GATE;
    if (here->stale) resolve(here);
    return here;
}

/* ---------------------------------------------------------------- expressions of an area: keys, filters, relations */
int lent = -1;
struct value *runat(struct area *a, int at)
{
    static struct value v;
    struct value *s = sp;
    char *t = top;
    int was = current, e = ended, l = lent;

    if (a != here) { if (l < 0) lent = was; select1(a->no); }
    v = *run(at);
    if (current != was) select1(was);
    lent = l; sp = s; top = t; ended = e;
    return &v;
}

struct value *runkept(struct area *a, struct kept *k)
{
    int at = mark(-1);
    struct value *v;

    if (at + k->n > CODE) error(E_DEEP);
    memcpy(code + at, k->codes, k->n);
    mark(at + k->n);
    v = runat(a, at);
    mark(at);
    return v;
}

struct kept *keepcode(void)
{
    struct kept *k;
    char *s;
    int at, n, l;
    byte *c;

    skip(); s = p;
    at = expression(); n = mark(-1) - at;
    for (c = code + at; *c != K_END; c += length1(c)) if (*c == K_USER) error(E_OWN);
    for (l = p - s; l && s[l - 1] == ' '; l--) ;
    k = malloc(sizeof *k + n + l + 1);
    if (!k) error(E_MEMORY);
    k->n = n; memcpy(k->codes, code + at, n);
    k->text = (char *)k->codes + n; memcpy(k->text, s, l); k->text[l] = 0;
    mark(at);
    return k;
}

/* ---------------------------------------------------------------- records */
static void follow1(struct area *a)     /* those that follow go there now */
{
    struct relation *r;

    for (r = a->relations; r; r = r->next) if (r->child->stale && r->child->how == r) resolve(r->child);
}

/* the keys that it has now; before something is changed */
void touch(struct area *a)
{
    int k;

    GATE;
    mustown(a);
    follow1(a);                         /* they follow a move, not a change */

    if (!a->nix || a->keyed) return;
    for (k = 0; k < a->nix; k++) keyof(a, a->ix[k], a->ix[k]->old);
    a->keyed = 1;
}

/* and those that it got */
static void rekey(struct area *a)
{
    char new[KEY];
    int k, how = a->keyed;
    struct ndx *x;

    a->keyed = 0;
    for (k = 0; k < a->nix; k++) {
        x = a->ix[k];
        keyof(a, x, new);
        if (how == 1) { if (!memcmp(new, x->old, x->len)) continue; treeremove(x, x->old, a->rec); }
        treeinsert(x, new, a->rec);
    }
}

/* what was changed in the record goes to the file (that is, to the cache) */
void keep(struct area *a)
{
    if (!a->dirty) return;
    a->dirty = 0;
    if (a->keyed) rekey(a);
    diskwrite(a->file, a->place, a->buf, a->length);
}

void load(struct area *a)
{
    if (a->loaded) return;
    GATE;
    if (a->stale) { resolve(a); if (a->loaded) return; }
    if (a->eof) memset(a->buf, ' ', a->length);
    else if (a->moved == moved && a->block) farget(a->block, a->off, a->buf, a->length);
    else {
        a->block = 0;
        if (diskpeek(a->file, a->place, a->buf, a->length, &a->block, &a->off)) a->moved = moved;
        else diskread(a->file, a->place, a->buf, a->length);
    }
    a->loaded = 1;
}

static void at(struct area *a, i32 n)
{
    if (a->dirty) keep(a);
    a->loaded = 0; a->found = 0;
    if (n == a->rec + 1) a->place += a->length; else a->place = a->head + (n - 1) * a->length;
    a->block = 0;
    a->rec = n;
    a->stale = 0;
    if (a->relations) related(a);
}

/* the tables that follow this one must move, too. They do when they are asked for something */
void related(struct area *a)
{
    struct relation *r;

    for (r = a->relations; r; r = r->next) {
        struct area *c = r->child;
        if (c->stale && c->how == r) continue;
        if (c->dirty) keep(c);
        c->loaded = 0; c->found = 0;
        c->stale = 1; c->how = r; c->parent = a;
        related(c);
    }
}

void resolve(struct area *a)
{
    struct area *q = a->parent;
    struct value v;

    if (q->stale) resolve(q);
    if (q->eof) { a->stale = 0; go(a, 0L); return; }
    v = *runkept(q, a->how->key);
    a->stale = 0;
    if (a->order) { seek(a, &v, 0); return; }
    if (!NUMERIC(&v)) error(E_NOTINDEXED);
    truncate1(&v);
    go(a, v.t == 'N' ? v.u.l : 0L);
}

/* a does not say any more where others are, and if it is closed, nobody says it for a */
void unrelate(struct area *a, int close)
{
    struct relation *r, **q;
    int k;

    for (k = 0; k < AREAS; k++) if (areas[k] && areas[k]->stale && areas[k]->parent == a) resolve(areas[k]);
    while ((r = a->relations) != 0) { a->relations = r->next; free(r->key); free(r); }
    if (close) for (k = 0; k < AREAS; k++) if (areas[k])
        for (q = &areas[k]->relations; (r = *q) != 0; ) if (r->child == a) { *q = r->next; free(r->key); free(r); } else q = &r->next;
}

void go(struct area *a, i32 n)
{
    GATE;
    a->bof = !a->count; a->eof = n < 1 || n > a->count;
    at(a, a->eof ? a->count + 1 : n);
}

/* SET DELETED ON and SET FILTER: those are left out */
static int hidden(struct area *a)
{
    struct value *v;

    if (set.deleted) { load(a); if (*a->buf == '*') return 1; }
    if (!a->filter) return 0;
    v = runkept(a, a->filter);
    if (v->t != 'L') error(E_NOTLOGICAL);
    return !v->u.l;
}

/* ---------------------------------------------------------------- in the order of an index */
#define ORDER(a) (a)->ix[(a)->order - 1]
static void toindex(struct area *a)     /* the place in the tree is that of the record */
{
    struct ndx *x = ORDER(a);
    char k[KEY];

    if (x->at == a->rec) return;
    load(a);
    keyof(a, x, k);
    treefind(x, k, a->rec);
}

static int byindex(struct area *a, i32 n)       /* to record n of the tree, or behind the last one. 0: look for another one */
{
    if (!n) { go(a, 0L); return 1; }
    at(a, n);
    a->eof = 0;
    return !hidden(a);
}

/* to the first one with that key, or one that begins with it; soft: or the next one after that */
int seek(struct area *a, struct value *v, int soft)
{
    struct ndx *x = ORDER(a);
    char k[KEY];
    int n = x->len, same, none = a->bof && a->eof;  /* none: perhaps there is no record to be seen */
    i32 r;

    GATE;
    keep(a);
    keyvalue(x, v, k);
    if (v->t == 'C' && v->len < n) n = v->len;     /* (what is longer than a key is cut) */
    a->bof = 0;
    r = treeseek(x, k, n, 0);
    for (same = 1; ; r = treestep(x, 1)) {
        if (same && r) same = treesame(x, k, n);
        if (!r || (!same && !soft)) {
            if (none || !a->count) { gotop(a); if (a->eof) return 0; }
            go(a, 0L);
            return 0;
        }
        if (byindex(a, r)) break;
    }
    a->found = same;
    return same;
}

/* one on */
void nextrecord(struct area *a)
{
    int k;

    a->bof = !a->count; a->found = 0;
    if (a->eof) return;
    GATE;
    if (a->order) {
        keep(a); toindex(a);
        while (!byindex(a, treestep(ORDER(a), 1))) ;
        return;
    }
    do {
        if (a->dirty) keep(a);
        a->loaded = 0;
        if (a->rec == a->count) a->eof = 1;
        a->rec++; a->place += a->length;
        a->off += a->length;
        k = a->off & 2047;
        if (k < a->length || k + a->length > 2048) a->block = 0;        /* not in the same piece any more */
        if (a->relations) related(a);
    } while (!a->eof && (set.deleted || a->filter) && hidden(a));
}

/* n on, or back if it is less than 0 */
void skiprecords(struct area *a, i32 n)
{
    GATE;
    a->found = 0;
    if (!n) { related(a); return; }
    a->bof = !a->count;
    for (; n > 0 && !a->eof; n--) nextrecord(a);
    for (; n < 0; n++) {
        if (a->order) {
            i32 r;
            keep(a);
            if (a->eof) r = treeend(ORDER(a), 1); else { toindex(a); r = treestep(ORDER(a), -1); }
            for (; r; r = treestep(ORDER(a), -1)) if (byindex(a, r)) break;
            if (!r) { gotop(a); a->bof = 1; return; }
            continue;
        }
        do {
            if (a->rec <= 1) { gotop(a); a->bof = 1; return; }  /* there is none before it: it stays on the first */
            a->eof = 0; at(a, a->rec - 1);
        } while (hidden(a));
    }
}

void gotop(struct area *a)
{
    GATE;
    if (a->order) {
        a->bof = 0;
        keep(a);
        if (!byindex(a, treeend(ORDER(a), 0))) nextrecord(a);
        a->bof = a->eof;
        return;
    }
    go(a, 1L);
    if (a->eof) a->bof = 1;
    else if (hidden(a)) { skiprecords(a, 1L); a->bof = a->eof; }
}

void gobottom(struct area *a)
{
    GATE;
    if (a->order) {
        i32 r;
        keep(a);
        a->bof = 0;
        for (r = treeend(ORDER(a), 1); !byindex(a, r); r = treestep(ORDER(a), -1)) ;
        a->bof = a->eof;
        return;
    }
    go(a, a->count);
    if (a->eof) a->bof = 1;
    else if (hidden(a)) { skiprecords(a, -1L); a->bof = a->eof; }
}

void appendblank(struct area *a)
{
    GATE;
    if (readonly(a->file)) error(E_READONLY);
    if (a->dirty) keep(a);
    if (!locknew(a)) { go(a, 0L); error(E_INUSE); }
    at(a, a->count + 1);
    a->eof = 1; follow1(a);             /* a new record leads nowhere */
    memset(a->buf, ' ', a->length);
    a->count++; a->eof = a->bof = 0;
    a->loaded = a->dirty = a->changed = 1;
    if (a->nix) a->keyed = 2; else keep(a);        /* (the keys come when it is complete) */
}

/* ---------------------------------------------------------------- fields */
/* the field with that name, or -1. A symbol remembers it for the table that asked last */
int fieldno(struct area *a, struct sym *s)
{
    int k;

    if (s->stamp == a->stamp) return s->field == 255 ? -1 : s->field;
    for (k = 0; k < a->fields && a->f[k].name != s; k++) ;
    s->stamp = a->stamp;
    s->field = k < a->fields ? k : 255;
    return k < a->fields ? k : -1;
}

int blankfield(struct area *a, int k)
{
    int n;

    if (!a->loaded) load(a);
    for (n = 0; n < a->f[k].len; n++) if (a->buf[a->f[k].at + n] != ' ') return 0;
    return 1;
}

void getfield(struct area *a, int k, struct value *v)
{
    struct field *f = a->f + k;
    char *s;
    int n;

    if (!a->loaded) load(a);
    s = a->buf + f->at;
    v->dec = 0; v->len = f->len;
    switch (v->t = f->type) {
    case 'C': v->u.s = s; break;
    case 'N':
        readnumber(s, f->len, v);
        if (v->dec != f->dec) rescale(v, f->dec);
        v->len = f->len;
        break;
    case 'D':
        v->len = 0; v->u.l = 0;
        if (*s != ' ') {
            for (n = 0; n < 8; n++) if (s[n] < '0' || s[n] > '9') return;
#define TWO(k) ((s[k] - '0') * 10 + s[k + 1] - '0')
            v->u.l = daynumber(TWO(0) * 100 + TWO(2), TWO(4), TWO(6));
        }
        break;
    case 'L': v->len = 0; v->u.l = *s == 'T' || *s == 't' || *s == 'Y' || *s == 'y'; break;
    default:                            /* a memo: where it is in its file */
        v->pad = a->no + 1; v->len = 0; v->u.l = 0;
        for (n = 0; n < f->len; n++) if (s[n] >= '0' && s[n] <= '9' && v->u.l < 100000000L) v->u.l = v->u.l * 10 + s[n] - '0';
    }
}

void putfield(struct area *a, int k, struct value *v)
{
    struct field *f = a->f + k;
    char *s, buf[132];
    int n;

    if (readonly(a->file)) error(E_READONLY);
    if (f->type == 'N' ? !NUMERIC(v) : f->type == 'C' || f->type == 'M' ? v->t != 'C' && v->t != 'M' : v->t != f->type) error(E_TYPE);
    if (a->stale) resolve(a);
    if (a->eof) return;
    if (f->type == 'M') { memofrom(a, k, v); return; }
    aschars(v);
    load(a); touch(a);
    s = a->buf + f->at; n = f->len;
    switch (f->type) {
    case 'C':
        if (v->len < n) { memmove(s, v->u.s, v->len); memset(s + v->len, ' ', n - v->len); }
        else memmove(s, v->u.s, n);
        break;
    case 'N':
        fieldnumber(v, n, f->dec, buf);
        if (*buf == '*') error(E_OVERFLOW);
        memcpy(s, buf, n);
        break;
    case 'D':
        if (v->u.l) { int d[3]; dayof(v->u.l, d); sprintf(buf, "%04d%02d%02d", d[0], d[1], d[2]); memcpy(s, buf, 8); }
        else memset(s, ' ', 8);
        break;
    case 'L': *s = v->u.l ? 'T' : 'F'; break;
    }
    a->dirty = a->changed = 1;
}

/* ---------------------------------------------------------------- opening, closing, making */
/* while RUN has another program, a table that is ours alone is not locked. This says so to those who would open it */
void lentmark(int f, int on)
{
    char c;

    if (readonly(f)) return;
    diskread(f, 19L, &c, 1);
    if (((c & 0x80) != 0) == on) return;
    c ^= 0x80; diskwrite(f, 19L, &c, 1); disksettle(f);
}
static void nextversion(struct area *a)
{
    char h[4];

    a->version = (a->version + 1) & 0x7fffffffL;
    setlow(h, (unsigned)(a->version & 0xffff)); setlow(h + 2, (unsigned)(a->version >> 16));
    diskwrite(a->file, 16L, h, 4);
}
static void header(struct area *a)
{
    char h[8], end = 0x1a;
    int d[3];

    dayof(today(), d);
    h[0] = a->memo ? 0x83 : 3; h[1] = d[0] % 100;    /* (dBASE takes no file with a year above 99) */
    h[2] = d[1]; h[3] = d[2];
    setlow(h + 4, (unsigned)(a->count & 0xffff)); setlow(h + 6, (unsigned)(a->count >> 16));
    diskwrite(a->file, 0L, h, 8);
    diskwrite(a->file, a->head + a->count * a->length, &end, 1);
    if (a->shared) nextversion(a);
    a->updated = today();
    a->changed = 0;
}

/* everything that is open is as it should be on the disk */
void settle(void)
{
    int k, j;
    struct area *a;

    flushothers();
    for (k = 0; k <= AREAS; k++) if ((a = areas[k]) != 0) {
        keep(a);
        if (a->changed) { header(a); disksettle(a->file); if (a->memo == 2) disksettle(a->memofile); }
        for (j = 0; j < a->nix; j++) indexsettle(a->ix[j]);
    }
    if (gates) shutgate();
}

static void freearea(struct area *a)
{
    if (a->f) free(a->f);
    if (a->buf) free(a->buf);
    if (a->name) free(a->name);
    if (a->sought) free(a->sought);
    if (a->filter) free(a->filter);
    free(a);
}

void closearea(int k)
{
    struct area *a = areas[k];
    jmp_buf now, *old = home;
    int bad = 0;

    if (!a) return;
    if (a->held) error(E_BUSY);
    home = &now;
    if (!setjmp(now)) { unrelate(a, 1); indexclose(a); keep(a); if (a->changed) header(a); disksettle(a->file); if (a->memo == 2) disksettle(a->memofile); } else bad = failed;
    home = old;
    if (bad) while (a->nix) indexlost(a);
    forgetlock(a);
    diskclose(a->file); if (a->memo == 2) diskclose(a->memofile);
    if (a->shared) { if (a->lock >= 0) diskclose(a->lock); if (!--nshared) gates = 0; }
    areas[k] = 0;
    if (k == current) here = 0;
    freearea(a);
    if (bad) error(bad);
}
void closeall(void) { int k; for (k = 0; k <= AREAS; k++) closearea(k); select1(0); }

static struct area *newarea(char *name, int fields)
{
    struct area *a = calloc(1, sizeof *a);

    if (!a) error(E_MEMORY);
    a->name = malloc(strlen(name) + 1);
    a->f = malloc(fields * sizeof *a->f + 1);
    if (!a->name || !a->f) { freearea(a); error(E_MEMORY); }
    strcpy(a->name, name);
    a->fields = fields;
    if (++stamps == 0) { forgetfields(); stamps = 1; }
    a->stamp = stamps;
    return a;
}

/* the fields' places and the room for a record. 0: no room */
static int layout(struct area *a)
{
    int k;

    a->length = 1;
    for (k = 0; k < a->fields; k++) { a->f[k].at = a->length; a->length += a->f[k].len; if (a->f[k].type == 'M') a->memo = 1; }
    return a->length <= LARGEST && (a->buf = malloc(a->length)) != 0;
}

/* an error if it is, but for area k */
void theopen(char *name, int k)
{
    int j, i;

    for (j = 0; j <= AREAS; j++) if (j != k && areas[j]) {
        if (!strcmp(areas[j]->name, name)) error(E_OPEN);
        for (i = 0; i < areas[j]->nix; i++) if (!strcmp(areas[j]->ix[i]->name, name)) error(E_OPEN);
    }
}

/* the table's name, from that of the file if there is none */
static void setalias(struct area *a, struct sym *alias, int k)
{
    char n[NAME + 1], *q, *s;
    int i;

    if (!alias) {
        for (s = q = a->name; *q; q++) if (*q == '/') s = q + 1;
        for (i = 0; i < NAME && (isalnum(s[i] & 255) || s[i] == '_'); i++) n[i] = toupper(s[i] & 255);
        n[i] = 0;
        alias = symbol(n);
    }
    if (k < AREAS) for (i = 0; i < AREAS; i++) if (areas[i] && areas[i]->alias == alias) error(E_ALIASUSED);
    a->alias = alias;
}

/* a table from a file, in area k. alias: 0, or its name */
void opentable(char *name, int k, struct sym *alias)
{
    static struct area *a;              /* (static: an error must not lose it) */
    char h[32], *q;
    static int f, lock;
    char l[84];
    int i, fields, bad = 0;
    jmp_buf now, *old = home;
    i32 size;
    int shared = openas ? openas == 1 : !set.exclusive;

    openas = 0; lock = -1;
    closearea(k);
    theopen(name, k);
    if (gates) settle();                /* nobody waits for us while we wait */
    if (shared) {
        strcpy(l, name); if ((q = strrchr(l, '.')) == 0 || strchr(q, '/')) q = l + strlen(l);
        strcpy(q, ".lck");
        lock = diskshare(l, name);
        if (lock == -1) error(E_INUSE);
    }
    f = -1;
    a = 0;
    home = &now;
    if (setjmp(now)) bad = failed;
    else {
        f = diskopen(name, shared ? 3 : 4);
again:
        for (i = 0; !disklock(f, -1L, 60); checkbreak()) if (++i == 5) error(E_INUSE);
        if (shared) diskforget(f);      /* (it may have grown since) */
        size = disksize(f);
        if (size < 33) error(E_NOTDBF);
        diskread(f, 0L, h, 32);
        if (h[19] & 0x80) {             /* lent: is the owner still there? */
            if (shared) { diskclose(f); f = -1; f = diskopen(name, 4); }
            lentmark(f, 0);
            if (shared) { diskclose(f); f = -1; f = diskopen(name, 3); if (!readonly(f)) goto again; }
        }
        i = low(h + 8);
        fields = (i - 33) / 32;
        if (((*h & 0x7f) != 3 && (*h & 0x7f) != 0x43) || fields < 1 || fields > FIELDS || i > size) error(E_NOTDBF);
        a = newarea(name, fields);
        a->file = f; a->head = i; a->lock = -1; a->version = versionof(h);
        a->count = low(h + 4) | (i32)low(h + 6) << 16;
        i = low(h + 10);
        a->updated = daynumber((h[1] & 255) + ((h[1] & 255) < 80 ? 2000 : 1900), h[2], h[3]);       /* 126 for 2026: written by others */
        for (; a->got < fields; a->got++) {
            struct field *x = a->f + a->got;
            diskread(f, 32L + 32 * a->got, h, 32);
            if (*h == 0x0d) break;
            h[NAME] = 0; for (q = h; *q; q++) *q = toupper(*q & 255);
            x->name = symbol(h); x->type = h[11] == 'F' ? 'N' : h[11]; x->len = h[16]; x->dec = x->type == 'N' ? h[17] : 0;
            if (!strchr("CNDLM", x->type) || !x->len || (x->type == 'C' && h[17]) || (x->type == 'D' && x->len != 8)) error(E_NOTDBF);
        }
        a->fields = a->got;
        if (!layout(a)) error(a->length > LARGEST ? E_NOTDBF : E_MEMORY);
        if (a->length != i) error(E_NOTDBF);
        if (a->count < 0 || a->head + a->count * a->length > size) a->count = (size - a->head) / a->length;     /* what is there */
        setalias(a, alias, k);
        a->no = k;
        if (a->memo) openmemo(a, shared ? -1 : 0);
        if (shared) {
            if (!readonly(f)) { a->lock = lock; lock = -1; }
            letothers(a);
        }
    }
    home = old;
    if (a) a->place = a->head - a->length;      /* of record 0 */
    if (bad || (shared && a->lock < 0)) if (lock >= 0) diskclose(lock);
    if (bad) { if (f >= 0) diskclose(f); if (a) freearea(a); error(bad); }
    if (shared) { a->shared = 1; nshared++; gates = 0; }
    areas[k] = a; a->no = k;
    if (k == current) here = a;
    gotop(a);
}

/* a new one with n fields, which are copied, in area k */
void maketable(char *name, struct field *x, int n, int k)
{
    char h[32];
    int i;
    static struct area *a;
    jmp_buf now, *old = home;

    closearea(k);
    theopen(name, -1);
    a = newarea(name, n);
    memcpy(a->f, x, n * sizeof *x);
    home = &now;
    if (setjmp(now)) { home = old; freearea(a); error(failed); }
    setalias(a, (struct sym *)0, k);
    home = old;
    if (!layout(a)) { i = a->length > LARGEST; freearea(a); error(i ? E_RECORD : E_MEMORY); }
    home = &now;
    if (setjmp(now)) { home = old; freearea(a); error(failed); }
    a->file = diskopen(name, 2); a->lock = -1;
    disklock(a->file, -1L, 60);
    home = old;
    a->head = 32 * n + 34; a->place = a->head - a->length;
    areas[k] = a; a->no = k;
    if (k == current) here = a;
    memset(h, 0, 32);
    setlow(h + 8, a->head); setlow(h + 10, a->length);
    diskwrite(a->file, 0L, h, 32);
    for (i = 0; i < n; i++) {
        memset(h, 0, 32);
        strcpy(h, x[i].name->name);
        h[11] = x[i].type; h[16] = x[i].len; h[17] = x[i].dec;
        diskwrite(a->file, 32L * (i + 1), h, 32);
    }
    h[0] = 0x0d; h[1] = 0;
    diskwrite(a->file, 32L * n + 32, h, 2);
    if (a->memo) openmemo(a, 1);
    header(a);
    go(a, 0L); a->bof = 1;
}

/* the records from n + 1 on go away */
void shorten(struct area *a, i32 n)
{
    a->dirty = 0; a->loaded = 0; a->keyed = 0;
    a->count = n;
    disktrim(a->file, a->head + n * a->length);
    if (!n && a->memo) zapmemo(a);
    header(a);
    indexagain(a);
    gotop(a);
}

/* the last record, which is new, was not wanted. (Its keys have not been made yet) */
void takeback(struct area *a)
{
    int n;

    if (a->shared) {                    /* its keys may be there, and others behind it */
        GATE;
        load(a); a->keyed = 0; touch(a);
        if (a->rec < a->count) { *a->buf = '*'; a->dirty = a->changed = 1; go(a, a->count + 1); return; }
        for (n = 0; n < a->nix; n++) treeremove(a->ix[n], a->ix[n]->old, a->rec);
        a->changed = 1;
    }
    a->dirty = a->loaded = a->keyed = 0;
    a->count--;
    disktrim(a->file, a->head + a->count * a->length);
    go(a, a->count + 1);
}
