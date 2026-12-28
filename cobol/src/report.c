/* REPORT SECTION, INITIATE, GENERATE, TERMINATE. What is written of a report: tables for ../lib/report.c, and functions: one that puts the fields
 * of a line where they belong, and up to five for its controls and sums.
 * A report and its groups are items of type F_REPORT, so that names OF them can be found: desc: the number of the report's data. Of a report:
 * size: its only DETAIL, or 0; value: 1 if GENERATE can name it; odo: the number of the list of its uses. Of a group: size: its number, digits: its type; value: the section that USE names */
#include "cob.h"

/* as in ../lib/report.h */
enum { G_RH = 1, G_PH, G_CH, G_DE, G_CF, G_PF, G_RF };
enum { N_NONE, N_LINE, N_PLUS, N_PAGE };

#define REPORTS 12
static struct { unsigned name; uchar file; int item; } reports[REPORTS];        /* those that FD names */
static int nreports = 0;

/* All of the section is kept (by temp) until its end, as names can come later */
struct term { struct term *next; struct opnd *o; unsigned name; int item; };    /* o, or a name for later */
struct field {
    struct field *next;
    int pic, line;                      /* pic: an item, its at is the column */
    uchar gi;
    struct opnd *lit;                   /* one of these: a literal, a field, a sum */
    struct term *from;
    struct sum *sum;
};
struct aline { struct aline *next; int n, f, line; uchar fixed; struct field *fields; };
struct sum {
    struct sum *next;
    struct group *g;
    int item, line;
    int reset;                          /* the level that makes it 0 */
    struct clause { struct clause *next; struct term *terms, *upon; } *clauses;
};
struct group {
    struct group *next;
    int item, line, nlines;
    uchar type, level, ng, page;
    int nextn;
    struct aline *lines;
};
static struct rd {
    struct rd *next;
    int item, file, line, counter;      /* counter: the item LINE-COUNTER; PAGE-COUNTER is the next one */
    unsigned code; int ncode;
    int v[5];                           /* PAGE LIMIT, HEADING, FIRST DETAIL, LAST DETAIL, FOOTING */
    uchar paged, final;
    int ncontrols, ngroups;
    struct term *controls;
    struct group *groups;
    struct sum *sums;
} *rds, *r;                             /* all; the one that we are in */
static struct group *g;
static struct aline *l;
static int linelevel, groupdone;

#define NEW(s) ((struct s *)temp(sizeof(struct s)))

void newreports(void) { usebegins(); nreports = 0; rds = r = 0; g = 0; l = 0; }

int hasreport(int k)
{
    int j;

    for (j = 0; j < nreports; j++) if (reports[j].file == k) return 1;
    return 0;
}

void reportof(int k)
{
    have(W_IS); have(W_ARE);
    if (tok != T_NAME) error("the name of the report is missing", tbuf);
    while (tok == T_NAME && !is("LABEL") && !is("BLOCK") && !is("RECORDING") && !is("LINAGE")) {
        if (nreports == REPORTS) fatal("there are too many reports", 0);
        reports[nreports].name = keep(tbuf, tlen); reports[nreports].file = k; reports[nreports++].item = 0;
        next();
    }
}

/* ---- RD */
static void checkgroup(void);

static struct term *term(int now)       /* a field: one with a subscript must be known, others can come */
{
    struct term *t = NEW(term);
    int k;

    if (tok != T_NAME) error("the name of a field is missing", tbuf);
    t->name = latername();
    if (now || tok == '(') { k = laterfind(t->name); t->o = named(k); t->item = k; }
    return t;
}

static int rdword(void)
{
    static char *w[] = { "PAGE", "HEADING", "FOOTING", "LAST", "CODE", "CONTROL", "CONTROLS" };
    int k;

    if (tok == T_NAME) for (k = 0; k < 7; k++) if (strcmp(tbuf, w[k]) == 0) return 1;
    return 0;
}

