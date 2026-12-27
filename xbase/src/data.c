/* The commands for tables */
#include "xb.h"
#include "table.h"
#include "text.h"
#include "memo.h"
#include "codes.h"
#include "prog.h"
#include "ndx.h"
#include "scope.h"

/* ---------------------------------------------------------------- which records: ALL, NEXT n, RECORD n, REST; FOR, WHILE */
static struct { byte scope, begun; i32 n; int whether, as_long; char *text, *end; } c;
static char *scopes[] = { "ALL", "NEXT", "RECORD", "REST", "FOR", "WHILE", 0 };

static struct quick { byte op, number, units, point, len, skip; int at, field, next; char *text; } quicks[8];       /* see test() */
static int nquicks;
static byte busy = 0;                   /* a command goes through records */

/* what it needs, while a function is called; the tables must stay open then */
struct scan { int current; byte nquicks; char c[sizeof c], quicks[sizeof quicks]; };
char *scansave(void)
{
    struct scan *s;
    int k;

    if (!busy) return 0;
    s = (struct scan *)room1(sizeof *s);
    memcpy(s->c, &c, sizeof c); memcpy(s->quicks, quicks, sizeof quicks);
    s->current = current; s->nquicks = nquicks;
    for (k = 0; k <= AREAS; k++) if (areas[k] && !areas[k]->held) areas[k]->held = running + 1;
    busy = 0;
    return (char *)s;
}
void scanback(char *t)
{
    struct scan *s = (struct scan *)t;

    busy = 0;
    if (!s) return;
    memcpy(&c, s->c, sizeof c); memcpy(quicks, s->quicks, sizeof quicks);
    nquicks = s->nquicks; select1(s->current);
    letgo(running + 1);
    busy = 1;
}
/* what commands at depth d or deeper held is free */
void letgo(int d) { int k; for (k = 0; k <= AREAS; k++) if (areas[k] && areas[k]->held >= d) areas[k]->held = 0; }

void noclauses(void) { nquicks = 0; c.scope = c.begun = 0; c.whether = c.as_long = -1; c.text = 0; }

/* those that are next; they may be before other parts of a command and behind them */
void clauses(void)
{
    int k;

    while ((k = oneof(scopes)) >= 0) {
        if (k < 4) {
            if (c.scope) wrong(E_PHRASE, p);
            c.scope = k + 1; c.n = 0;
            if (k == 1 || k == 2) {
                run(expression());
                if (!NUMERIC(sp)) error(E_NOTNUMERIC);
                truncate1(sp);
                c.n = sp->t == 'N' ? sp->u.l : BIGGEST;
                if (c.n < 0) c.n = 0;
                if (!c.n && k == 1) c.n = -1;
                sp--;
            }
        } else if (k == 4) { skip(); c.text = p; c.whether = expression(); c.end = p; }
        else c.as_long = expression();
        skip();
    }
}

/* A field compared with a constant, as most conditions are: that is done with the record's own text. The code stays behind it, for
 * records where that is not possible: a number below 0, a blank one or one that is not written as we do it */

byte *test(byte *c)                     /* where it goes on */
{
    struct quick *q = quicks + *c;
    register char *s;
    int k, d;

    if (!here->loaded) load(here);
    s = here->buf + q->at;
    if (q->number) {
        k = q->units;
        if (q->point && s[k + 1] != '.') goto slow;
        d = s[q->len - 1];
        if (d < '0' || d > '9') goto slow;
        d = k;
        for (k = 0; k < d && s[k] == ' '; k++) ;
        if (s[k] > '9' || (s[k] < '1' && (s[k] != '0' || k < d))) goto slow;
        d = q->skip - k;                /* the one with more digits is larger */
        if (!d) d = memcmp(s + k, q->text + k, q->len - k);
    } else {
        d = memcmp(s, q->text, q->len);
        if (set.exact && (!d || q->op > K_NE)) goto slow;
    }
    switch (q->op) {
    case K_EQ: d = d == 0; break;
    case K_NE: d = d != 0; break;
    case K_LT: d = d < 0; break;
    case K_GT: d = d > 0; break;
    case K_LE: d = d <= 0; break;
    default: d = d >= 0;
    }
    sp->t = 'L'; sp->len = sp->dec = 0; sp->u.l = d;
    return code + q->next;
slow:
    getfield(here, q->field, sp);
    return c + 2;
}

