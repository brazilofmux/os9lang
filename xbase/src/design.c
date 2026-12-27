/* CREATE and MODIFY REPORT, LABEL: the forms for paper on the screen. The files are those of dBASE III PLUS (form.c) */
#include "xb.h"
#include "table.h"
#include "screen.h"
#include "get.h"
#include "text.h"
#include "form.h"
#include "scope.h"

/* a sheet: places that take text, one after the other */
struct place { byte r, c, wide, len; char type; char *s; };     /* type: C, N, Y; s: len characters, with blanks to the end */
#define PLACES 24
static struct place *places;
static int nplaces;
static char *buffer, *free1;            /* what is in them */
static char *mask, *one1, *one2;        /* 256 bytes each: for sheet, thetext, joined */
static char noexpression[] = "This is no expression for the table that is open", nothing[] = "The margins leave nothing of the page",
    nototal[] = "Only numbers have a total", badwidth[] = "The width must be 1 to 254", decimals[] = "No more than 15 decimals",
    nolines[] = "A page has some lines", nomore[] = "There are no more columns", heading1[] = "  heading", report1[] = "Report: ";
static byte changes;                    /* is anything not as it was? */
static char *bad;                       /* a message in the last line, until the next key that ends a place */
static void (*settled)(int k, int new1);        /* place k was left; new1: with something else in it */

static void message(char *s) { wipe(rows - 1, 0, rows - 1, cols - 2); put1(rows - 1, 0, s, strlen(s), 0); }

static void showplace(int k) { struct place *q = places + k; put1(q->r, q->c, q->s, q->wide, 1); }

static void addplace(int r, int c, char *label, int lc, char type, int wide, int len, char *s)
{
    struct place *q = places + nplaces++;
    int n = strlen(s);

    if (label) put1(r, lc, label, strlen(label), 0);
    q->r = r; q->c = c; q->type = type; q->wide = wide; q->len = len; q->s = free1; free1 += len;
    memset(q->s, ' ', len);
    if (n > len) n = len;
    if (type == 'N') memcpy(q->s + len - n, s, n); else memcpy(q->s, s, n);
    showplace(nplaces - 1);
}
static void addnumber(int r, int c, char *label, int lc, int len, int n) { char b[8]; sprintf(b, "%d", n); addplace(r, c, label, lc, 'N', len, len, b); }
static void addyes(int r, int c, char *label, int lc, int yes1) { addplace(r, c, label, lc, 'Y', 1, 1, yes1 ? "Y" : "N"); }

static int numberin(int k) { struct place *q = places + k; int n = 0, i; for (i = 0; i < q->len; i++) if (isdigit(q->s[i] & 255)) n = n * 10 + q->s[i] - '0'; return n; }
static int yesin(int k) { return *places[k].s == 'Y'; }
static int lengthof(int k) { int n = places[k].len; while (n && places[k].s[n - 1] == ' ') n--; return n; }
static void setnumber(int k, int n) { char b[8]; struct place *q = places + k; sprintf(b, "%*d", q->len, n); memcpy(q->s, b, q->len); showplace(k); }

static void newsheet(void) { nplaces = 0; free1 = buffer; wipeall(); }

/* the places from k on; the key that leads away from them all. *at: the place */
static int sheet(int *at)
{
    char was[256];
    struct get g;
    struct place *q;
    int k = *at, key1, new1;

    if (k >= nplaces) k = nplaces - 1;
    for (;;) {
        q = places + k;
        memset(&g, 0, sizeof g);
        g.r = q->r; g.c = q->c; g.type = 'C'; g.n = q->len; g.q.wide = q->wide < q->len ? q->wide : 0; g.q.first = q->type == 'N';
        memset(mask, q->type == 'N' ? '#' : q->type == 'Y' ? 'Y' : 'X', q->len);
        memcpy(was, q->s, q->len);
        startat = 0;
        do key1 = edit1(&g, q->s, mask, q->len); while (key1 == HELP || key1 == PANLEFT || key1 == PANRIGHT);
        if (q->type == 'N') setnumber(k, numberin(k));
        showplace(k);
        new1 = memcmp(was, q->s, q->len) != 0;
        changes |= new1;
        *at = k;
        if (key1 == ESC) return key1;
        if (bad) { message(""); bad = 0; }
        settled(k, new1);
        if (bad) { bell(); message(bad); }
        switch (key1) {
        case SAVE: case PGUP: case PGDN: case DELREC: case OPTIONS: return key1;
        case UP: case LEFT: case HOME: if (!k) return PGUP; k--; break;
        default: if (k >= nplaces - 1) return PGDN; k++;
        }
        *at = k;
    }
}

