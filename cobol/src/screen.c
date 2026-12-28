/* SCREEN SECTION, and the statements for places on the screen. Each 01 becomes a table of what ../lib/screen.h calls struct place */
#include "cob.h"

/* as in ../lib/screen.h */
enum { S_CLEAR, S_TEXT, S_FROM, S_TO, S_USING };
#define H_AUTO 1
#define H_SECURE 2
#define H_REQUIRED 4
#define H_FULL 8
#define H_LINEPLUS 16
#define H_COLPLUS 32
#define H_BLANKLINE 64
#define L_HIGH 1
#define L_LOW 2
#define L_REVERSE 4
#define L_UNDER 8
#define L_BLINK 16
#define L_BELL 32
#define L_EOL 64
#define L_EOS 128
#define PLACE 24                        /* the size of one; and where in it: */
#define P_LINE 2
#define P_COL 4
#define P_P 10
#define P_FROM 20

unsigned crtname = 0, cursorname = 0;

int is(char *w) { return tok == T_NAME && strcmp(tbuf, w) == 0; }

/* ---- clauses that say how something looks, and how it is filled in */
static struct { char *name; uchar how, look; } words[] = {
    { "HIGHLIGHT", 0, L_HIGH }, { "HIGH", 0, L_HIGH }, { "LOWLIGHT", 0, L_LOW }, { "LOW", 0, L_LOW }, { "REVERSE-VIDEO", 0, L_REVERSE }, { "REVERSE", 0, L_REVERSE },
    { "UNDERLINE", 0, L_UNDER }, { "BLINK", 0, L_BLINK }, { "BELL", 0, L_BELL }, { "BEEP", 0, L_BELL },
    { "AUTO", H_AUTO, 0 }, { "AUTO-SKIP", H_AUTO, 0 }, { "SECURE", H_SECURE, 0 }, { "NO-ECHO", H_SECURE, 0 }, { "REQUIRED", H_REQUIRED, 0 },
    { "EMPTY-CHECK", H_REQUIRED, 0 }, { "FULL", H_FULL, 0 }, { "LENGTH-CHECK", H_FULL, 0 }, { "UPDATE", 0, 0 }, { 0, 0, 0 } };
static char *others[] = { "FOREGROUND-COLOR", "FOREGROUND-COLOUR", "BACKGROUND-COLOR", "BACKGROUND-COLOUR", "ERASE", "PROMPT", 0 };

static int isword(char *s)
{
    int k;

    for (k = 0; words[k].name; k++) if (strcmp(words[k].name, s) == 0) return k;
    for (k = 0; others[k]; k++) if (strcmp(others[k], s) == 0) return 100 + k;
    return -1;
}

/* one of them, if it is here */
static int clause(struct looks *l)
{
    int k;

    if (tok == W_BLANK) {
        next();
        if (have(W_SCREEN)) l->clear = 1; else if (have(W_LINE)) l->how |= H_BLANKLINE;
        else return -1;                         /* BLANK WHEN ZERO */
        return 1;
    }
    if (tok != T_NAME || (k = isword(tbuf)) < 0) return 0;
    next();
    if (k < 100) { l->how |= words[k].how; l->look |= words[k].look; return 1; }
    k -= 100;
    if (k == 5) { have(W_CHARACTERS); have(W_IS); if (tok == T_STR || tok == W_SPACE || tok == W_SPACES || tok == W_ZERO) next(); return 1; }   /* PROMPT: as it is */
    if (k == 4) {
        if (tok == W_END) { next(); have(W_OF); if (have(W_LINE)) l->look |= L_EOL; else { want(W_SCREEN, "LINE or SCREEN is missing"); l->look |= L_EOS; } }
        else if (is("EOL")) { next(); l->look |= L_EOL; }
        else if (is("EOS")) { next(); l->look |= L_EOS; }
        else if (have(W_TO)) {
            have(W_END); have(W_OF);
            if (have(W_LINE)) l->look |= L_EOL; else { want(W_SCREEN, "LINE or SCREEN is missing"); l->look |= L_EOS; }
        } else { have(W_SCREEN); l->clear = 1; }
        return 1;
    }
    have(W_IS);
    if (tok != T_NUM || tlen != 1 || *tbuf > '7') error("the number of a colour is missing, 0 to 7", tbuf);
    if (k < 2) l->fore = *tbuf - '0' + 1; else l->back = *tbuf - '0' + 1;
    next();
    return 1;
}