/* how long an instruction is */
int length1(byte *c)
{
    switch (*c) {
    case K_NUM: return 3 + sizeof(i32);
    case K_DBL: return 3 + sizeof(double);
    case K_STR: return c[1] + 2;
    case K_VAR: case K_NAME: case K_AND: case K_OR: case K_ELSE: case K_JUMP: case K_CALL: case K_REF: return 3;
    case K_FIELD: return 5;
    case K_USER: return 4;
    case K_INDEX: return 2;
    }
    return 1;
}

static void quicken(int at)
{
    byte *c, *e, *was;
    struct quick *q;
    struct value v;
    struct field *f;
    int k;

    if (at < 0) return;
    for (c = code + at; *c != K_END; ) {
        was = c;
        if (*c != K_NAME && *c != K_TEST) { c += length1(c); continue; }
        switch (*c++) {
        case K_TEST: c = code + quicks[*c].next; break;
        case K_NAME:
            k = fieldno(here, symbolno(c[0] << 8 | c[1]));
            c += 2;
            if (k < 0 || nquicks == 8 || (symbolno(c[-2] << 8 | c[-1])->v && symbolno(c[-2] << 8 | c[-1])->v->local)) break;
            q = quicks + nquicks; f = here->f + k;
            q->field = k; q->at = f->at;
            if (*c == K_STR && f->type == 'C') {
                e = c + 2 + c[1];
                if (!c[1] || c[1] > f->len) break;
                q->number = 0; q->len = c[1]; q->text = (char *)c + 2;
            } else if (*c == K_NUM && f->type == 'N') {
                e = c + 3 + sizeof v.u.l;
                v.t = 'N'; v.dec = c[1]; memcpy(&v.u.l, c + 3, sizeof v.u.l);
                if (v.dec != f->dec) rescale(&v, f->dec);
                if (v.t != 'N' || v.dec != f->dec) break;
                q->text = room1(f->len + 1);
                fieldnumber(&v, f->len, f->dec, q->text);
                if (*q->text == '*') break;
                q->number = 1; q->len = f->len; q->point = f->dec != 0;
                q->units = f->len - 1 - (f->dec ? f->dec + 1 : 0);
                for (q->skip = 0; q->text[q->skip] == ' '; q->skip++) ;
            } else break;
            if (*e < K_EQ || *e > K_GE) break;
            q->op = *e;
            c = e + 1; q->next = c - code;
            was[0] = K_TEST; was[1] = nquicks++;
        }
    }
}

int true1(int at)
{
    struct value *v;

    sp = base; forgetchars();
    v = run(at);
    if (v->t != 'L') error(E_NOTLOGICAL);
    return v->u.l != 0;
}

/* otherwise: what is meant without a scope, a FOR or WHILE */
void begin(int otherwise)
{
    struct area *a = needed();

    skip(); if (*p) wrong(E_PHRASE, p);
    quicken(c.whether); quicken(c.as_long);
    busy = 1;
    if (!c.scope) c.scope = c.as_long >= 0 ? REST : c.whether >= 0 ? ALL : otherwise;
    if (c.scope == ALL) gotop(a);
    if (c.scope == RECORD) { if (c.n < 1 || c.n > a->count) error(E_RANGE); go(a, c.n); }
    if (c.scope == RECORD || c.scope == NOTHING) c.n = 1;
    if (c.scope == ALL || c.scope == REST) c.n = 0;
}

/* to the next one, if there is one. NEXT n ends on the last one that it had */
static int another1(void)
{
    for (;;) {
        if (c.n < 0) return 0;
        if (c.begun) {
            if (c.n && !--c.n) return 0;
            nextrecord(here);
        }
        c.begun = 1;
        checkbreak();
        if (here->eof || (c.as_long >= 0 && !true1(c.as_long))) return 0;
        if (c.whether < 0 || true1(c.whether)) return 1;
    }
}

int wanted(void) { return c.whether < 0 || true1(c.whether); }
int another(void) { return another1() ? 1 : (busy = 0); }

void tell(i32 n, char *what)
{
    char buf[60];

    if (!set.talk || !prompting) return;
    if (column > 0) newline();
    sprintf(buf, "%7ld record%s%s", (long)n, n == 1 ? "" : "s", what); outs(buf); newline();
}

