/* The commands for order: INDEX, SEEK, SORT, TOTAL, UPDATE, JOIN, and SET for indexes, filters and relations */
#include "xb.h"
#include "table.h"
#include "codes.h"
#include "ndx.h"
#include "scope.h"

static int ended1(void) { skip(); return !*p; }

/* ---------------------------------------------------------------- INDEX, REINDEX, SEEK, FIND */
void indexlist(struct area *a)          /* the names that are next */
{
    char f[80];

    for (;; p++) {
        filename(f, ".ndx"); skip();
        if (!*f) wrong(E_SYNTAX, p);
        indexopen(a, f);
        if (*p != ',') break;
    }
    a->order = 1;
    gotop(a);
}

void indexing(void)
{
    char f[80], *key;
    struct area *a = needed();
    int unique = set.unique;

    if (!word("ON")) wrong(E_SYNTAX, p);
    key = p; expression();
    if (!word("TO")) wrong(E_SYNTAX, p);
    filename(f, ".ndx");
    if (!*f) wrong(E_SYNTAX, p);
    if (word("UNIQUE")) unique = 1;
    lineend();
    indexclose(a);
    if (!mayreplace(f)) return;
    p = key;
    indexnew(a, f, unique);
    gotop(a);
    tell(a->count, " indexed");
}

void reindex(void)
{
    struct area *a = needed();

    if (!a->nix) error(E_NOTINDEXED);
    alone(a);
    if (a->held) error(E_BUSY);
    indexagain(a);
    gotop(a);
    tell(a->count, " indexed");
}

void seeking(int find)
{
    struct area *a = needed();
    struct value v, *w;
    int n;

    if (!a->order) error(E_NOTINDEXED);
    if (find) {                         /* what is in the line, as it is */
        skip();
        n = strlen(p);
        if (n > 1 && (*p == '"' || *p == '\'') && p[n - 1] == *p) { p++; n -= 2; }
        if (n > LONGEST) error(E_LONG);
        v.t = 'C'; v.dec = 0; v.len = n; v.u.s = p; w = &v;
        if (a->ix[a->order - 1]->type == 'N') { p[n] = 0; readnumber(p, n, &v); }
        else if (a->ix[a->order - 1]->type == 'D') { v.u.l = readdate(p, n); v.t = 'D'; }
    } else { w = eval(0); lineend(); }
    if (!seek(a, w, set.softseek) && set.talk && prompting) { outs("No find."); newline(); }
}

/* ---------------------------------------------------------------- SET INDEX, ORDER, FILTER, RELATION */
static int reaches(struct area *a, struct area *b)      /* does a move b? */
{
    struct relation *r;

    if (a == b) return 1;
    for (r = a->relations; r; r = r->next) if (reaches(r->child, b)) return 1;
    return 0;
}

static void relate(void)
{
    struct area *a = needed(), *b;
    struct relation *r, **q;
    struct kept *k;
    char n[NAME + 1], *was = p;
    int first = 1;

    if (ended1()) { unrelate(a, 0); return; }
    for (; *was; was++) if (*was == ' ') { char *s = p; p = was; if (word("ADDITIVE") && ended1()) { first = 0; *was = 0; p = s; break; } p = s; }
    for (;; p++) {
        was = p; expression();
        if (!word("INTO")) wrong(E_SYNTAX, p);
        if (!name(n)) wrong(E_SYNTAX, p);
        b = aliased(symbol(n));
        if (reaches(b, a)) error(E_CYCLIC);
        { char *s = p; p = was; k = keepcode(); p = s; }
        if (first) unrelate(a, 0);
        first = 0;
        for (q = &a->relations; (r = *q) != 0; ) if (r->child == b) { if (b->stale && b->how == r) b->stale = 0; *q = r->next; free(r->key); free(r); } else q = &r->next;
        r = malloc(sizeof *r);
        if (!r) { free(k); error(E_MEMORY); }
        r->next = 0; r->child = b; r->key = k; *q = r;
        if (ended1()) break;
        if (*p != ',') wrong(E_PHRASE, p);
    }
    related(a);
}