void rd(void)
{
    static char *names[] = { "HEADING", "FIRST DETAIL", "LAST DETAIL", "FOOTING" };
    struct rd *q;
    struct term *t, **last;
    char s[256], n[62];
    int j, k, most;
    uchar set[5];
    struct item *i;

    checkgroup();
    g = 0; l = 0;
    k = line;
    next();
    if (tok != T_NAME) error("the name of the report is missing", tbuf);
    for (j = 0; j < nreports; j++) { fetch(reports[j].name, s); if (strcmp(s, tbuf) == 0) break; }
    q = NEW(rd);
    q->line = k;
    if (j == nreports) { warn("no FD has a REPORT of this name", tbuf); if (!j) { reports[0].name = keep(tbuf, tlen); nreports = 1; } j--; }        /* (some place, so that there are no other errors) */
    else if (reports[j].item) warn("there is an RD for this report already", tbuf);
    q->file = reports[j].file;
    q->next = rds; rds = r = q;
    reports[j].item = q->item = additem(reports[j].name, 0);
    i = item(q->item);
    i->type = F_REPORT; i->flags = REDEF; i->level = 1; i->desc = ++things; i->odo = ++things;
    for (k = 0; k < 2; k++) {
        strcpy(s, k ? "PAGE-COUNTER" : "LINE-COUNTER");
        j = additem(keep(s, 12), q->item);
        if (!k) q->counter = j;
        i = item(j);
        i->type = F_COMP5; i->size = 2; i->digits = 5; i->level = 5; i->at = newplace(2);
    }
    next();
    memset(set, 0, 5);
    while (tok != '.') {
        strcpy(n, tbuf);
        if (maybe("CODE")) {
            maybe("IS");  have(W_IS);
            if (tok != T_STR || !tlen) error("CODE needs a literal", tbuf);
            q->code = keep(tbuf, tlen); q->ncode = tlen;
            next();
        } else if (maybe("CONTROL") || maybe("CONTROLS")) {
            have(W_IS); have(W_ARE);
            if (maybe("FINAL")) q->final = 1;
            for (last = &q->controls; tok == T_NAME && !rdword(); last = &t->next) {
                t = term(1);
                for (k = 0, *last = t, t = q->controls; t->next; t = t->next) if (t->item == (*last)->item) k = 1;
                if (k) { *last = 0; error("this is a control already", 0); }
                if (t->o->dyn) { *last = 0; error("this cannot be a control", 0); }
                q->ncontrols++;
            }
            if (!q->ncontrols && !q->final) error("the name of a field is missing", tbuf);
        } else {
            if (maybe("PAGE")) { maybe("LIMIT"); maybe("LIMITS"); have(W_IS); have(W_ARE); k = 0; q->paged = 1; }
            else if (maybe("HEADING")) k = 1;
            else if (have(W_FIRST)) k = 2;
            else if (maybe("LAST")) k = 3;
            else if (maybe("FOOTING")) k = 4;
            else error("a period is missing, or this clause is not known", tbuf);
            if (k == 2 || k == 3) { if (!maybe("DETAIL")) maybe("DE"); }
            have(W_IS);
            q->v[k] = integer(); set[k] = 1;
            if (!k) { have(W_LINE); maybe("LINES"); }
            if (!q->v[k] || (!k && q->v[k] > 999)) error("this cannot be the number of a line", n);
        }
    }
    if (!q->paged) {
        if (set[1] | set[2] | set[3] | set[4]) error("this needs PAGE LIMIT", 0);
        q->v[1] = q->v[2] = 1; q->v[3] = q->v[4] = 32767;
        want('.', "a period is missing");
        return;
    }
    for (k = most = 1; k < 5; k++) if (set[k]) {
        if (q->v[k] < most) error("this is less than what must be before it", names[k - 1]);
        if (q->v[k] > q->v[0]) error("this is more than PAGE LIMIT", names[k - 1]);
        most = q->v[k];
    }
    if (!set[1]) q->v[1] = 1;
    if (!set[2]) q->v[2] = q->v[1];
    if (!set[3]) q->v[3] = set[4] ? q->v[4] : q->v[0];
    if (!set[4]) q->v[4] = set[3] ? q->v[3] : q->v[0];
    want('.', "a period is missing");
}

/* ---- groups */
static char *gnames[] = { "", "REPORT HEADING", "PAGE HEADING", "CONTROL HEADING", "DETAIL", "CONTROL FOOTING", "PAGE FOOTING", "REPORT FOOTING" };