static void place(char *what)
{
    char buf[40];

    if (!set.talk || !prompting) return;
    if (column > 0) newline();
    sprintf(buf, "%s %7ld", what, (long)here->rec); outs(buf); newline();
}

static void after(char *f, char *ext)  /* a file's name without a point gets that */
{
    char *s = strrchr(f, '/');
    if (*f && !strchr(s ? s : f, '.')) strcat(f, ext);
}

static void end(void) { skip(); if (*p) wrong(E_PHRASE, p); }
void lineend(void) { end(); }
void lineend1(void) { end(); }

/* ---------------------------------------------------------------- lists of fields */
/* the names that are next: their numbers in to. How many */
int fieldlist(struct area *a, byte *to)
{
    char n[NAME + 1];
    int k, m = 0;

    do {
        if (*p == ',') p++;
        if (!name(n)) wrong(E_SYNTAX, p);
        k = fieldno(a, symbol(n));
        if (k < 0) wrong(E_FIELD, p);
        if (m == FIELDS) wrong(E_FIELDS, p);
        to[m++] = k;
        skip();
    } while (*p == ',');
    return m;
}

/* ---------------------------------------------------------------- USE, SELECT, CLOSE, CREATE */
void use(void)
{
    char file[80], n[NAME + 1];
    struct sym *s = 0;
    char *list1 = 0;
    int how = 0;

    skip();
    if (!*p) { closearea(current); return; }
    filename(file, ".dbf");
    for (skip(); *p; skip()) {
        if (word("ALIAS")) { if (!name(n)) wrong(E_SYNTAX, p); s = symbol(n); }
        else if (word("INDEX")) { char f[80]; for (list1 = p; ; p++) { filename(f, ".ndx"); skip(); if (*p != ',') break; } }
        else if (word("EXCLUSIVE")) how = 2; else if (word("SHARED")) how = 1; else wrong(E_PHRASE, p);
    }
    neterr = 0; soft = 1; openas = how;
    opentable(file, current, s);
    soft = 0;
    if (list1) { p = list1; indexlist(here); }
}

void selecting(void)
{
    char n[NAME + 1], *was;
    int k;

    skip(); was = p;
    if (isdigit(*p & 255) || *p == '(') {
        k = integer(eval('N'));
        if (!k) { while (k < AREAS && areas[k]) k++; if (k == AREAS) error(E_FILES); }
        else k--;
    } else {
        if (!name(n)) wrong(E_SYNTAX, p);
        for (k = 0; k < AREAS; k++) if (areas[k] && !strcmp(areas[k]->alias->name, n)) break;
        if (k == AREAS) k = n[1] ? -1 : *n - 'A';
    }
    end();
    if (k < 0 || k >= AREAS) wrong(E_ALIAS, was);
    select1(k);
}

static void types(struct field *f, int c, char *at)
{
    f->type = c;
    if (c == 'D') { f->len = 8; f->dec = 0; }
    else if (c == 'L') { f->len = 1; f->dec = 0; }
    else if (c == 'M') { f->len = 10; f->dec = 0; }
    else if (c == 'C' ? f->len < 1 || f->len > 254 || f->dec : c != 'N' || f->len < 1 || f->len > 19 || (f->dec && (f->dec > 15 || f->dec > f->len - 2)))
        wrong(E_FIELDS, at);
}

struct field *newfields(int n)
{
    struct field *f = (struct field *)room1(n * sizeof *f);

    if (!f) error(E_MEMORY);
    return f;
}

static int readint(void)
{
    int n = 0;

    skip();
    while (isdigit(*p & 255)) { if (n < 1000) n = n * 10 + *p - '0'; p++; }
    return n > 255 ? 255 : n;
}