/* [NUMBER] [IS] [PLUS | +] value. Is it with PLUS? */
static int position(struct opnd **o)
{
    int plus = 0;

    if (is("NUMBER") && !isitem()) next();
    have(W_IS);
    if (tok == '+' || is("PLUS")) { next(); plus = 1; }
    if (tok != T_NUM && tok != T_NAME) error("a number is missing", tbuf);
    *o = operand();
    if ((*o)->scale > 0 || (!NUMBER(*o))) error("this must be a whole number", 0);
    return plus;
}

static int iscolumn(void) { return tok == W_COLUMN || ((is("COL") || is("POSITION")) && !isitem()); }

/* ---- the section */
struct entry {
    struct entry *next;
    uchar kind, how, look, colours;
    struct opnd *line, *col;            /* 0: not said */
    int size;
    struct opnd *o, *pic, *from;        /* from: with TO */
    unsigned add;                       /* of an OCCURS: how far behind the item's first one */
    unsigned text, f, picf, ff, ftext;             /* in blocks */
};
static struct entry *first, **last;
static int count;
static int first1 = 0, table1;           /* the number of the 01's item, 0: no screen has begun; and its table */
static struct opnd *gline, *gcol;       /* of a group: for the first one in it */
static uchar gplus;
#define DEEP 12
static struct group { int level, item, first; struct looks l; } groups[DEEP];
static int ngroups;

static struct entry *newentry(int kind, struct looks *l)
{
    struct entry *e = (struct entry *)temp(sizeof(struct entry));

    *last = e; last = &e->next;
    count++;
    e->kind = kind; e->how = l->how; e->look = l->look; e->colours = l->back << 4 | l->fore;
    return e;
}

static void endgroup(void)
{
    struct group *g = groups + --ngroups;

    if (g->item) item(g->item)->size = count - g->first;
}

static int fixed(struct opnd *o)        /* is its address known now? */
{
    int k;

    if (o->base || o->dyn || o->ofs) return 0;
    for (k = 0; k < o->nsub; k++) if (VARIES(o->sub + k)) return 0;
    return 1;
}
static unsigned placeof(struct opnd *o)
{
    unsigned at = o->at;
    int k;

    for (k = 0; k < o->nsub; k++) at += (o->sub[k].add - 1) * o->sub[k].stride;
    return at;
}

static void number2(struct opnd *o) { dataword(o && o->kind == K_NUM ? atoi(o->text) : 0); }

/* the 01 has ended: its table; and a function that puts what is known only when the program runs into it */
static void endscreen(int k, int table)
{
    struct entry *e;
    int n, f = 0;

    while (ngroups) endgroup();
    if (!count) error("this screen has nothing in it", 0);
    for (e = first; e; e = e->next) {           /* (this writes blocks: not in the table) */
        if (e->kind == S_CLEAR) continue;
        if (e->pic) { e->picf = describe(e->pic); e->f = describe(e->o); }
        if (e->from) { e->ff = describe(e->from); if (e->from->kind != K_ITEM) e->ftext = textdata(e->from->text, e->from->size); else if (!fixed(e->from)) f = 1; }
        if (e->o->kind != K_ITEM) e->text = textdata(e->o->text, e->o->size);
        else if (!fixed(e->o)) f = 1;
        if ((e->line && e->line->kind == K_ITEM) || (e->col && e->col->kind == K_ITEM)) f = 1;
    }
    begindata(table);
    for (e = first; e; e = e->next) {
        databyte(e->kind); databyte(e->how);
        number2(e->line); number2(e->col);
        databyte(e->look); databyte(e->colours);
        dataword(e->size);
        if (e->kind == S_CLEAR) { dataword(0); dataword(0); dataword(0); }
        else {
            if (e->text) datablock(e->text); else if (fixed(e->o)) dataaddress(storage, placeof(e->o) + e->add); else dataword(0);
            if (e->pic) { datablock(e->f); datablock(e->picf); } else { dataword(0); dataword(0); }
        }
        dataword(-1); dataword(0);
        if (!e->from) { dataword(0); dataword(0); }
        else { if (e->ftext) datablock(e->ftext); else if (fixed(e->from)) dataaddress(storage, placeof(e->from)); else dataword(0); datablock(e->ff); }
    }
    enddata();
    if (f) {
        f = ++things;
        beginproc(f, "screen");
        for (e = first, n = 0; e; e = e->next, n += PLACE) {
            if (e->line && e->line->kind == K_ITEM) { loadint(e->line); opg(O_stg, table, n + P_LINE); }
            if (e->col && e->col->kind == K_ITEM) { loadint(e->col); opg(O_stg, table, n + P_COL); }
            if (e->o && e->o->kind == K_ITEM && !fixed(e->o)) { address(e->o); if (e->add) op1(O_adi, e->add); opg(O_stg, table, n + P_P); }
            if (e->from && !fixed(e->from)) { address(e->from); opg(O_stg, table, n + P_FROM); }
        }
        op0(O_retf);
        endproc();
    }
    for (; k <= nitems; k++) if (item(k)->type == F_SCREEN) { item(k)->desc = table; item(k)->value = f; }
}