int setorder(void)
{
    struct area *a;
    int k;

    if (word("INDEX")) {
        if (!word("TO")) wrong(E_SYNTAX, p);
        a = needed();
        indexclose(a);
        if (!ended1()) indexlist(a);
    } else if (word("ORDER")) {
        a = needed(); k = 0;
        word("TO");
        if (!ended1()) k = integer(eval('N'));
        if (k < 0 || k > a->nix) error(E_ORDER);
        keep(a);
        a->order = k;
    } else if (word("FILTER")) {
        struct kept *f = 0;
        if (!word("TO")) wrong(E_SYNTAX, p);
        a = needed();
        if (!ended1()) {
            f = keepcode();
            if (*p) { free(f); wrong(E_PHRASE, p); }
        }
        if (a->filter) free(a->filter);
        a->filter = f;
    } else if (word("RELATION")) {
        if (!word("TO")) wrong(E_SYNTAX, p);
        relate();
    } else return 0;
    return 1;
}

/* ---------------------------------------------------------------- SORT */
void sorting(void)
{
    struct { byte field, down, upper; } keys[10];
    char file[80], n[NAME + 1], key[LONGEST], *s;
    struct area *a = needed(), *b;
    struct field *f;
    struct value v;
    int m = 0, k, j, l, len = 0, down = 0, was = current;
    i32 rec, done = 0;

    *file = 0;
    noclauses();
    for (;;) {
        clauses();
        if (ended1()) break;
        if (word("TO")) filename(file, ".dbf");
        else if (word("DESCENDING")) down = 1;
        else if (word("ASCENDING")) ;
        else if (word("ON")) do {
            if (*p == ',') p++;
            if (m == 10) error(E_FIELDS);
            if (!name(n)) wrong(E_SYNTAX, p);
            k = fieldno(a, symbol(n));
            if (k < 0 || a->f[k].type == 'M') wrong(E_FIELD, p);
            keys[m].field = k; keys[m].down = keys[m].upper = 0;
            for (skip(); *p == '/'; skip()) for (p++; isalpha(*p & 255); p++) {
                k = toupper(*p & 255);
                if (k == 'D') keys[m].down = 1; else if (k == 'C') keys[m].upper = 1; else if (k != 'A') wrong(E_PHRASE, p);
            }
            f = a->f + keys[m++].field;
            len += f->type == 'N' || f->type == 'D' ? 8 : f->len;
        } while (*p == ',');
        else wrong(E_PHRASE, p);
    }
    if (!*file || !m) error(E_SYNTAX);
    if (len > LONGEST - 4) error(E_KEY);
    if (!mayreplace(file)) return;
    f = newfields(a->fields);
    memcpy(f, a->f, a->fields * sizeof *f);
    maketable(file, f, a->fields, AREAS);
    b = areas[AREAS];
    sortbegin(len);
    for (begin(ALL); another(); ) {
        for (s = key, k = 0; k < m; k++) {
            f = a->f + keys[k].field;
            getfield(a, keys[k].field, &v);
            if (f->type == 'N' || f->type == 'D') { l = 8; number8(&v, s); }
            else if (f->type == 'L') { l = 1; *s = v.u.l; }
            else { l = f->len; memcpy(s, v.u.s, l); if (keys[k].upper) for (j = 0; j < l; j++) s[j] = toupper(s[j] & 255); }
            if (keys[k].down || down) for (j = 0; j < l; j++) s[j] = ~s[j];
            s += l;
        }
        sortput(key, a->rec);
    }
    sortend();
    for (; sortnext(key, &rec); done++) {
        checkbreak();
        go(a, rec); load(a);
        appendblank(b);
        memcpy(b->buf, a->buf, a->length); *b->buf = ' '; b->dirty = 1;        /* (as Clipper: none is deleted there) */
    }
    go(a, 0L);
    select1(was);
    closearea(AREAS);
    tell(done, " sorted");
}