/* the group is complete: is everything where it can be? */
static void checkgroup(void)
{
    struct aline *q;
    int at = 0, low, high, height = 0, own;

    if (!g || groupdone) return;
    groupdone = 1;
    errorline = g->line;
    low = r->v[2]; high = r->v[3];
    own = g->ng == N_PAGE || g->page;
    switch (g->type) {
    case G_RH: low = r->v[1]; high = own ? r->v[0] : r->v[2] - 1; break;
    case G_PH: low = r->v[1]; high = r->v[2] - 1; break;
    case G_CF: high = r->v[4]; break;
    case G_PF: low = r->v[4] + 1; high = r->v[0]; break;
    case G_RF: low = own ? r->v[1] : r->v[4] + 1; high = r->v[0]; break;
    }
    if (r->paged) for (q = g->lines; q; q = q->next) {
        if (q->fixed) { height = at && height ? height + q->n - at : 1; at = q->n; } else { height += height ? q->n : 1; if (at) at += q->n; }
        if ((at && (at < low || at > high)) || height > high - low + 1) { errorline = q->line; warn("this line cannot be there on the page", gnames[g->type]); break; }
    }
    errorline = 0;
}

static int number3(int *plus)           /* [NUMBER] [IS] [PLUS | +] n */
{
    int n;

    maybe("NUMBER"); maybe("NUMBERS"); have(W_IS); have(W_ARE);
    *plus = tok == '+' || is("PLUS");
    if (*plus) next();
    n = integer();
    if (!n) error("this must be more than 0", 0);
    return n;
}

static int control(void)                /* the level of the one that is here */
{
    struct term *t;
    int k, n = 1;

    if (maybe("FINAL")) { if (!r->final) error("CONTROL of the RD has no FINAL", 0); return 0; }
    if (tok != T_NAME) error("the name of a control is missing", tbuf);
    k = finditem();
    for (t = r->controls; t; t = t->next, n++) if (t->item == k) return n;
    error("this is no control of the report", 0);
    return 0;
}

static void typeof1(void)
{
    static struct { char *name; uchar type; } types[] = { { "RH", G_RH }, { "PH", G_PH }, { "CH", G_CH }, { "DE", G_DE }, { "DETAIL", G_DE }, { "CF", G_CF }, { "PF", G_PF }, { "RF", G_RF } };
    int k, t = 0;
    struct group *q;

    have(W_IS);
    for (k = 0; k < 8; k++) if (maybe(types[k].name)) t = types[k].type;
    if (!t) {
        if (have(W_REPORT)) t = G_RH; else if (maybe("PAGE")) t = G_PH; else if (maybe("CONTROL")) t = G_CH; else error("this TYPE is not known", tbuf);
        if (maybe("FOOTING")) t = t == G_RH ? G_RF : t == G_PH ? G_PF : G_CF;
        else if (!maybe("HEADING")) error("HEADING or FOOTING is missing", tbuf);
    }
    if (g->type) error("there is a TYPE already", 0);
    if (t == G_CH || t == G_CF) {
        have(W_FOR);
        g->level = control();
    }
    if (!r->paged && (t == G_PH || t == G_PF)) error("this needs PAGE LIMIT", gnames[t]);
    for (q = r->groups; q; q = q->next) if (q->type == t && q->level == g->level && t != G_DE) error("there is such a group already", gnames[t]);
    g->type = t;
    item(g->item)->digits = t;
}

static int entryword(void)
{
    static char *w[] = { "TYPE", "SOURCE", "SUM", "RESET", "GROUP", "COL", "COLUMNS", "COLS" };
    int k;

    if (tok == T_NAME) for (k = 0; k < 8; k++) if (strcmp(tbuf, w[k]) == 0) return 1;
    return 0;
}

static struct term *terms(int upon)
{
    struct term *first = 0, **last = &first;

    do { *last = term(0); if (upon && (*last)->o) error("the name of a DETAIL is missing", 0); last = &(*last)->next; } while (tok == T_NAME && !entryword());
    return first;
}

static void addline(int n, int fixed, int page)
{
    struct aline *q, **last;

    for (last = &g->lines; *last; last = &(*last)->next) ;
    if (page) {
        if (g->lines) error("NEXT PAGE can only be in the first LINE", 0);
        g->page = 1;
    }
    if (fixed) {
        if (!r->paged) error("the number of a line needs PAGE LIMIT", 0);
        for (q = g->lines; q; q = q->next) if (!q->fixed || q->n >= n) error("this LINE cannot be behind the one before it", 0);
    }
    q = NEW(aline);
    q->n = n; q->fixed = fixed; q->line = line;
    *last = l = q;
    g->nlines++;
}

/* the entries that the next one is in: their names can stand behind OF */
static struct inside { int level, item; } inside[49];
static int ninside;