/* CREATE name (field type width decimals, ...), also name type(width, decimals); CREATE name FROM table */
int form(char *file, struct field *f);  /* edit.c */
void create(void)
{
    char file[80], other[80], n[NAME + 1];
    struct field *f;
    int k = 0, m, paren, was = current;

    word("TABLE");
    skip();
    { char *q = file; while (*p && *p != ' ' && *p != '(' && q < file + 70) *q++ = *p++; *q = 0; if (q == file) wrong(E_SYNTAX, p); if (!strchr(file, '.')) strcpy(q, ".dbf"); }
    skip();
    if (word("FROM")) {
        filename(other, ".dbf"); end();
        closearea(current);             /* the new one goes there; it may be that table */
        opentable(other, AREAS, (struct sym *)0);
        select1(AREAS);
        f = newfields((int)here->count + 1);
        if (here->count > FIELDS || here->fields < 4) error(E_FIELDS);
        for (gotop(here); !here->eof; nextrecord(here)) {
            struct value v;
            for (m = 0; m < 4; m++) {
                getfield(here, m, &v);
                if (m < 2 ? v.t != 'C' : v.t != 'N') error(E_FIELDS);
                if (m == 0) { char *q = p; memcpy(other, v.u.s, v.len); other[v.len] = 0; p = other; if (!name(n)) error(E_FIELDS); p = q; f[k].name = symbol(n); }
                else if (m == 1) f[k].type = *v.u.s;
                else if (m == 2) f[k].len = integer(&v);
                else f[k].dec = integer(&v);
            }
            types(f + k, f[k].type, p);
            k++;
        }
        select1(was);
        closearea(AREAS);
    } else if (!*p) k = form(file, f = newfields(FIELDS));
    else {
        if (*p++ != '(') wrong(E_SYNTAX, p - 1);
        for (k = 0, m = 1; p[k]; k++) if (p[k] == ',') m++;     /* not more than that */
        f = newfields(m);
        for (k = 0; ; ) {
            if (!name(n)) wrong(E_FIELDS, p);
            f[k].name = symbol(n);
            for (m = 0; m < k; m++) if (f[m].name == f[k].name) wrong(E_FIELDS, p);
            if (!name(n)) wrong(E_FIELDS, p);
            skip();
            paren = *p == '(' && p++;
            f[k].len = readint(); f[k].dec = 0;
            skip(); if (paren && *p == ',') p++;
            f[k].dec = readint();
            skip(); if (paren && *p++ != ')') wrong(E_PAREN, p - 1);
            types(f + k, *n, p);
            if (++k > FIELDS) wrong(E_FIELDS, p);
            skip();
            if (*p != ',') break;
            p++;
        }
        if (*p++ != ')') wrong(E_PAREN, p - 1);
        end();
    }
    if (k < 0) return;
    if (!k) error(E_FIELDS);
    if (!mayreplace(file)) return;
    maketable(file, f, k, current);
}

/* ---------------------------------------------------------------- moving */
void gorecord(void)
{
    struct area *a = needed();
    i32 n;

    if (word("TOP")) { end(); gotop(a); }
    else if (word("BOTTOM")) { end(); gobottom(a); }
    else {
        run(expression()); end();
        if (!NUMERIC(sp)) error(E_NOTNUMERIC);
        truncate1(sp);
        n = sp->t == 'N' ? sp->u.l : 0L;
        if (n < 1 || n > a->count + (n == 1)) error(E_RANGE);
        go(a, n);
    }
}

void skipping(void)
{
    struct area *a = needed();
    i32 n = 1;

    skip();
    if (*p) { run(expression()); if (!NUMERIC(sp)) error(E_NOTNUMERIC); truncate1(sp); n = sp->t == 'N' ? sp->u.l : 0L; }
    end();
    skiprecords(a, n);
    place("Record No.");
}

void locate(void)
{
    struct area *a = needed();
    char *s;

    noclauses(); clauses();
    if (a->sought) { free(a->sought); a->sought = 0; }
    if (c.text) {
        if (!(s = malloc(c.end - c.text + 1))) error(E_MEMORY);
        memcpy(s, c.text, c.end - c.text); s[c.end - c.text] = 0;
        a->sought = s;
    }
    begin(ALL);
    a->found = 0;
    a->found = another();
    if (a->found) place("Record =");
    else if (set.talk && prompting) { outs("End of LOCATE scope"); newline(); }
}

void continue1(void)
{
    struct area *a = needed();
    char *was = p;

    end();
    if (!a->sought) error(E_NOTFOUND);
    noclauses();
    p = a->sought; c.whether = expression(); p = was;
    a->found = 0;
    a->bof = 0;
    if (!a->eof) { skiprecords(a, 1L); c.scope = REST; begin(REST); a->found = another(); }
    if (a->found) place("Record =");
    else if (set.talk && prompting) { outs("End of LOCATE scope"); newline(); }
}