static int leave1(void)                 /* ESC: is what was changed to be forgotten? */
{
    int k;

    if (!changes) return 1;
    message("Leave it as it was? (Y/N)");
    k = key(); message("");
    return k == 'y' || k == 'Y';
}

/* an expression, tried with the record that is there: its type, 0: it is wrong. *wide, *dec: how it prints. wide 0: several, with , between
   them, are only looked at */
static int tried(char *s, int *wide, int *dec)
{
    jmp_buf now, *old = home;
    char *wasp = p, *wasline = theline, *t0 = top, *wasbad = badat, b[140], *q;
    struct value *v, *was = sp;
    int t = 0, n, at = mark(-1), was1 = current, l = lent, f = failed;

    home = &now;
    if (!setjmp(now)) {
        if (!wide) {
            p = theline = s;
            do expression(); while (skip(), *p == ',' && p++);
            t = !*p;
        } else if ((n = compiled(s)) >= 0) {
            v = run(n); t = v->t;
            if (t == 'C') *wide = v->len; else if (t == 'M') *wide = 50; else if (t == 'A' || t == 'R') t = 0;
            else { *wide = n = text(v, b); b[n] = 0; if (NUMERIC(v)) { t = 'N'; q = strchr(b, '.'); *dec = q ? strlen(q + 1) : 0; } }
        }
    } else t = 0;
    home = old; p = wasp; theline = wasline; sp = was;
    if (current != was1) select1(was1);
    lent = l; mark(at); top = t0; failed = f; badat = wasbad;
    return t;
}
static char *thetext(int k)             /* what is in a place, with an end */
{
    char *b = one1;
    int n = lengthof(k);

    memcpy(b, places[k].s, n); b[n] = 0;
    return b;
}

/* several places are lines of one text, with ; between them */
static void addlines(int r, int c, char *label, int lc, int wide, int n, char *s)
{
    char b[256], *q;
    int k;

    for (k = 0; k < n; k++) {
        q = k < n - 1 ? strchr(s, ';') : 0;
        if (!q) q = s + strlen(s);
        memcpy(b, s, q - s); b[q - s] = 0;
        addplace(r + k, c, k ? (char *)0 : label, lc, 'C', wide, wide, b);
        s = *q ? q + 1 : q;
    }
}
static char *joined(int k, int n)
{
    char *b = one2;
    int l = 0, m, end1 = 0;

    for (; n--; k++) { m = lengthof(k); memcpy(b + l, places[k].s, m); l += m; if (m) end1 = l; if (n) b[l++] = ';'; }
    b[end1] = 0;
    return b;
}

/* ---------------------------------------------------------------- reports */
#define TITLE 0                         /* the texts of a report: title, group ..., and two for each column */
#define GROUP 1
#define SUB 2
#define GHEAD 3
#define SHEAD 4
#define EXPR(k) (5 + 2 * (k))
#define HEADER(k) (6 + 2 * (k))
#define TEXTS (5 + 2 * COLUMNS)
static struct frm *f;
static char **texts;
static int onpage;                      /* -1: the report, or which column */