void reportentry(void)
{
    int level, n, plus, haspic = 0, col = 0, colplus = 0, flags = 0, k, lineno = line, isline = 0;
    unsigned name = 0, value = 0;
    struct field *f, **last;
    struct item *i;
    struct sum *s, **lasts;
    struct clause *c, **lastc;
    struct term *from = 0;
    uchar gi = 0;

    if (!r) error("RD is missing", 0);
    level = atoi(tbuf);
    if (level < 1 || level > 49 || strchr(tbuf, '.')) error("this is no level", tbuf);
    if (level != 1 && !g) error("a group of a report begins with 01", 0);
    next();
    if (tok == T_NAME && !entryword()) { name = keep(tbuf, tlen); next(); } else have(W_FILLER);
    if (level == 1) {
        struct group *q, **lastg;

        checkgroup();
        q = NEW(group);
        for (lastg = &r->groups; *lastg; lastg = &(*lastg)->next) ;
        *lastg = g = q;
        groupdone = 0; ninside = 0;
        l = 0; linelevel = 0;
        g->line = lineno;
        g->item = additem(name, r->item);
        i = item(g->item);
        i->type = F_REPORT; i->level = 1; i->desc = item(r->item)->desc; i->size = ++r->ngroups;
    } else if (linelevel >= level) linelevel = 0;
    while (ninside && inside[ninside - 1].level >= level) ninside--;
    s = 0; c = 0;
    k = newitem();                              /* what is printed */
    item(k)->flags = REDEF;
    while (tok != '.') {
        if (tok == W_COLUMN || is("COL") || is("COLS") || is("COLUMNS")) { next(); col = number3(&colplus); continue; }
        if (maybe("TYPE")) { if (level != 1) error("TYPE belongs to level 01", 0); typeof1(); continue; }
        if (maybe("SOURCE")) { have(W_IS); from = term(0); continue; }
        if (maybe("SUM")) {
            if (g->type != G_CF) error("SUM belongs to a CONTROL FOOTING", 0);
            if (!s) { s = NEW(sum); s->g = g; s->line = lineno; s->reset = g->level; }
            c = NEW(clause);
            c->terms = terms(0);
            if (tok == W_UPON) { next(); c->upon = terms(1); }
            for (lastc = &s->clauses; *lastc; lastc = &(*lastc)->next) ;
            *lastc = c;
            continue;
        }
        if (maybe("RESET")) {
            have(W_ON);
            if (!s) error("RESET belongs to SUM", 0);
            n = control();
            if (n > g->level) error("RESET needs a control above this one", 0);
            s->reset = n;
            continue;
        }
        if (maybe("GROUP")) {
            if (!maybe("INDICATE")) error("INDICATE is missing", tbuf);
            if (g->type != G_DE) error("GROUP INDICATE belongs to a DETAIL", 0);
            gi = 1;
            continue;
        }
        switch (tok) {
        case W_LINE:
            next();
            if (linelevel && level > linelevel) error("a line cannot be in another one", 0);
            maybe("NUMBER"); have(W_IS); have(W_ON);
            linelevel = level; isline = 1;
            n = plus = 1;
            if (tok != W_NEXT) n = number3(&plus);
            have(W_ON);
            if (!have(W_NEXT)) { addline(n, !plus, 0); continue; }
            if (maybe("PAGE")) { addline(n, !plus, 1); continue; }
            addline(n, !plus, 0);
            goto nextgroup;
        case W_NEXT:
            next();
        nextgroup:
            if (!maybe("GROUP")) error("GROUP is missing", tbuf);
            if (level != 1) error("NEXT GROUP belongs to level 01", 0);
            have(W_IS);
            if (tok == W_NEXT) { next(); if (!maybe("PAGE")) error("PAGE is missing", tbuf); g->ng = N_PAGE; }
            else { g->nextn = number3(&plus); g->ng = plus ? N_PLUS : N_LINE; }
            if (!r->paged && g->ng != N_PLUS) error("this needs PAGE LIMIT", "NEXT GROUP");
            continue;
        case W_PIC: case W_PICTURE:
            picword();
            if (tok != T_STR || !tlen) error("a picture is missing", 0);
            picture(item(k), 0);
            haspic = 1;
            next();
            continue;
        case W_VALUE: next(); have(W_IS); value = valueof(); continue;
        case W_JUST: case W_JUSTIFIED: next(); have(W_RIGHT); flags |= JUST; continue;
        case W_BLANK: next(); have(W_WHEN); if (!have(W_ZERO) && !have(W_ZEROS)) want(W_ZEROES, "ZERO is missing"); flags |= BLANKZERO; continue;
        case W_SIGN: case W_LEADING: case W_TRAILING:
            if (have(W_SIGN)) have(W_IS);
            if (have(W_LEADING)) flags |= LEADING; else want(W_TRAILING, "LEADING or TRAILING is missing");
            want(W_SEPARATE, "SIGN needs SEPARATE here"); have(W_CHARACTERS); maybe("CHARACTER");
            flags |= SEPARATE;
            continue;
        case W_USAGE: next(); have(W_IS); want(W_DISPLAY, "in a report only USAGE DISPLAY can be"); continue;
        case W_DISPLAY: next(); continue;
        }
        error("a period is missing, or this clause is not known", tbuf);
    }
    if (level == 1 && !g->type) error("TYPE is missing", 0);
    if (level == 1 || isline) {
        if (g->page && (g->type < G_CH || g->type == G_PF)) error("this group cannot have NEXT PAGE", 0);
        if (g->type == G_PF && g->lines && !g->lines->fixed) error("PAGE FOOTING needs the number of its first line", 0);
    }
    if (level == 1 && g->ng && (g->type == G_PH || g->type == G_RF || (g->type == G_PF && g->ng == N_PAGE))) error("this group cannot have such a NEXT GROUP", 0);
    if (!from && !value && !s) {
        if (haspic || col) error("SOURCE, SUM or VALUE is missing", 0);
        nitems--;                               /* (k is not needed) */
        if (name && level != 1) {
            k = additem(name, ninside ? inside[ninside - 1].item : g->item);
            i = item(k);
            i->type = F_REPORT; i->level = 5; i->desc = item(g->item)->desc;
            inside[ninside].level = level; inside[ninside++].item = k;
        }
        next();
        return;
    }
    if ((from != 0) + (value != 0) + (s != 0) > 1) error("one of SOURCE, SUM and VALUE is enough", 0);
    f = NEW(field);
    f->line = lineno; f->gi = gi; f->from = from; f->sum = s; f->pic = k;
    i = item(k);
    if (value) {
        f->lit = kept(value);
        if (!haspic) {
            if (f->lit->kind != K_STR && f->lit->kind != K_ALL) error("a picture is missing", 0);
            i->type = F_ALNUM; i->size = f->lit->size;
        }
    } else if (!haspic) error("a picture is missing", 0);
    if (s) {
        if (i->type < F_NED) error("SUM needs the picture of a number", 0);
        s->item = additem(name, ninside ? inside[ninside - 1].item : g->item);
        i = item(s->item);
        i->level = 5; i->type = F_PACK; i->flags = SIGNED; i->digits = item(k)->digits; i->scale = item(k)->scale;
        i->size = i->digits / 2 + 1;
        i->at = newplace(i->size);
        for (lasts = &r->sums; *lasts; lasts = &(*lasts)->next) continue;
        *lasts = s;
        i = item(k);
    }
    i->flags |= flags;
    aspicture(i);
    if (f->lit && f->lit->kind == K_STR && haspic) {
        if (f->lit->size > i->size) error("this VALUE is longer than its item", 0);
        if (i->type == F_NED || i->type == F_ANED) i->type = F_ALNUM;   /* as it is */
    }
    if (col) {
        if (!l) error("LINE is missing", 0);
        n = 1;                                  /* the first column that is still free */
        for (last = &l->fields; *last; last = &(*last)->next) n = item((*last)->pic)->at + item((*last)->pic)->size;
        if (colplus) col += n - 1;
        if (col < n) error("this COLUMN is not behind the field before it", 0);
        if (col + i->size > 256) error("this line is too long", 0);
        i->at = col;
        *last = f;
    } else if (value) error("COLUMN is missing", 0);
    next();
}