/* the item of FROM, TO, USING. Of a table without a subscript: that goes with this entry's OCCURS; its stride */
static struct opnd *bound(unsigned *stride)
{
    int k, up;
    struct opnd *o;

    *stride = 0;
    if (tok != T_NAME) return operand();
    k = finditem();
    if (tok == '(') return named(k);
    for (up = k; up; up = item(up)->parent) if (item(up)->occurs) { if (*stride) error("a subscript is missing", 0); *stride = item(up)->size; }
    if (!*stride) return named(k);
    o = itemopnd(k);
    if (o->type >= F_COND) error("this cannot be here", 0);
    return o;
}

/* one line of it: 1 if there was one, 0 at the end */
static int entry(void)
{
    int level, k = 0, pic = 0, flags = 0, kind = -1, n, occurs = 1;
    struct looks l;
    struct opnd *line = 0, *col = 0, *o = 0, *p = 0, *from = 0;
    unsigned stride = 0;
    struct entry *e;
    uchar plus = 0;

    level = atoi(tbuf);
    if (level < 1 || level > 49) error("this is no level", tbuf);
    if (level == 1 && first1) return 0;
    if (level != 1 && !first1) error("a screen begins with 01", 0);
    next();
    if (level == 1) { first1 = nitems + 1; table1 = ++things; first = 0; last = &first; count = 0; ngroups = 0; gline = gcol = 0; gplus = 0; }
    while (ngroups && groups[ngroups - 1].level >= level) endgroup();
    memset((char *)&l, 0, sizeof l);
    if (ngroups) { l = groups[ngroups - 1].l; l.clear = 0; l.look &= ~(L_BELL | L_EOL | L_EOS); l.how &= ~H_BLANKLINE; }
    if (tok == T_NAME && isword(tbuf) < 0 && !is("COL")) {
        k = newitem();
        nameit(k);
        item(k)->type = F_SCREEN; item(k)->level = level; item(k)->at = count;
        if (ngroups) item(k)->parent = groups[ngroups - 1].item;
        next();
    } else have(W_FILLER);
    while (tok != '.') {
        n = clause(&l);
        if (n > 0) continue;
        if (n < 0) { have(W_WHEN); if (!have(W_ZERO) && !have(W_ZEROS)) want(W_ZEROES, "SCREEN, LINE or ZERO is missing"); flags |= BLANKZERO; continue; }
        if (iscolumn()) { next(); if (position(&col)) plus |= H_COLPLUS; continue; }
        switch (tok) {
        case W_LINE: next(); if (position(&line)) plus |= H_LINEPLUS; continue;
        case W_VALUE:
            next(); have(W_IS);
            o = operand();
            if (o->kind == K_ITEM || o->kind == K_NUM) error("VALUE needs a literal in quotes", 0);
            kind = S_TEXT;
            continue;
        case W_FROM: case W_TO: case W_USING:
            if ((kind == S_FROM && tok == W_TO) || (kind == S_TO && tok == W_FROM)) {
                n = tok;
                next();
                if (n == W_TO) { from = o; o = operand(); } else from = operand();
                kind = S_TO;
                if (o->kind != K_ITEM) error("this must be a field", 0);
                continue;
            }
            if (kind >= 0) error("one of FROM, TO, USING and VALUE is enough", 0);
            kind = tok == W_FROM ? S_FROM : tok == W_TO ? S_TO : S_USING;
            next();
            o = bound(&stride);
            if (kind != S_FROM && o->kind != K_ITEM) error("this must be a field", 0);
            continue;
        case W_PIC: case W_PICTURE:
            picword();
            if (tok != T_STR || !tlen) error("a picture is missing", 0);
            pic = newitem();
            item(pic)->flags = REDEF;           /* (nothing in the storage) */
            picture(item(pic), 1);
            next();
            continue;
        case W_OCCURS:
            next();
            if (tok != T_NUM || strchr(tbuf, '.') || (occurs = atoi(tbuf)) < 1) error("a number is missing", tbuf);
            next(); have(W_TIMES);
            continue;
        case W_JUST: case W_JUSTIFIED: next(); have(W_RIGHT); flags |= JUST; continue;
        case W_SIGN: case W_LEADING: case W_TRAILING:
            if (have(W_SIGN)) have(W_IS);
            if (have(W_LEADING)) flags |= LEADING; else want(W_TRAILING, "LEADING or TRAILING is missing");
            if (have(W_SEPARATE)) { have(W_CHARACTERS); if (is("CHARACTER")) next(); flags |= SEPARATE; }
            continue;
        case W_USAGE: next(); have(W_IS); want(W_DISPLAY, "on a screen only USAGE DISPLAY can be"); continue;
        case W_DISPLAY: next(); continue;
        }
        error("a period is missing, or this clause is not known", tbuf);
    }
    if (l.clear) { newentry(S_CLEAR, &l)->how = 0; }
    if (kind < 0) {
        if (pic) error("FROM, TO, USING or VALUE is missing", 0);
        if (ngroups == DEEP) error("too many groups in groups", 0);
        groups[ngroups].level = level; groups[ngroups].item = k; groups[ngroups].first = k ? item(k)->at : 0; groups[ngroups++].l = l;
        if (line || col) {                      /* a group in a group: what it does not say itself is that one's */
            if (!line) { line = gline; plus |= gplus & H_LINEPLUS; }
            gline = line; gcol = col; gplus = plus;
        }
        if (l.how & H_BLANKLINE || l.look & (L_BELL | L_EOL | L_EOS)) {         /* it does something by itself */
            e = newentry(S_TEXT, &l);
            e->line = gline; e->col = gcol; e->how |= gplus; e->size = 0;
            e->o = (struct opnd *)temp(sizeof(struct opnd)); e->o->kind = K_STR; e->o->type = F_ALNUM; e->o->size = 1; e->o->text = " ";
            gline = gcol = 0; gplus = 0;
        }
        next();
        return 1;
    }
    if (!line) {
        line = gline; plus |= gplus & H_LINEPLUS;
        if (!col) { col = gcol; plus |= gplus & H_COLPLUS; }
    }
    gline = gcol = 0; gplus = 0;
    if (pic) {
        item(pic)->flags |= flags;
        aspicture(item(pic));
        p = itemopnd(pic);
    } else if (kind != S_TEXT) error("a picture is missing", 0);
    if (kind == S_TEXT && (o->kind == K_FIG || o->kind == K_ALL)) {     /* as many as the picture says */
        char *t;
        int m = p ? p->size : o->size;

        t = (char *)temp(m + 1);
        for (n = 0; n < m; n++) t[n] = o->text[n % o->size];
        o->text = t; o->size = m; o->kind = K_STR;
        p = 0;
    } else if (kind == S_TEXT && p) kind = S_FROM;
    if ((p ? p->size : o->size) > (kind >= S_TO ? 80 : 255)) error("this is too wide for a screen", 0);
    if (stride && occurs == 1) error("a subscript is missing", 0);
    for (n = 0; n < occurs; n++) {
        e = newentry(kind, &l);
        e->how |= plus;
        e->line = line; e->col = col;
        e->o = o; e->pic = p; e->from = from; e->size = p ? p->size : o->size;
        e->add = n * stride;
    }
    if (k) item(k)->size = count - item(k)->at;
    next();
    return 1;
}