/* ---------------------------------------------------------------- TOTAL */
void totalling(void)
{
    char file[80], text1[LONGEST];
    struct area *a = needed(), *b;
    struct field *f;
    struct value v, *w, last, *sums;
    byte *which = (byte *)room1(FIELDS), *map = (byte *)room1(FIELDS), *back = (byte *)room1(FIELDS);
    int k, n = 0, m = 0, at, was = current, begun = 0;
    i32 done = 0;

    noclauses();
    if (!word("ON")) wrong(E_SYNTAX, p);
    at = expression();
    clauses();
    if (!word("TO")) wrong(E_SYNTAX, p);
    filename(file, ".dbf");
    if (!*file) wrong(E_SYNTAX, p);
    clauses();
    if (word("FIELDS")) {
        n = fieldlist(a, which);
        for (k = 0; k < n; k++) if (a->f[which[k]].type != 'N') error(E_NOTNUMERIC);
    } else for (k = 0; k < a->fields; k++) if (a->f[k].type == 'N') which[n++] = k;
    clauses(); lineend();
    if (!mayreplace(file)) return;
    f = newfields(a->fields);
    for (k = 0; k < a->fields; k++) if (a->f[k].type == 'M') map[k] = 255; else { back[k] = map[k] = m; f[m++] = a->f[k]; }
    if (!m) error(E_FIELDS);
    maketable(file, f, m, AREAS);
    b = areas[AREAS];
    sums = (struct value *)room1(n * sizeof *sums + 1);
    for (begin(ALL); another(); ) {
        sp = base; forgetchars();
        w = run(at);
        if (!begun || w->t != last.t || (w->t == 'C' && w->len != last.len) || order(w, &last)) {
            last = *w;
            if (w->t == 'C') { memcpy(text1, w->u.s, w->len); last.u.s = text1; }
            if (begun) for (k = 0; k < n; k++) putfield(b, map[which[k]], sums + k);
            appendblank(b); copyfields(a, b, map); *b->buf = *a->buf; b->dirty = 1;
            for (k = 0; k < n; k++) whole(sums + k, 0L);
            begun = 1; done++;
        }
        for (k = 0; k < n; k++) { getfield(a, which[k], &v); add(sums + k, &v, 0); }
    }
    if (begun) for (k = 0; k < n; k++) putfield(b, map[which[k]], sums + k);
    select1(was);
    closearea(AREAS);
    tell(done, " generated");
}

/* ---------------------------------------------------------------- UPDATE */
void updating(void)
{
    struct { int k, at; } *t;
    struct area *a = needed(), *b;
    struct value key, *w;
    char n[NAME + 1], text1[LONGEST];
    int random, at, k, m;
    i32 done = 0;

    random = word("RANDOM");
    if (!word("ON")) wrong(E_SYNTAX, p);
    at = expression();
    if (!word("FROM") || !name(n)) wrong(E_SYNTAX, p);
    b = aliased(symbol(n));
    if (b == a) error(E_ALIAS);
    if (word("RANDOM")) random = 1;
    if (!word("REPLACE")) wrong(E_SYNTAX, p);
    for (k = 0, m = 1; p[k]; k++) if (p[k] == ',') m++;
    t = (void *)room1(m * sizeof *t);
    for (m = 0; ; p++) {
        if (!name(n)) wrong(E_SYNTAX, p);
        t[m].k = fieldno(a, symbol(n));
        if (t[m].k < 0) wrong(E_FIELD, p);
        if (!word("WITH")) wrong(E_SYNTAX, p);
        t[m++].at = expression();
        if (*p != ',') break;
    }
    if (word("RANDOM")) random = 1;
    lineend();
    if (random && !a->order) error(E_NOTINDEXED);
    if (readonly(a->file)) error(E_READONLY);
    lockall(a);
    if (!random) gotop(a);
    for (gotop(b); !b->eof; nextrecord(b)) {
        checkbreak();
        sp = base; forgetchars();
        key = *runat(b, at);
        if (key.t == 'C') { memcpy(text1, key.u.s, key.len); key.u.s = text1; }
        if (random) { if (!seek(a, &key, 0)) continue; }
        else {
            for (k = 1; !a->eof; nextrecord(a)) { w = runat(a, at); if ((k = order(w, &key)) >= 0) break; }
            if (k) continue;
        }
        for (k = 0; k < m; k++) { sp = base; forgetchars(); putfield(a, t[k].k, run(t[k].at)); }
        done++;
    }
    giveback();
    tell(done, " updated");
}