/* ---- the end: now all names are known */
static int done, skip;                  /* what is to be found out has a number: an error goes on with the next one */

static struct opnd *find(struct term *t)
{
    static int j;

    if (!t->o) {
        char s[256];

        fetch(t->name, s);
        t->item = 0;
        for (j = 0; j < 2; j++) if (strcmp(s, j ? "PAGE-COUNTER" : "LINE-COUNTER") == 0) t->item = r->counter + j;
        if (!t->item) t->item = laterfind(t->name);
        t->o = named(t->item);
    }
    return t->o;
}

static struct sum *counter(int k)       /* the sum whose item this is */
{
    struct sum *s;

    for (s = r->sums; s; s = s->next) if (s->item == k) return s;
    return 0;
}

static int due(int ln) { errorline = ln; return done++ >= skip; }

static void findall(void)
{
    static struct group *q;
    static struct aline *a;
    static struct field *f;
    static struct sum *s, *t;
    static struct clause *c;
    static struct term *u;

    done = 0;
    for (r = rds; r; r = r->next) {
        for (q = r->groups; q; q = q->next) for (a = q->lines; a; a = a->next) for (f = a->fields; f; f = f->next) if (f->from && due(f->line)) find(f->from);
        for (s = r->sums; s; s = s->next) for (c = s->clauses; c; c = c->next) {
            for (u = c->terms; u; u = u->next) if (due(s->line)) {
                if (!NUMBER(find(u))) error("SUM needs a number", 0);
                t = u->o->nsub ? 0 : counter(u->item);
                if (t && c->upon) error("SUM of another SUM has no UPON", 0);
                if (t && t->g != s->g && t->g->level <= s->g->level) error("SUM can only take a SUM of a lower level", 0);
            }
            for (u = c->upon; u; u = u->next) if (due(s->line)) {
                u->item = laterfind(u->name);
                if (item(u->item)->type != F_REPORT || item(u->item)->digits != G_DE || item(u->item)->parent != r->item) error("UPON needs a DETAIL of this report", 0);
            }
        }
    }
}