/* ---------------------------------------------------------------- changing */
static void many(void) { if (c.scope != NOTHING && c.scope != RECORD) lockall(here); }
void replace(void)
{
    struct { struct area *a; int k, at; } *t, *q;
    char n[NAME + 1];
    int m = 0, k;
    i32 done = 0;
    struct area *a;

    needed();
    noclauses(); clauses();
    for (k = 0, m = 1; p[k]; k++) if (p[k] == ',') m++;
    t = (void *)room1(m * sizeof *t);
    for (m = 0; ; m++) {
        q = t + m;
        if (!name(n)) wrong(E_SYNTAX, p);
        a = here;
        if (*p == '-' && p[1] == '>') { a = aliased(symbol(n)); p += 2; if (!name(n)) wrong(E_SYNTAX, p); }
        q->a = a;
        q->k = fieldno(a, symbol(n));
        if (q->k < 0) wrong(E_FIELD, p);
        if (!word("WITH")) wrong(E_SYNTAX, p);
        q->at = expression();
        if (*p != ',') break;
        p++;
    }
    m++;
    clauses();
    begin(NOTHING); many();
    for (; another(); done++)
        for (k = 0; k < m; k++) {
            sp = base; forgetchars();
            putfield(t[k].a, t[k].k, run(t[k].at));
        }
    giveback();
    tell(done, " replaced");
}

/* the same without scope and conditions, from codes: a field and what it gets, n times */
void replace1(int at, int n)
{
    struct area *a = needed();
    int f, k, i;

    for (k = 0, i = at; k < n; k++) {   /* all of them must be there before one is changed */
        if (fieldno(a, SYMBOL(code + i)) < 0) error(E_FIELD);
        if (n > 1) for (i += 2; code[i] != K_END; ) i += length1(code + i);
        i++;
    }
    if (a->eof) return;
    busy = 1;
    for (k = 0; k < n; k++) {
        f = fieldno(a, SYMBOL(code + at));
        sp = base; forgetchars();
        putfield(a, f, run(at + 2));
        at = ended;
    }
    busy = 0;
}

/* DELETE, RECALL */
void mark1(int c1)
{
    i32 done = 0;

    needed();
    noclauses(); clauses();
    if (readonly(here->file)) error(E_READONLY);
    begin(NOTHING); many();
    while (another()) {
        load(here);
        if (here->eof) continue;
        mustown(here);
        if (*here->buf != c1) { *here->buf = c1; here->dirty = here->changed = 1; done++; }
        else if (c1 == '*') done++;
    }
    giveback();
    tell(done, c1 == '*' ? " deleted" : " recalled");
}

void pack(void)
{
    struct area *a = needed();
    i32 n, m = 0;
    byte was = set.deleted;

    end();
    alone(a);
    if (readonly(a->file)) error(E_READONLY);
    set.deleted = 0;
    for (n = 1; n <= a->count; n++) {
        go(a, n); load(a);
        if (*a->buf != '*' && ++m != n) { a->rec = m; a->place = a->head + (m - 1) * a->length; a->dirty = 1; keep(a); a->rec = n; a->place = a->head + (n - 1) * a->length; }
    }
    set.deleted = was;
    shorten(a, m);
    tell(m, " copied");
}

void zap(void)
{
    struct area *a = needed();

    end();
    alone(a);
    if (readonly(a->file)) error(E_READONLY);
    if (set.safety && terminal1 && prompting) { outs("Zap "); if (!asked(a->name)) return; }
    shorten(a, 0L);
}

/* ---------------------------------------------------------------- COUNT, SUM, AVERAGE */
static struct sym *names1[32];

static int to(void)                     /* TO a, b ...: how many */
{
    char n[NAME + 1];
    int k = 0;

    if (!word("TO")) return 0;
    do {
        if (*p == ',') p++;
        if (k == 32 || !name(n)) wrong(E_SYNTAX, p);
        names1[k++] = symbol(n);
        skip();
    } while (*p == ',');
    return k;
}

void count(void)
{
    i32 n = 0;
    int k;
    struct value v;

    needed();
    noclauses(); clauses(); k = to(); clauses();
    if (k > 1) error(E_SYNTAX);
    for (begin(ALL); another(); ) n++;
    if (k) { whole(&v, n); assign(names1[0], &v); }
    tell(n, "");
}

/* the words that a list may be followed by */
static int atclause(void)
{
    char *was = p;
    int k = oneof(scopes) >= 0 || word("TO") || word("OFF");

    p = was;
    return k;
}