static void settext(int k, char *s)
{
    char *t;

    if (texts[k] && !strcmp(texts[k], s)) return;
    t = malloc(strlen(s) + 1);
    if (!t) { bad = "Out of memory"; return; }
    strcpy(t, s);
    if (texts[k]) free(texts[k]);
    texts[k] = t;
}
/* leaves a text alone that the places do not show as it is, unless they were changed */
static void setlines(int k, int from, int n, char *was) { char *j = joined(from, n); if (strcmp(j, was)) { settext(k, j); strcpy(was, j); } }

/* how the lines will look: headers, then X and # */
static void preview(void)
{
    char b[80], *s, *e;
    int from, k, x, r, w, m;

    if (rows < 22) return;
    for (from = onpage, x = f->c[from].width; from && x + f->c[from - 1].width + 1 < 78; from--) x += f->c[from - 1].width + 1;
    for (r = 0; r < 5; r++) {
        memset(b, ' ', 80);
        for (k = from, x = 0; k < f->n && x < 79; x += w + 1, k++) {
            w = f->c[k].width; if (!w) w = 1;
            m = x + w > 79 ? 79 - x : w;
            if (r == 4) memset(b + x, f->c[k].number ? '#' : 'X', m);
            else {
                for (s = texts[HEADER(k)], e = 0; s; s = e ? e + 1 : 0) { static int l; if (s == texts[HEADER(k)]) l = 0; e = strchr(s, ';'); if (l++ == r) break; }
                if (s) { int n = e ? e - s : strlen(s); if (n > m) n = m; memcpy(b + x + (f->c[k].number && w == m ? w - n : 0), s, n); }
            }
        }
        put1(15 + r, 0, b, 79, r == 4);
    }
}

static char *wastitle;                  /* as the places show it */
static void columnleft(int k, int new1)
{
    int w = 0, d = 0, t;
    char *q;

    if (!k && (new1 || !f->c[onpage].width)) {
        settext(EXPR(onpage), thetext(0));
        if (!lengthof(0)) return;
        t = tried(thetext(0), &w, &d);
        if (!t) { bad = noexpression; return; }
        f->c[onpage].number = t == 'N';
        if (!f->c[onpage].width || new1) {
            f->c[onpage].width = w ? w : 1; f->c[onpage].dec = d; f->c[onpage].total = t == 'N';
            setnumber(5, f->c[onpage].width); setnumber(6, d); *places[7].s = t == 'N' ? 'Y' : 'N'; showplace(7);
        }
    } else if (k > 0 && k < 5) {
        setlines(HEADER(onpage), 1, 4, wastitle);
        for (q = texts[HEADER(onpage)], w = d = 0; ; q++) { if (*q && *q != ';') d++; else { if (d > w) w = d; d = 0; if (!*q) break; } }
        if (new1 && w > f->c[onpage].width) { f->c[onpage].width = w; setnumber(5, w); }
    } else if (k == 5) {
        f->c[onpage].width = numberin(5);
        if (f->c[onpage].width < 1 || f->c[onpage].width > 254) bad = badwidth;
    } else if (k == 6) {
        f->c[onpage].dec = numberin(6);
        if (f->c[onpage].dec > 15) bad = decimals;
    } else if (k == 7) {
        f->c[onpage].total = yesin(7);
        if (yesin(7) && !f->c[onpage].number && lengthof(0)) { bad = nototal; f->c[onpage].total = 0; *places[7].s = 'N'; showplace(7); }
    }
    preview();
}
static void reportleft(int k, int new1)
{
    int w, d;

    if (k < 4) setlines(TITLE, 0, 4, wastitle);
    else switch (k) {
    case 4: f->width = numberin(k); break;
    case 5: f->lines = numberin(k); if (!f->lines) bad = nolines; break;
    case 6: f->left = numberin(k); break;
    case 7: f->right = numberin(k); break;
    case 8: f->spaced = yesin(k); break;
    case 9: f->summary = yesin(k); break;
    case 10: f->plain = yesin(k); break;
    case 11: f->noeject = !yesin(k); break;
    case 12: f->after = yesin(k); break;
    case 13: case 16:
        settext(k == 13 ? GROUP : SUB, thetext(k));
        if (new1 && lengthof(k) && !tried(thetext(k), &w, &d)) bad = noexpression;
        break;
    case 14: settext(GHEAD, thetext(k)); break;
    case 15: f->eject = yesin(k); break;
    case 17: settext(SHEAD, thetext(k)); break;
    }
    if ((k == 4 || k == 6 || k == 7) && f->width - f->left - f->right < 1) bad = nothing;
}