static int begin(char *name) { beginproc(++things, name); return things; }
static void end(void) { op0(O_retf); endproc(); }

static struct opnd *place(int k) { return itemopnd(k); }

static void which(void) { opg(O_ldg, extvar("cb_rwhich"), 0); }

static void linefunction(struct aline *a, unsigned at)
{
    struct field *f;
    unsigned mark;
    int frame, no;

    if (!a->fields) return;
    a->f = begin("line");
    for (f = a->fields; f; f = f->next) {
        errorline = f->line;
        mark = used; frame = localsave();
        no = 0;
        item(f->pic)->at += at - 1;
        if (f->gi) { no = newlabel(); opg(O_ldg, extvar("cb_rgi"), 0); jump(O_jf, no); }
        move(place(f->pic), f->lit ? f->lit : f->sum ? place(f->sum->item) : f->from->o);
        if (no) label(no);
        used = mark; localend(frame);
    }
    end();
}

static void add(struct sum *to, struct term *t) { unsigned mark = used; int frame = localsave(); addto(place(to->item), t->o, 0, 0); used = mark; localend(frame); }

/* the names of the functions: 0 where there is nothing to do */
static int sense, keeps, adds, rolls, resets;

static void functions(void)
{
    struct sum *s, *t;
    struct clause *c;
    struct term *u, *p;
    struct group *q;
    int n, no, yes, k, some, prior[100];
    unsigned mark;

    sense = keeps = adds = rolls = resets = 0;
    if (r->ncontrols > 100) fatal("there are too many controls", 0);
    for (n = 0, u = r->controls; u; u = u->next, n++) {        /* what each was before */
        struct item *i;

        prior[n] = k = newitem();
        i = item(k);
        *i = *item(u->item);
        i->link = i->parent = i->odo = i->base = 0; i->name = i->occurs = i->value = 0; i->level = 5;
        i->flags |= REDEF; i->at = newplace(i->size);
    }
    if (r->ncontrols) {
        sense = begin("sense");
        for (n = 0, u = r->controls; u; u = u->next, n++) {
            mark = used; k = localsave();
            no = newlabel();
            branch(relation(leaf(place(u->item)), R_EQ, leaf(place(prior[n]))), no, 1);
            op1(O_con, n + 1); op0(O_retf);
            label(no);
            used = mark; localend(k);
        }
        op1(O_con, 0);
        end();
        keeps = begin("keep");                  /* 1: exchanges them, 0: they are what they are now */
        no = newlabel();
        which(); jump(O_jf, no);
        for (n = 0, u = r->controls; u; u = u->next, n++) { mark = used; op1(O_con, item(u->item)->size); address(place(prior[n])); address(place(u->item)); call("cb_swap", 3, 0); used = mark; }
        op0(O_retf);
        label(no);
        for (n = 0, u = r->controls; u; u = u->next, n++) { mark = used; address(place(prior[n])); address(place(u->item)); op1(O_mov, item(u->item)->size); used = mark; }
        end();
    }
    if (!r->sums) return;
    adds = begin("add");                        /* the fields of a GENERATE for this DETAIL */
    for (s = r->sums; s; s = s->next) for (c = s->clauses; c; c = c->next) {
        no = 0;
        for (some = 0, u = c->upon; u; u = u->next) for (p = u->next; p; p = p->next) some |= p->item == u->item;
        if (some) {                             /* one is there twice, and is added twice */
            for (p = c->upon; p; p = p->next) {
                no = newlabel(); yes = newlabel();
                which(); op1(O_con, item(p->item)->size); op0(O_eq); jump(O_jt, yes); jump(O_jmp, no);
                label(yes);
                for (u = c->terms; u; u = u->next) if (u->o->nsub || !counter(u->item)) add(s, u);
                label(no);
            }
            continue;
        }
        if (c->upon) {
            no = newlabel(); yes = newlabel();
            for (u = c->upon; u; u = u->next) { which(); op1(O_con, item(u->item)->size); op0(O_eq); jump(O_jt, yes); }
            jump(O_jmp, no);
            label(yes);
        }
        for (u = c->terms; u; u = u->next) if (u->o->nsub || !counter(u->item)) add(s, u);
        if (no) label(no);
    }
    end();
    for (some = 0, s = r->sums; s; s = s->next) for (c = s->clauses; c; c = c->next) for (u = c->terms; u; u = u->next) if (!u->o->nsub && counter(u->item)) some = 1;
    if (some) {                                 /* sums of sums, when the footing of this level comes */
        rolls = begin("roll");
        for (q = r->groups; q; q = q->next) if (q->type == G_CF) {
            no = newlabel();
            which(); op1(O_con, q->level); op0(O_eq); jump(O_jf, no);
            for (s = r->sums; s; s = s->next) if (s->g == q) for (c = s->clauses; c; c = c->next) for (u = c->terms; u; u = u->next) {
                t = u->o->nsub ? 0 : counter(u->item);
                if (t && t->g == q) add(s, u);
            }
            for (t = r->sums; t; t = t->next) if (t->g == q) for (s = r->sums; s; s = s->next) if (s->g != q) for (c = s->clauses; c; c = c->next)
                for (p = c->terms; p; p = p->next) if (!p->o->nsub && p->item == t->item) add(s, p);
            op0(O_retf);
            label(no);
        }
        end();
    }
    resets = begin("reset");
    for (s = r->sums; s; s = s->next) {
        no = newlabel(); mark = used;
        which(); op1(O_con, s->reset); op0(O_eq); jump(O_jf, no);
        move(place(s->item), number(0L));
        label(no);
        used = mark;
    }
    end();
}