/* ---------------------------------------------------------------- JOIN */
void joining(void)
{
    struct { struct area *a; byte k; } *t;
    struct area *a = needed(), *b, *c, *x;
    struct field *f;
    char file[80], n[NAME + 1];
    int at = -1, k, j, m = 0, was = current;
    i32 done = 0;

    if (!word("WITH") || !name(n)) wrong(E_SYNTAX, p);
    b = aliased(symbol(n));
    if (b == a) error(E_ALIAS);
    if (!word("TO")) wrong(E_SYNTAX, p);
    filename(file, ".dbf");
    if (!*file) wrong(E_SYNTAX, p);
    t = (void *)room1(FIELDS * sizeof *t);
    while (!ended1()) {
        if (word("FOR")) at = expression();
        else if (word("FIELDS")) do {
            if (*p == ',') p++;
            if (!name(n)) wrong(E_SYNTAX, p);
            x = 0;
            if (*p == '-' && p[1] == '>') { p += 2; x = aliased(symbol(n)); if (!name(n)) wrong(E_SYNTAX, p); }
            if (!x) x = fieldno(a, symbol(n)) >= 0 ? a : b;
            k = fieldno(x, symbol(n));
            if (k < 0 || (x != a && x != b)) wrong(E_FIELD, p);
            if (m == FIELDS) error(E_FIELDS);
            t[m].a = x; t[m++].k = k;
            skip();
        } while (*p == ',');
        else wrong(E_PHRASE, p);
    }
    if (at < 0) error(E_SYNTAX);
    if (!m) for (x = a; x; x = x == a ? b : 0) for (k = 0; k < x->fields && m < FIELDS; k++) {
        if (x->f[k].type == 'M' || (x == b && fieldno(a, x->f[k].name) >= 0)) continue;
        t[m].a = x; t[m++].k = k;
    }
    f = newfields(m);
    for (k = 0; k < m; k++) {
        f[k] = t[k].a->f[t[k].k];
        for (j = 0; j < k; j++) if (f[j].name == f[k].name) error(E_FIELDS);
        if (f[k].type == 'M') error(E_FIELDS);
    }
    if (!mayreplace(file)) return;
    maketable(file, f, m, AREAS);
    c = areas[AREAS];
    for (gotop(a); !a->eof; nextrecord(a)) for (gotop(b); !b->eof; nextrecord(b)) {
        checkbreak();
        if (!true1(at)) continue;
        load(a); load(b);
        appendblank(c);
        for (k = 0; k < m; k++) memcpy(c->buf + c->f[k].at, t[k].a->buf + t[k].a->f[t[k].k].at, c->f[k].len);
        c->dirty = 1; done++;
    }
    select1(was);
    closearea(AREAS);
    tell(done, " joined");
}

/* ---------------------------------------------------------------- DISPLAY STATUS */
void status(int stop)
{
    char buf[LINE + 60];
    int k, j;
    struct area *a;
    struct relation *r;

    for (k = 0; k < AREAS; k++) if ((a = areas[k]) != 0) {
        newline();
        if (k == current) { outs("Currently Selected Database:"); newline(); }
        sprintf(buf, "Select area: %2d, Database in Use: %.70s   Alias: %s", k + 1, a->name, a->alias->name); outs(buf); newline();
        for (j = 0; j < a->nix; j++) {
            sprintf(buf, "%s Index file: %.70s  Key: %s%s", j + 1 == a->order ? "Master" : "      ", a->ix[j]->name, a->ix[j]->key->text, a->ix[j]->unique ? "  Unique" : "");
            outs(buf); newline();
        }
        if (a->shared) {
            outs("Shared"); if (a->flocked) outs(", the file is locked"); else if (a->locked) { sprintf(buf, ", record %ld is locked", (long)a->locked); outs(buf); }
            newline();
        }
        if (a->filter) { outs("Filter: "); outs(a->filter->text); newline(); }
        for (r = a->relations; r; r = r->next) { sprintf(buf, "Related into: %s  Relation: ", r->child->alias->name); outs(buf); outs(r->key->text); newline(); }
        if (stop) { outs("Press any key to continue..."); getkey(); newline(); }
    }
}