void sum(int average)
{
    struct { int at, field; char *from; int n; struct value v; } *t;
    int m = 0, k, l = 0;
    i32 n = 0;
    struct value v;
    struct area *a = needed();
    char buf[140];

    noclauses(); clauses(); skip();
    if (*p && !atclause()) {
        for (k = 0, m = 1; p[k]; k++) if (p[k] == ',') m++;
        t = (void *)room1(m * sizeof *t);
        for (m = 0; ; m++) {
            skip(); t[m].from = p; t[m].at = expression(); t[m].n = p - t[m].from;
            if (*p != ',') break;
            p++;
        }
        m++;
    } else {                            /* all that are numbers */
        for (k = 0; k < a->fields; k++) if (a->f[k].type == 'N') m++;
        t = (void *)room1(m * sizeof *t + 1);
        for (k = m = 0; k < a->fields; k++) if (a->f[k].type == 'N') { t[m].at = -1; t[m].field = k; t[m].from = a->f[k].name->name; t[m++].n = strlen(a->f[k].name->name); }
    }
    clauses(); l = to(); clauses();
    if (l > m) wrong(E_SYNTAX, p);
    for (k = 0; k < m; k++) whole(&t[k].v, 0L);
    for (begin(ALL); another(); n++)
        for (k = 0; k < m; k++) {
            sp = base; forgetchars();
            if (t[k].at < 0) getfield(a, t[k].field, &v); else v = *run(t[k].at);
            if (!NUMERIC(&v)) error(E_NOTNUMERIC);
            add(&t[k].v, &v, 0);
        }
    if (average && n) for (k = 0; k < m; k++) { whole(&v, n); divide(&t[k].v, &v); }
    for (k = 0; k < l; k++) assign(names1[k], &t[k].v);
    tell(n, average ? " averaged" : " summed");
    if (!set.talk || !prompting) return;
    for (l = 0; l < 2; l++) {
        if (!l && !set.heading) continue;
        for (k = 0; k < m; k++) {
            int w = text(&t[k].v, buf);
            if (w < t[k].n) { memmove(buf + t[k].n - w, buf, w + 1); memset(buf, ' ', t[k].n - w); w = t[k].n; }
            if (!l) { memset(buf, ' ', w); memcpy(buf + w - t[k].n, t[k].from, t[k].n); }
            out(" ", 1); out(buf, w);
        }
        newline();
    }
}

/* ---------------------------------------------------------------- LIST, DISPLAY */
static void structure(int stop)
{
    struct area *a = needed();
    char buf[100];
    int k, lines = 3, d;

    if (whereto()) stop = 0;
    end();
    newline();
    sprintf(buf, "Structure for database: %.70s", a->name); outs(buf); newline();
    sprintf(buf, "Number of data records: %7ld", (long)a->count); outs(buf); newline();
    outs("Date of last update   : "); d = writedate(a->updated, buf); out(buf, d); newline();
    outs("Field  Field Name  Type       Width    Dec"); newline();
    for (k = 0; k < a->fields; k++) {
        struct field *f = a->f + k;
        if (stop && ++lines == 20) { outs("Press any key to continue..."); getkey(); newline(); lines = 0; }
        checkbreak();
        sprintf(buf, "%5d  %-10s  %-9s  %5d", k + 1, f->name->name,
            f->type == 'C' ? "Character" : f->type == 'N' ? "Numeric" : f->type == 'D' ? "Date" : f->type == 'L' ? "Logical" : "Memo", f->len);
        outs(buf);
        if (f->dec) { sprintf(buf, "    %3d", f->dec); outs(buf); }
        newline();
    }
    sprintf(buf, "** Total **                   %5d", a->length); outs(buf); newline();
}