/* the longest line */
static unsigned width(void)
{
    struct group *q;
    struct aline *a;
    struct field *f;
    unsigned most = 1, n;

    for (q = r->groups; q; q = q->next) for (a = q->lines; a; a = a->next) for (f = a->fields; f; f = f->next) {
        n = item(f->pic)->at + item(f->pic)->size - 1;
        if (n > most) most = n;
    }
    return most + r->ncode;
}

static void tables(void)
{
    struct item *i = item(r->item);
    struct group *q;
    struct aline *a;
    int lists, n, details = 0;
    unsigned code = 0, sum;
    char s[256];

    for (q = r->groups; q; q = q->next) for (a = q->lines; a; a = a->next) linefunction(a, item(files[r->file].first)->at + r->ncode);
    functions();
    lists = things + 1;
    for (q = r->groups; q; q = q->next) {
        begindata(++things);
        for (a = q->lines; a; a = a->next) { datafunction(a->f); dataword(a->n); databyte(a->fixed); databyte(0); }
        enddata();
        if (q->type == G_DE) { details++; i->size = item(q->item)->size; }
    }
    if (details != 1) i->size = 0;
    i->value = details > 1 ? 2 : r->ncontrols || r->final;      /* what GENERATE report asks for: 1 */
    begindata(++things);
    for (n = lists, q = r->groups; q; q = q->next, n++) {
        for (sum = 0, a = q->lines; a; a = a->next) sum += a->n;
        databyte(q->type); databyte(q->level); databyte(q->ng); databyte(q->page);
        dataword(q->nextn); dataword(sum);
        dataword(q->nlines); dataaddress(n, 0);
        dataword(0);
    }
    enddata();
    n = things;
    if (r->ncode) { fetch(r->code, s); code = textdata(s, r->ncode); }
    begindata(i->desc);
    dataaddress(files[r->file].thing, 0);
    dataaddress(storage, item(r->counter)->at);
    if (code) datablock(code); else dataword(0);
    dataword(r->ncode);
    for (details = 0; details < 5; details++) dataword(r->v[details]);
    dataaddress(n, 0); dataword(r->ngroups);
    dataword(r->ncontrols); dataword(r->final);
    datafunction(sense); datafunction(keeps); datafunction(adds); datafunction(rolls); datafunction(resets);
    dataaddress(i->odo, 0);
    for (n = 0; n < 6; n++) dataword(0);
    enddata();
}