void screens(void)
{
    localend(0);
    if (pointis == ',') fatal("SCREEN SECTION and DECIMAL-POINT IS COMMA are not known together", 0);
    if (first1) { first = 0; last = &first; gline = gcol = 0; }        /* an error was in it: what was kept of it is gone */
    used = 0;
    while (tok == T_NUM && entry()) ;
    if (errors) while (ngroups) endgroup(); else endscreen(first1, table1);
    first1 = 0;
    used = 0;
}

/* ---- statements */
static struct looks at;
static struct opnd *atline, *atcol;

/* is there something that says where, or how it looks? */
int isplace(void)
{
    return tok == W_AT || tok == W_LINE || tok == W_BLANK || (tok == T_NAME && !isitem() && (iscolumn() || isword(tbuf) >= 0)) || iscolumn();
}

static int places(void)
{
    int some = 0, n;

    memset((char *)&at, 0, sizeof at);
    atline = atcol = 0;
    for (;;) {
        if (tok == W_AT) {
            next(); some = 1;
            if (tok == W_LINE || iscolumn()) continue;
            position(&atline);
            atcol = number(-1L);
            continue;
        }
        if (tok == W_LINE) { next(); position(&atline); some = 1; continue; }
        if (iscolumn()) { next(); position(&atcol); some = 1; continue; }
        if (some && have(W_WITH)) continue;
        n = clause(&at);
        if (n < 0) error("this cannot be here", tbuf);
        if (!n) return some;
        some = 1;
    }
}