void list(int one, int stop)            /* one: DISPLAY, without a scope the current record; stop: at each screenful */
{
    struct { int at, w; char *from; int n; byte right; } *t;
    struct area *a;
    int off, m, k, w, lines = 0, begun = 0;
    char buf[140], *was;
    struct value v;

    if (word("STRUCTURE")) { structure(stop); return; }
    a = needed();
    noclauses();
#define AROUND() do { clauses(); if (word("OFF")) off = 1; skip(); was = p; if (whereto()) stop = 0; clauses(); } while (p != was)
    off = 0;
    AROUND();
    if (*p && !atclause()) {
        for (k = 0, m = 1; p[k]; k++) if (p[k] == ',') m++;
        t = (void *)room1(m * sizeof *t);
        for (m = 0; ; m++) {
            skip(); t[m].from = p; t[m].at = expression(); t[m].n = p - t[m].from;
            while (t[m].n && t[m].from[t[m].n - 1] == ' ') t[m].n--;
            if (*p != ',') break;
            p++;
        }
        m++;
    } else {
        m = a->fields;
        t = (void *)room1(m * sizeof *t);
        for (k = 0; k < m; k++) { t[k].at = -1; t[k].from = a->f[k].name->name; t[k].n = strlen(t[k].from); }
    }
    AROUND();
    for (begin(one ? NOTHING : ALL); another(); ) {
        if (!begun) {                   /* the first one says how wide the columns are */
            begun = 1;
            newline();
            if (set.heading) outs(off ? "" : "Record# ");
            for (k = 0; k < m; k++) {
                sp = base; forgetchars();
                if (t[k].at < 0) getfield(a, k, &v); else v = *run(t[k].at);
                w = v.t == 'C' ? v.len : v.t == 'M' ? t[k].at < 0 ? 4 : set.memowidth : text(&v, buf);
                t[k].right = NUMERIC(&v);
                t[k].w = w > t[k].n ? w : t[k].n;
                if (!set.heading) continue;
                memset(buf, ' ', 100); out(" ", 1);
                if (t[k].right) out(buf, t[k].w - t[k].n);
                out(t[k].from, t[k].n);
                if (!t[k].right && k < m - 1) for (w = t[k].w - t[k].n; w > 0; w -= 100) out(buf, w > 100 ? 100 : w);
            }
            if (set.heading) newline();
        }
        if (stop && ++lines == 20) { outs("Press any key to continue..."); getkey(); newline(); lines = 1; }
        load(a);
        if (!off) { sprintf(buf, "%7ld ", (long)a->rec); outs(buf); }
        out(*a->buf == '*' ? "*" : " ", 1);
        for (k = 0; k < m; k++) {
            sp = base; forgetchars();
            if (k) out(" ", 1);
            if (t[k].at < 0) getfield(a, k, &v); else v = *run(t[k].at);
            if (t[k].at < 0 && a->f[k].type == 'N' && (blankfield(a, k) || a->buf[a->f[k].at] == '*')) {        /* as it is */
                for (w = a->f[k].len; w < t[k].w; w++) out(" ", 1);
                out(a->buf + a->f[k].at, a->f[k].len);
            } else if (v.t == 'C') { out(v.u.s, v.len); w = v.len; }
            else if (v.t == 'M' && t[k].at >= 0) { showmemo(&v); w = set.memowidth; }
            else {
                w = v.t == 'M' ? (strcpy(buf, "Memo"), 4) : text(&v, buf);
                if (t[k].right && w < t[k].w) { memmove(buf + t[k].w - w, buf, w); memset(buf, ' ', t[k].w - w); w = t[k].w; }
                out(buf, w);
            }
            if (k < m - 1) for (; w < t[k].w; w++) out(" ", 1);
        }
        restmemo();
        newline();
    }
}

/* ---------------------------------------------------------------- COPY, APPEND */
/* what the fields of from are in to: 255 for none; and whether they are just the same */
void copyfields(struct area *from, struct area *to, byte *map)
{
    int k, n;
    struct value v;

    load(from);
    for (k = 0; k < from->fields; k++) if (map[k] != 255) {
        struct field *f = from->f + k, *g = to->f + map[k];
        if (f->type != g->type) continue;
        if (f->type == 'M') { getfield(from, k, &v); putfield(to, map[k], &v); continue; }
        if (f->len == g->len && f->dec == g->dec) memcpy(to->buf + g->at, from->buf + f->at, f->len);
        else {
            for (n = 0; n < f->len && from->buf[f->at + n] == ' '; n++) ;
            if (n == f->len) continue;  /* what is blank stays blank */
            getfield(from, k, &v); putfield(to, map[k], &v);
        }
    }
}

/* a question on the screen: was it Y? */
int asked(char *q)
{
    int k;

    outs(q); outs("? (Y/N) ");
    k = getkey(); newline();
    return k == 'y' || k == 'Y';
}

/* the file must not be there, or the user says that it may go */
int mayreplace(char *file)
{
    if (!set.safety || !terminal1 || !prompting || !exists(file)) return 1;
    outs(file); return asked(" already exists, overwrite it");
}