void endreports(void)
{
    static int j;
    struct group *q;
    unsigned w;
    struct afile *f;
    struct rd *o;
    char s[256];

    if (!nreports) return;
    checkgroup();
    for (j = 0; j < nreports; j++) if (!reports[j].item) { errorline = files[reports[j].file].line; fetch(reports[j].name, s); warn("this report has no RD", s); reports[j].item = -1; }
    for (r = rds; r; r = r->next) {
        for (q = r->groups; q && (q->type < G_CH || q->type > G_CF); q = q->next) ;
        errorline = r->line;
        if (!q) warn("this report has no DETAIL, and no group for a control", 0);
        for (o = r->next; o; o = o->next) if (o->file == r->file && !o->ncode != !r->ncode) { warn("all reports of a file have a CODE, or none", 0); break; }
    }
    skip = 0;
    if (setjmp(again)) skip = done;
    findall();
    errorline = 0;
    if (errors) return;
    if (setjmp(again)) return;
    localend(0);
    for (r = rds; r; r = r->next) {
        f = files + r->file;
        w = width();
        errorline = r->line;
        if (f->flags & FIXED) { if (w > f->size) error("a line of the report is longer than RECORD says", 0); }
        else if (w > f->size) f->size = w;
    }
    errorline = 0;
    for (j = 1; j <= nfiles; j++) if (hasreport(j)) { files[j].at = item(files[j].first)->at = newplace(files[j].size); item(files[j].first)->size = files[j].size; }
    for (r = rds; r; r = r->next) tables();
    errorline = 0;
    rds = 0;
    used = 0;
}

/* the lists of what USE BEFORE REPORTING says */
void writereports(void)
{
    int j, k, n;

    for (j = 0; j < nreports; j++) {
        n = reports[j].item;
        if (n <= 0) continue;
        begindata(item(n)->odo);
        for (k = n + 1; k <= nitems; k++) if (item(k)->type == F_REPORT && item(k)->parent == n) dataword(item(k)->value);
        enddata();
    }
}

/* ---- the statements */
static int inuse = 0;                   /* in a section with USE BEFORE REPORTING */

void usebegins(void) { inuse = 0; }

int beforereport(int k)
{
    if (item(k)->type != F_REPORT || !item(k)->digits) error("this is no group of a report", 0);
    if (item(k)->value) error("there is a section for this already", 0);
    inuse = 1;
    return k;
}

static int report1(void)
{
    int k;

    if (inuse) error("this cannot be in a section with USE BEFORE REPORTING", 0);
    if (tok != T_NAME) error("the name of the report is missing", tbuf);
    k = finditem();
    if (item(k)->type != F_REPORT || item(k)->level != 1) error("this is no report", 0);
    return k;
}

void initiates(int end)
{
    int k;

    next();
    do {
        k = report1();
        if (item(k)->digits) error("this is no report", 0);
        opg(O_lag, item(k)->desc, 0); call(end ? "cb_terminate" : "cb_initiate", 1, 0);
    } while (tok == T_NAME);
}

void generate(void)
{
    int k;

    next();
    k = report1();
    if (item(k)->digits && item(k)->digits != G_DE) error("GENERATE needs a DETAIL, or a report", 0);
    if (!item(k)->digits && item(k)->value != 1 && !errors) error("GENERATE of a report needs CONTROL, and no more than one DETAIL", 0);
    op1(O_con, item(k)->size); op1(O_con, item(k)->digits ? item(k)->size : 0); opg(O_lag, item(k)->desc, 0);
    call("cb_generate", 3, 0);
}

void suppress(void)
{
    next();
    if (!inuse) error("SUPPRESS belongs into a section with USE BEFORE REPORTING", 0);
    maybe("PRINTING");
    op1(O_con, 1); opg(O_stg, extvar("cb_rsuppress"), 0);
}