static void keysline(char *s) { put1(rows - 2, 0, s, strlen(s), 0); }
#ifdef OS9
#define TURN "SHIFT up/down: pages"
#define LEAVE1 "BREAK: leave it"
#define COLUMN1 "CTRL-O: insert"
#else
#define TURN "PgUp PgDn: pages"
#define LEAVE1 "Esc: leave it"
#define COLUMN1 "CTRL-Home: insert"
#endif

static void drawreport(char *file)
{
    newsheet();
    put1(0, 0, report1, 8, 0); put1(0, 8, file, strlen(file), 0);
    addlines(2, 16, "Title", 1, 60, 4, texts[TITLE]); strcpy(wastitle, joined(0, 4));
    addnumber(7, 16, "Page width", 1, 3, f->width); addnumber(7, 40, "Lines per page", 24, 3, f->lines);
    addnumber(8, 16, "Left margin", 1, 3, f->left); addnumber(8, 40, "Right margin", 24, 3, f->right);
    addyes(9, 16, "Double spaced", 1, f->spaced); addyes(9, 40, "Totals only", 24, f->summary); addyes(9, 66, "Plain pages", 48, f->plain);
    addyes(10, 40, "New page before", 24, !f->noeject); addyes(10, 66, "New page after", 48, f->after);
    addplace(12, 16, "Groups by", 1, 'C', 60, 120, texts[GROUP]); addplace(13, 16, heading1, 1, 'C', 50, 50, texts[GHEAD]); addyes(14, 40, "New page after a group", 16, f->eject);
    addplace(16, 16, "Subgroups by", 1, 'C', 60, 120, texts[SUB]); addplace(17, 16, heading1, 1, 'C', 50, 50, texts[SHEAD]);
    keysline(TURN "   CTRL-W: done   " LEAVE1);
    settled = reportleft;
}
static void drawcolumn(char *file)
{
    char b[24];
    int w, d;

    if (f->c[onpage].width && !f->c[onpage].number) f->c[onpage].number = tried(texts[EXPR(onpage)], &w, &d) == 'N';
    newsheet();
    put1(0, 0, report1, 8, 0); put1(0, 8, file, strlen(file), 0);
    sprintf(b, "Column %d of %d", onpage + 1, f->n); put1(0, 50, b, strlen(b), 0);
    addplace(2, 16, "Contents", 1, 'C', 60, 200, texts[EXPR(onpage)]);
    addlines(4, 16, "Header", 1, 60, 4, texts[HEADER(onpage)]); strcpy(wastitle, joined(1, 4));
    addnumber(9, 16, "Width", 1, 3, f->c[onpage].width); addnumber(10, 17, "Decimals", 1, 2, f->c[onpage].dec);
    addyes(11, 16, "Total", 1, f->c[onpage].total);
    keysline(TURN "  CTRL-U: remove  " COLUMN1 "  CTRL-W: done");
    settled = columnleft; preview();
}
static void takecolumn(int k)
{
    int m;

    if (texts[EXPR(k)]) free(texts[EXPR(k)]);
    if (texts[HEADER(k)]) free(texts[HEADER(k)]);
    for (m = k; m < f->n - 1; m++) { f->c[m] = f->c[m + 1]; texts[EXPR(m)] = texts[EXPR(m + 1)]; texts[HEADER(m)] = texts[HEADER(m + 1)]; }
    f->n--; texts[EXPR(f->n)] = texts[HEADER(f->n)] = 0;
}
static void newcolumn(int k)
{
    int m;

    for (m = f->n; m > k; m--) { f->c[m] = f->c[m - 1]; texts[EXPR(m)] = texts[EXPR(m - 1)]; texts[HEADER(m)] = texts[HEADER(m - 1)]; }
    memset(&f->c[k], 0, sizeof f->c[k]); texts[EXPR(k)] = texts[HEADER(k)] = 0;
    settext(EXPR(k), ""); settext(HEADER(k), "");
    f->n++;
}
/* is everything as it must be? 0: no, onpage and *at say where */
static int complete(int *at)
{
    int k, w, d, t;

    bad = 0;
    if (f->n > 1 && !*texts[EXPR(f->n - 1)]) takecolumn(f->n - 1);
    for (k = 0; k < f->n; k++) {
        t = tried(texts[EXPR(k)], &w, &d); *at = 0;
        if (!t) bad = noexpression;
        else if (f->c[k].total && t != 'N') { bad = nototal; *at = 7; }
        else if (f->c[k].width < 1 || f->c[k].width > 254) { bad = badwidth; *at = 5; }
        else if (f->c[k].dec > 15) { bad = decimals; *at = 6; }
        if (bad) { onpage = k; return 0; }
    }
    onpage = -1;
    if (f->width - f->left - f->right < 1) { bad = nothing; *at = 4; }
    else if (!f->lines) { bad = nolines; *at = 5; }
    else if (*texts[GROUP] && !tried(texts[GROUP], &w, &d)) { bad = noexpression; *at = 13; }
    else if (*texts[SUB] && !*texts[GROUP]) { bad = "Subgroups need groups"; *at = 13; }
    else if (*texts[SUB] && !tried(texts[SUB], &w, &d)) { bad = noexpression; *at = 16; }
    else for (k = w = 0; k < 5 + 2 * f->n; k++) if (*texts[k] && (w += strlen(texts[k]) + 1) > 1440) { bad = "Too much text for a report file: make some shorter"; *at = 0; }
    return !bad;
}