static void placed(void)
{
    op1(O_con, at.back << 4 | at.fore); op1(O_con, at.look); op1(O_con, at.how);
    if (atcol) loadint(atcol); else op1(O_con, atline ? 1 : 0);
    if (atline) loadint(atline); else op1(O_con, 0);
    call("cb_at", 5, 0);
    if (at.clear) call("cb_clear", 0, 0);
}

/* AT behind the name of a screen: its line 1, column 1 is there */
static void origin(void)
{
    if (!isplace()) return;
    places();
    if (at.look || at.how || at.clear) error("a screen says itself how it looks", 0);
    if (!atline && !atcol) return;
    if (atcol) loadint(atcol); else op1(O_con, 1);
    if (atline) loadint(atline); else op1(O_con, 1);
    call("cb_origin", 2, 0);
}

void showscreen(int k)
{
    struct item *i = item(k);

    origin();
    if (i->value) op2(O_call, i->value, 0);
    op1(O_con, i->size); opg(O_lag, i->desc, i->at * PLACE);
    call("cb_screen", 2, 0);
}

/* The figurative constant SPACE clears from that place to the end of the screen, as with Microsoft */
int displayat(struct opnd **o, int n)
{
    int with = 0, space = n == 1 && (*o)->kind == K_FIG && (*o)->fig == ' ';

    if (tok == W_WITH) { next(); with = 1; }
    if (tok == W_NO) return 0;                  /* ADVANCING */
    if (tok == W_UPON) { next(); if (is("ARGUMENT-NUMBER")) { if (n != 1) error("one number must be before UPON ARGUMENT-NUMBER", 0); next(); if ((*o)->kind == K_STR) { (*o)->text[(*o)->size] = 0; op1(O_con, atoi((*o)->text)); } else loadint(*o); call("cb_argno", 1, 0); return 2; } if (!is("CRT")) { if (tok != T_NAME) error("UPON what?", tbuf); next(); return 0; } next(); if (!places() && !space) return 0; }
    else if (!places()) { if (with) error("this is not known behind WITH", tbuf); return 0; }
    if (tok == W_UPON) { next(); if (tok != T_NAME) error("UPON what?", tbuf); next(); }
    if (space) { if (atline || atcol) at.look |= L_EOS; else at.clear = 1; }
    placed();
    return 1;
}

/* how it ended is on the stack */
static void accepted(void)
{
    int n = local(2), no, done;

    op1(O_stl, n);
    if (crtname) { op1(O_con, 0); both(itemopnd(itemnamed(crtname))); call("cb_status", 3, 0); }
    if (cursorname) { op1(O_con, 1); both(itemopnd(itemnamed(cursorname))); call("cb_status", 3, 0); }
    if (tok == W_ON || notphrase(-1, "EXCEPTION", "ESCAPE") || is("EXCEPTION") || is("ESCAPE")) {
        no = newlabel(); done = newlabel();
        op1(O_ldl, n); jump(O_jf, no);
        if (tok != W_NOT) { have(W_ON); if (!is("EXCEPTION") && !is("ESCAPE")) error("EXCEPTION is missing", tbuf); next(); have(W_KEY); statements(); }
        jump(O_jmp, done);
        label(no);
        if (notphrase(-1, "EXCEPTION", "ESCAPE")) { next(); have(W_ON); if (!is("EXCEPTION") && !is("ESCAPE")) error("EXCEPTION is missing", tbuf); next(); have(W_KEY); statements(); }
        label(done);
    }
    have(W_END_ACCEPT);
}

static void cursorat(void) { if (cursorname) { op1(O_con, 2); both(itemopnd(itemnamed(cursorname))); call("cb_status", 3, 0); } }

void acceptscreen(int k)
{
    struct item *i = item(k);

    origin();
    cursorat();
    if (i->value) op2(O_call, i->value, 0);
    op1(O_con, i->size); opg(O_lag, i->desc, i->at * PLACE);
    call("cb_accepts", 2, 1);
    accepted();
}

void acceptat(struct opnd *o)
{
    if (o->size > 80) error("this is too wide for a screen", 0);
    places();
    cursorat();
    placed();
    both(o);
    call("cb_accat", 2, 1);
    accepted();
}