void copy(void)
{
    char file[80];
    struct area *a = needed(), *b;
    byte *map = (byte *)room1(FIELDS), *which = (byte *)room1(FIELDS);
    int structure1, extended = 0, k, m, was = current, text1 = 0;
    struct field *f;
    i32 n = 0;

    noclauses();
    if ((structure1 = word("STRUCTURE")) != 0) extended = word("EXTENDED");
    else clauses();
    if (!word("TO")) wrong(E_SYNTAX, p);
    filename(file, "");
    if (!*file) wrong(E_SYNTAX, p);
    if (structure1 && !extended) extended = word("EXTENDED");
    if (!structure1) { text1 = textform(); clauses(); }
    m = a->fields;
    for (k = 0; k < m; k++) which[k] = k;
    if (word("FIELDS")) m = fieldlist(a, which);
    if (!structure1) { clauses(); if (textform()) text1 = 1; clauses(); }
    end();
    after(file, text1 ? ".txt" : ".dbf");
    if (!mayreplace(file)) return;
    if (text1) { tell(copytext(file, which, m), " copied"); return; }
    if (extended) {
        static char *names2[] = { "FIELD_NAME", "FIELD_TYPE", "FIELD_LEN", "FIELD_DEC" };
        f = newfields(4);
        for (k = 0; k < 4; k++) { f[k].name = symbol(names2[k]); f[k].type = k < 2 ? 'C' : 'N'; f[k].len = k ? k > 1 ? 3 : 1 : 10; f[k].dec = 0; }
        maketable(file, f, 4, AREAS);
        b = areas[AREAS];
        for (k = 0; k < m; k++) {
            struct value v;
            struct field *g = a->f + which[k];
            appendblank(b);
            v.t = 'C'; v.u.s = g->name->name; v.len = strlen(v.u.s); putfield(b, 0, &v);
            v.u.s = (char *)&g->type; v.len = 1; putfield(b, 1, &v);
            whole(&v, (i32)g->len); putfield(b, 2, &v);
            whole(&v, (i32)g->dec); putfield(b, 3, &v);
        }
    } else {
        f = newfields(m);
        for (k = 0; k < a->fields; k++) map[k] = 255;
        for (k = 0; k < m; k++) { f[k] = a->f[which[k]]; map[which[k]] = k; }
        maketable(file, f, m, AREAS);
        b = areas[AREAS];
        if (!structure1) for (begin(ALL); another(); n++) {
            appendblank(b);
            copyfields(a, b, map);
            *b->buf = *a->buf; b->dirty = 1;
        }
    }
    select1(was);
    closearea(AREAS);
    if (!structure1) tell(n, " copied");
}

void editing(int how);                  /* edit.c */
void append(void)
{
    char file[80];
    struct area *a = needed();
    byte *map;
    int k, was = current;
    i32 n = 0;

    if (word("BLANK")) { end(); neterr = 0; soft = 1; appendblank(a); soft = 0; return; }
    skip(); if (!*p) { editing(1); return; }
    if (!word("FROM")) wrong(E_PHRASE, p);
    filename(file, "");
    noclauses(); k = textform(); clauses(); if (textform()) k = 1;
    clauses(); end();
    after(file, k ? ".txt" : ".dbf");
    if (readonly(a->file)) error(E_READONLY);
    if (k) { lockall(a); n = appendtext(file); giveback(); tell(n, " added"); return; }
    opentable(file, AREAS, (struct sym *)0);
    lockall(a);
    select1(AREAS);
    map = (byte *)room1(FIELDS);
    for (k = 0; k < here->fields; k++) map[k] = fieldno(a, here->f[k].name);
    for (begin(ALL); another(); n++) { appendblank(a); copyfields(here, a, map); *a->buf = *here->buf; a->dirty = 1; }
    giveback();
    select1(was);
    closearea(AREAS);
    tell(n, " added");
}

/* after an error the other table of COPY and APPEND is still there */
void screentidy(void);
void tidy(int was)
{
    screentidy(); usual(1);
    busy = 0; soft = 0; openas = 0;
    giveback();
    sortdone();
    if (areas[AREAS] && areas[AREAS]->held) return;
    if (current == AREAS) select1(was);
    if (areas[AREAS]) closearea(AREAS);
}