static void needscreen(void) { if (!screened) error(E_PHRASE); places = (struct place *)room1(PLACES * sizeof(struct place)); buffer = room1(1100); mask = room1(256); one1 = room1(256); one2 = room1(256); changes = 0; bad = 0; }

void designreport(void)
{
    char file[80];
    int k, at = 0, key1;

    needed(); filename(file, ".frm");
    lineend(); needscreen();
    f = (struct frm *)room1(sizeof *f); wastitle = room1(256);
    texts = (char **)room1(TEXTS * sizeof(char *));
    for (k = 0; k < TEXTS; k++) texts[k] = 0;
    if (exists(file)) {
        readfrm(file, f);
        settext(TITLE, f->title); settext(GROUP, f->group); settext(SUB, f->sub); settext(GHEAD, f->ghead); settext(SHEAD, f->shead);
        for (k = 0; k < f->n; k++) { settext(EXPR(k), f->c[k].expr); settext(HEADER(k), f->c[k].header); }
    } else {
        memset(f, 0, sizeof *f); f->width = 80; f->lines = 58; f->left = 8;
        for (k = 0; k < 5; k++) settext(k, "");
        newcolumn(0);
    }
    for (onpage = -1; ; ) {
        if (onpage < 0) drawreport(file); else drawcolumn(file);
        insertmark();
        if (bad) { bell(); message(bad); }
        key1 = sheet(&at);
        if (key1 == ESC) { if (leave1()) break; continue; }
        if (key1 == SAVE) {
            if (!complete(&at)) continue;
            writefrm(file, f, texts); break;
        }
        at = 0;
        if (key1 == PGUP) {
            if (onpage < 0) continue;
            if (onpage && onpage == f->n - 1 && !*texts[EXPR(onpage)]) takecolumn(onpage);
            onpage--;
        } else if (key1 == PGDN) {
            if (onpage >= 0 && !*texts[EXPR(onpage)]) { bad = "First what is in this column"; continue; }
            if (onpage + 1 < f->n) onpage++; else if (f->n < COLUMNS) newcolumn(++onpage); else bad = nomore;
        } else if (onpage >= 0 && key1 == DELREC) {
            takecolumn(onpage); changes = 1;
            if (!f->n) newcolumn(0);
            if (onpage >= f->n) onpage--;
        } else if (onpage >= 0 && key1 == OPTIONS) { if (f->n < COLUMNS) { newcolumn(onpage); changes = 1; } else bad = nomore; }
    }
    for (k = 0; k < TEXTS; k++) if (texts[k]) free(texts[k]);
    wipeall();
}

/* ---------------------------------------------------------------- labels */
static struct lbl *l;
static void labelleft(int k, int new1)
{
    int w;

    if (k < 6) *(k == 0 ? &l->height : k == 1 ? &l->width : k == 2 ? &l->left : k == 3 ? &l->between : k == 4 ? &l->spaces : &l->across) = numberin(k);
    if (!k) {
        if (l->height < 1 || l->height > LABELLINES) { bad = "A label has 1 to 16 lines"; if (l->height) l->height = LABELLINES; else l->height = 1; setnumber(0, l->height); }
        nplaces = 6 + l->height;
        for (w = 0; w < LABELLINES; w++) put1(6 + w, 1, w < l->height ? "Line" : "    ", 4, 0);
    } else if (k == 1 && (l->width < 1 || l->width > 120)) bad = "A label is 1 to 120 wide";
    else if (k == 5 && (l->across < 1 || l->across > 15)) bad = "1 to 15 labels side by side";
    else if (k == 3 && l->between > 16) bad = "No more than 16 lines between labels";
    else if (k == 4 && l->spaces > 120) bad = "No more than 120 columns between labels";
    else if (k == 2 && l->left > 250) bad = "No more than 250 columns";
    else if (k > 5) {
        strcpy(l->line[k - 6], thetext(k));
        if (new1 && *l->line[k - 6] && !tried(l->line[k - 6], (int *)0, (int *)0)) bad = noexpression;
    }
}
void designlabel(void)
{
    char file[80];
    int k, at = 0, key1;

    needed(); filename(file, ".lbl");
    lineend(); needscreen();
    l = (struct lbl *)room1(sizeof *l);
    if (exists(file)) readlbl(file, l);
    else { memset(l, 0, sizeof *l); l->height = 5; l->width = 35; l->between = l->across = 1; }
    for (;;) {
        newsheet();
        put1(0, 0, "Label: ", 7, 0); put1(0, 7, file, strlen(file), 0);
        addnumber(2, 16, "Lines", 1, 3, l->height); addnumber(2, 46, "Width", 24, 3, l->width); addnumber(2, 72, "Left margin", 54, 3, l->left);
        addnumber(3, 16, "Lines between", 1, 3, l->between); addnumber(3, 46, "Columns between", 24, 3, l->spaces); addnumber(3, 72, "Side by side", 54, 3, l->across);
        for (k = 0; k < LABELLINES; k++) addplace(6 + k, 16, k < l->height ? "Line" : (char *)0, 1, 'C', 60, 60, l->line[k]);
        nplaces = 6 + l->height;
        keysline("CTRL-W: done   " LEAVE1 "   A line: expressions with , between them");
        settled = labelleft; insertmark();
        for (;;) {
            if (bad) { bell(); message(bad); }
            key1 = sheet(&at);
            if (key1 == ESC || key1 == SAVE) break;
            at = key1 == PGUP ? nplaces - 1 : 0;
        }
        if (key1 == ESC) { if (leave1()) break; continue; }
        bad = 0;
        for (k = 0; k < 6 + l->height && !bad; k++) { labelleft(k, 1); at = k; }
        if (bad) continue;
        writelbl(file, l); break;
    }
    wipeall();
}
