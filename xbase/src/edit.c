/* EDIT, APPEND, INSERT, BROWSE: a table's records on the screen, as dBASE III PLUS has them */
#include "xb.h"
#include "table.h"
#include "prog.h"
#include "screen.h"
#include "get.h"
#include "scope.h"

static int top1, bottom1;               /* the lines that the fields may have */
static byte new1, any;                  /* a record that is not wanted yet; something was changed */
static char *doing;

/* A record of a shared table is locked when it is changed for the first time; that is only allowed as long as it is what is on the screen */
static char *seen = 0;                  /* the record as it was shown, 0: this is a READ of a program, which locks what it needs */
static byte ours = 0;                   /* the lock is from here */
int mayedit(struct area *a)
{
    if (!a || !a->shared || !seen || a != here) return 1;
    load(a);
    if (owns(a)) return 1;
    if (!lockrecord(a)) waitspace("In use by another. (press SPACE)", (struct get *)0);
    else {
        load(a);
        ours = 1;
        if (!memcmp(a->buf, seen, a->length)) return 1;
        memcpy(seen, a->buf, a->length); unlock1(a);
        waitspace("Changed by another. (press SPACE)", (struct get *)0);
    }
    return 0;
}
void editlost(void) { seen = 0; if (ours) { ours = 0; if (here) unlock1(here); } }
static void left1(struct area *a) { if (ours) { ours = 0; keep(a); unlock1(a); } }

#ifdef OS9
#define OPENMEMO "Memo         CTRL-O "
#define TOLEFT "N"                      /* (CTRL-Z is what SHIFT and the arrow down give) */
#else
#define TOLEFT "Z"
#define OPENMEMO "Memo       CTRL-Home"
#endif
/* the keys, as they are on this computer: six lines from the second one on */
void help(int browse)                   /* 0: a record, 1: BROWSE, 2: a text */
{
    static char *lines[] = {
#ifdef OS9
        "|Letter   <-   ->  |Field  up   down     |Letter  CTRL-G|Insert       CTRL-V |",
        "|Word  CTRL <- ->  |Page  SHIFT up down  |Before SHIFT< |Save, end    CTRL-W |",
        "|                  |Help         F1      |Rest   SHIFT> |Leave as was  BREAK |",
#else
        "|Letter   <-   ->  |Field  up   down     |Letter     Del|Insert          Ins |",
        "|Word  Home   End  |Page  PgUp  PgDn     |Word    CTRL-T|Save, end    CTRL-W |",
        "|                  |Help         F1      |Rest    CTRL-Y|Leave as was    Esc |",
#endif
        "|                  |                     |Record  CTRL-U|                    |" };
    char s[80];
    int k;

    if (!set.menu) return;
    memset(s, '=', 78); s[0] = s[19] = s[41] = s[56] = s[77] = '+';
    put1(1, 0, s, 78, 0); put1(6, 0, s, 78, 0);
    for (k = 0; k < 4; k++) put1(k + 2, 0, lines[k], 78, 0);
    if (browse == 2) {
        put1(2, 20, "Line  up   down      ", 21, 0); put1(4, 1, "Line   CTRL-" TOLEFT ", B  ", 18, 0); put1(4, 20, "                     ", 21, 0);
        put1(5, 42, "              ", 14, 0);
#ifdef OS9
        put1(4, 42, "Line   SHIFT> ", 14, 0);
#else
        put1(4, 42, "Line    CTRL-Y", 14, 0);
#endif
    } else if (here && here->memo) put1(5, 57, OPENMEMO, 20, 0);
    if (browse == 1) { put1(2, 20, "Record up   down     ", 21, 0); put1(3, 1, "Field ", 6, 0); put1(4, 1, "Columns  CTRL-B, " TOLEFT, 18, 0); }
}

static void bar(void)                   /* the line of SET STATUS ON; BROWSE always has it */
{
    char s[100];
    int n;

    if (new1) sprintf(s, "Rec: EOF/%ld", (long)here->count - 1); else sprintf(s, "Rec: %ld/%ld", (long)here->rec, (long)here->count);
    n = strlen(s); memset(s + n, ' ', 100 - n);
    memmove(s + 46, s, 19);
    sprintf(s, "%-16s|    |%-23.23s", doing, here->alias->name); s[45] = '|'; s[65] = '|';
    load(here);
    memcpy(s + 66, inserting ? "Ins" : "   ", 3); memcpy(s + 69, *here->buf == '*' ? "Del" : "   ", 3);
    s[72] = '|';
    put1(rows - 3, 0, s, 80, 1);
}

static void heading(void)               /* EDIT: which record it is */
{
    char s[24];

    if (set.status) { bar(); return; }
    load(here);
    sprintf(s, "Record No.%7ld", (long)here->rec);
    put1(0, 0, s, strlen(s), 0);
    put1(0, 43, *here->buf == '*' ? "Del" : "   ", 3, 0);
    insertmark();
}

static int mark2(int k)                 /* CTRL-U */
{
    if (k != DELREC || new1) return 0;
    if (!mayedit(here)) return 2;
    load(here); touch(here);
    *here->buf = *here->buf == '*' ? ' ' : '*';
    here->dirty = here->changed = 1; any = 1;
    return 2;
}
static int inedit(int k)
{
    if (!mark2(k)) return 1;
    heading();
    return 2;
}

static void getof(int f, int r, int c)
{
    struct get *g = newget(8);

    g->name = here->f[f].name; g->area = here->no + 1; g->r = r; g->c = c + set.delimiters;
}

static void lines1(void)
{
    top1 = set.menu ? 7 : 1; bottom1 = rows - (set.status ? 8 : 4);
    wipeall(); help(0);
}
/* the fields from this one on, as many as there is room for: a long one may go on below the page, as in dBASE. The one after the last */
static int names2(int f, int gets)
{
    int r = top1, n, w;

    wipe(top1, 0, bottom1 + 3, cols - 1);
    for (; f < here->fields; f++, r += n) {
        w = here->f[f].len; n = w / (cols - 12 - set.delimiters) + 1;
        if (r > bottom1) break;
        put1(r, 0, here->f[f].name->name, strlen(here->f[f].name->name), 0);
        if (gets) getof(f, r, 12);
    }
    return f;
}
static int page1 = 0;
static int page(int f)
{
    struct get *g;

    freegets(); page1 = f;
    f = names2(f, 1);
    for (g = gets1; g; g = g->next) showget(g);
    return f;
}
static int memo1(struct get *g)         /* CTRL-HOME in a memo field of EDIT */
{
    int k;

    if (!mayedit(here)) return 0;
    k = editmemo(here, memoof(g));

    lines1(); names2(page1, 0); showbusy(); heading();
    return k;
}

/* the record on the screen: the key it was left with */
static int record1(void)
{
    static byte starts[FIELDS];         /* the first field of each page */
    int k, n = 0, next, first = 0;

    if (format) for (n = 1; ; n = next) {
        first = formatpage(n);
        untouched = new1 && !any && n == 1; startat = 0;
        k = reading(0, 0, mark2); any |= changed1;
        if (k == ESC || k == SAVE || untouched == 2) return k;
        next = n + (k == UP || k == LEFT || k == HOME || k == PGUP ? -1 : 1);
        if (!next || next > first) return k;
    }
    *starts = 0;
    next = page(0);
    for (;;) {
        heading();
        if (!gets1) { ending(k = key(), 0); }
        else { untouched = new1 && !any && !n; k = reading(0, first, inedit); }
        any |= changed1;
        if (k == ESC || k == SAVE || untouched == 2) return k;
        if (k == UP || k == LEFT || k == HOME || k == PGUP) {
            if (!n) return k;
            next = page(starts[--n]); first = 1; if (k != UP) startat = 0;
        } else {
            if (next >= here->fields) return k;
            starts[++n] = next - 1; next = page(next - 1); first = 1; if (k == PGDN) startat = 0;
        }
    }
}


void editing(int how)                   /* 0: EDIT, 1: APPEND */
{
    struct area *a = needed();
    char *was;
    int k;
    byte all = 0;

    if (!screened) error(E_PHRASE);
    if (readonly(a->file)) error(E_READONLY);
    if (how) { appendblank(a); new1 = 1; } else { new1 = 0; if (a->eof) return; }
    if (!(was = malloc(a->length))) error(E_MEMORY);
    doing = how ? "APPEND" : "EDIT";
    startat = 0;
    if (!format) { lines1(); redraw = heading; memokey = memo1; }
    for (;;) {
        left1(a);
        load(a); memcpy(was, a->buf, a->length); seen = was;
        any = 0; startat = 0;
        k = record1();
        all |= any;
        if (k == ESC) {
            if (new1) takeback(a);
            else if (any) { load(a); touch(a); memcpy(a->buf, was, a->length); a->dirty = 1; }
            break;
        }
        if (k == SAVE) break;
        if (new1 && !any) {
            takeback(a); new1 = 0;
            if (untouched == 2 || k == PGDN) break;
            if (k == UP || k == LEFT || k == HOME || k == PGUP) { go(a, a->count); if (a->eof) break; continue; }
            break;
        }
        if (k == UP || k == LEFT || k == HOME || k == PGUP) {
            if (new1) { new1 = 0; continue; }
            if (how) { if (a->rec > 1) go(a, a->rec - 1); }
            else { skiprecords(a, -1L); if (a->bof) break; }
        } else {
            if (!how) nextrecord(a); else if (!new1) go(a, a->rec + 1);
            if (new1 || a->eof) { if (!how) break; appendblank(a); new1 = 1; }
        }
    }
    seen = 0; left1(a);
    free(was); redraw = 0; memokey = 0;
    ending(k, k == SAVE || (all && k != ESC));
    if (untouched == 2) readkey1(16);
    untouched = 0;
    wipeall();
}

/* ---------------------------------------------------------------- BROWSE */
#define TALLEST 60
static i32 recs[TALLEST];               /* the records on the screen */
static int nrecs, now1, left, right, field2;  /* how many, the current one; the fields that can be seen, the current one */
static byte at2[FIELDS];                /* where each is */
static byte shown[FIELDS];              /* the fields that there are, in this order: left, right, field2 count these */
static int nshown;
#define FLD(n) here->f[shown[n]]
static byte low1;                       /* for PGDN: the page's lowest line, as dBASE counts it: lines that come in at the top do not move it, only the cursor does */
static byte quest, lost;               /* lost: the record was left, or nearly: ESC no longer changes it back */

static int wide(int f)
{
    int n = strlen(FLD(f).name->name), m = FLD(f).type == 'M' ? 4 : FLD(f).len;

    if (m < n) m = n;
    return m < cols ? m : cols;
}
static void names(void)                 /* the line above, from the field left on */
{
    char s[256];
    int f, c = 0, n;

    memset(s, ' ', cols);
    for (f = left; f < nshown; f++) {
        n = wide(f);
        if (f > left && c + n >= cols) break;
        at2[f] = c;
        memset(s + c, '-', n);
        memcpy(s + c, FLD(f).name->name, strlen(FLD(f).name->name));
        c += n + 1;
    }
    right = f - 1;
    put1(top1, 0, s, cols, 0);
}
static struct get *cell(int f)
{
    struct get *g;

    freegets(); getof(shown[f], top1 + 1 + now1, at2[f]);
    g = gets1;
    g->c = at2[f] + (FLD(f).type == 'N' ? wide(f) - FLD(f).len : 0);
    if (FLD(f).len > wide(f)) g->q.wide = wide(f);
    return g;
}
static void row1(void)                  /* the current record's line */
{
    int f;

    wipe(top1 + 1 + now1, 0, top1 + 1 + now1, cols - 1);
    for (f = left; f <= right; f++)
        if (FLD(f).type == 'M') put1(top1 + 1 + now1, at2[f], "memo", 4, 1); else showget(cell(f));
}
static void rows1(int from)             /* the records from this line on; the first one is recs[from] */
{
    int was = now1;

    go(here, recs[from]);
    for (now1 = from; now1 < bottom1 - top1 && !here->eof; now1++) { recs[now1] = here->rec; row1(); nextrecord(here); }
    nrecs = now1;
    if (now1 < bottom1 - top1) wipe(top1 + 1 + now1, 0, bottom1, cols - 1);
    now1 = was < nrecs ? was : nrecs - 1;
}
static void message1(char *s)
{
    int n = strlen(s);

    wipe(rows - 1, 0, rows - 1, cols - 2);
    put1(rows - 1, (cols - n) / 2, s, n, 0);
}
static void all1(void)
{
    top1 = set.menu ? 7 : 1; bottom1 = rows - 7;
    help(1); names(); rows1(0);
}
static void both(void) { bar(); message1(new1 ? "Add new records." : "View and edit fields."); }
static int inbrowse(int k)
{
    if (k == PANLEFT || k == PANRIGHT) return 0;
    if (!mark2(k)) return 1;
    bar();
    return 2;
}
/* on to the next record: 0: there is none */
static void leaving(void) { lost = 1; if (quest) { quest = 0; go(here, recs[now1]); row1(); } }
static int below(void)
{
    leaving();
    go(here, recs[now1]); nextrecord(here);
    if (here->eof) return 0;
    if (now1 < bottom1 - top1 - 1) { if (++now1 > low1) low1 = now1; return 1; }
    memmove(recs, recs + 1, (nrecs - 1) * sizeof *recs);
    rows1(0);
    return 1;
}
static int above(void)
{
    leaving();
    if (now1) { now1--; return 1; }
    go(here, recs[0]); skiprecords(here, -1L);
    if (here->bof) return 0;
    recs[0] = here->rec; rows1(0);
    return 1;
}
static void newrow(void)                /* the line of a new record, below the last one */
{
    if (nrecs == bottom1 - top1) {
        for (now1 = 1; now1 < nrecs; now1++) recs[now1 - 1] = recs[now1];
        for (now1 = 0; now1 < nrecs - 1; now1++) { go(here, recs[now1]); row1(); }
        nrecs--;
    }
    appendblank(here); new1 = 1;
    field2 = left; low1 = now1 = nrecs++; recs[now1] = here->rec; row1();
    message1("Add new records.");
}
static int more(void)                   /* new records? */
{
    int k;

    k = (cols - 27) / 2;
    put1(rows - 2, k, "===> Add new records? (Y/N)", 27, 0);
    place(rows - 2, k + 28);
    k = toupper(key());
    wipe(rows - 2, 0, rows - 2, cols - 1);
    message1("View and edit fields.");
    if (k == 'Y') { newrow(); return 1; }
    return 0;
}

static void upto(void)                  /* the record above; a new one stays */
{
    above();
    if (new1) { new1 = 0; message1("View and edit fields."); }
}

void browsing(void)
{
    struct area *a = here;
    char *was, *s, *mask;
    int k = ESC, n, m;
    i32 r;
    byte all = 0, noadd = 0;

    for (nshown = 0; nshown < a->fields; nshown++) shown[nshown] = nshown;
    for (;;) { if (word("NOAPPEND")) noadd = 1; else if (word("FIELDS")) nshown = fieldlist(a, shown); else if (!word("NOFOLLOW") && !word("NOMENU")) break; }
    lineend();
    if (!screened) error(E_PHRASE);
    if (readonly(a->file)) error(E_READONLY);
    if (a->eof || !a->fields) return;
    if (!(was = malloc(a->length))) error(E_MEMORY);
    s = room1(LONGEST + 8); mask = room1(LONGEST + 8);
    doing = "BROWSE"; new1 = quest = 0; redraw = both; wordless = 1;
    left = now1 = field2 = 0; *recs = a->rec; startat = 0;
    wipeall(); all1(); low1 = nrecs - 1; bar(); message1("View and edit fields.");
    n = -1;                             /* the record that was has */
    for (;;) {
        go(a, recs[now1]); load(a);
        if (n != now1) { left1(a); load(a); memcpy(was, a->buf, a->length); any = 0; n = now1; seen = was; }
        bar();
        { changed1 = 0; k = field1(cell(field2), s, mask, inbrowse); any |= changed1; if (FLD(field2).type == 'L' && *s == '?') quest = 1; }
        if (k == OPTIONS) {
            if (mayedit(a) && editmemo(a, shown[field2])) any = 1;
            all |= any; m = now1;
            wipeall(); help(1); names();
            for (now1 = 0; now1 < nrecs; now1++) { go(a, recs[now1]); row1(); }
            now1 = m; go(a, recs[now1]); both();
            continue;
        }
        all |= any;
        if (new1 && (k == ESC || (!any && (k == UP || k == DOWN || k == PGUP || (k == END && field2 == right) || (field2 == left && (k == ENTER || k == LEFT || k == HOME)))))) {
            takeback(a); new1 = 0;      /* it was not wanted */
            nrecs--; wipe(top1 + 1 + now1, 0, top1 + 1 + now1, cols - 1);
            if (now1) now1--;
            if (!nrecs) { go(a, a->count); *recs = a->rec; rows1(0); }
            if (k == ESC) break;
            message1("View and edit fields."); n = -1; startat = 0;
            continue;
        }
        if (k == ESC) { if (any) { load(a); touch(a); memcpy(a->buf, was, a->length); a->dirty = 1; } break; }
        if (k == SAVE) break;
        r = recs[now1]; startat = 0; lost = 0;
        if (new1 && k != LEFT && k != HOME && k != PANLEFT && k != PANRIGHT && (k == DOWN || k == PGUP || k == PGDN || field2 == right)) {
            if (any) { keep(a); leaving(); newrow(); } else if (field2 < right && k != DOWN && k != PGUP) field2++;
            n = -1; continue;
        }
        switch (k) {
        case LEFT: case HOME:
            if (field2 > left) { field2--; if (k == LEFT) startat = -1; } else upto();
            break;
        case UP: upto(); break;
        case DOWN: if (!below() && !noadd) more(); break;
        case PGUP:
            leaving();
            go(a, recs[0]);
            for (k = bottom1 - top1 - 1; k > 0; k--) {
                skiprecords(a, -1L);
                if (a->bof) break;
                *recs = a->rec;
            }
            if (k < bottom1 - top1 - 1) { rows1(0); low1 = nrecs - 1; }
            break;
        case PGDN: leaving(); if (nrecs > 1) { *recs = recs[low1 < nrecs ? low1 : nrecs - 1]; rows1(0); low1 = nrecs - 1; } break;
        case PANRIGHT: if (right < nshown - 1) { left++; names(); if (field2 < left) field2 = left; rows1(0); low1 = nrecs - 1; } else if (quest) leaving(); break;
        case PANLEFT: if (left) { left--; names(); if (field2 > right) field2 = right; rows1(0); low1 = nrecs - 1; } else if (quest) leaving(); break;
        default:
            if (field2 < right) field2++;
            else if (below()) ; else if (!noadd) more();
        }
        if (r != recs[now1] || lost) n = -1;
    }
    r = recs[now1];
    seen = 0; left1(a);
    new1 = 0; freegets(); free(was); redraw = 0; wordless = 0;
    go(a, r);
    ending(k, k == SAVE || (all && k != ESC));
    wipeall();
}

/* ---------------------------------------------------------------- INSERT */
static void move1(i32 from, i32 to, char *s)
{
    go(here, from); load(here); memcpy(s, here->buf, here->length);
    go(here, to); load(here); memcpy(here->buf, s, here->length);
    here->dirty = here->changed = 1;
}
void insert(void)                       /* INSERT [BLANK] [BEFORE] */
{
    int blank1 = word("BLANK"), k = 0, wanted;
    i32 r, n;
    char *s;

    if (word("BEFORE")) k = 1;
    lineend();
    alone(here);
    if (readonly(here->file)) error(E_READONLY);
    r = here->eof || here->nix ? here->count + 1 : k ? here->rec : here->rec + 1;
    if (!blank1 && !screened) error(E_PHRASE);
    appendblank(here);
    s = malloc(here->length); if (!s) error(E_MEMORY);
    if (r < here->count) {              /* those behind it go down */
        for (n = here->count; n > r; n--) move1(n - 1, n, s);
        go(here, r); load(here); memset(here->buf, ' ', here->length); here->dirty = here->changed = 1;
    }
    if (!blank1) {
        doing = "INSERT"; any = new1 = 0;
        if (!format) { lines1(); redraw = heading; memokey = memo1; }
        load(here); touch(here);
        k = record1(); wanted = k == SAVE || (any && k != ESC); redraw = 0; memokey = 0;
        ending(k, wanted);
        if (!wanted) {
            if (here->keyed == 1) here->dirty = 0;
            for (n = r; n < here->count; n++) move1(n + 1, n, s);
            keep(here); shorten(here, here->count - 1); go(here, r);
        }
        wipeall();
    }
    free(s);
}

/* ---------------------------------------------------------------- CREATE name */
#define LINES 2                         /* the first line of the list */
/* a line of 16: name 10, type, width 3, decimals 2 */
static byte columns[] = { 6, 20, 32, 40 }, widths[] = { 10, 1, 3, 2 }, starts1[] = { 0, 10, 11, 14 };
static char *kinds[] = { "Character", "Numeric  ", "Date     ", "Logical  ", "Memo     " };
static int height, wrongat;

static void fieldline(char *s, int k, int from)
{
    char b[8];
    int m, r = LINES + 2 + k - from;

    sprintf(b, "%3d", k + 1); put1(r, 1, b, 3, 0);
    for (m = 0; m < 4; m++) if (m != 1) put1(r, columns[m], s + starts1[m], widths[m], 1);
    for (m = 0; m < 4 && *kinds[m] != s[10]; m++) ;
    if (s[10] == 'M') m = 4;
    put1(r, columns[1], kinds[m], 9, 1);
}
static int number3(char *s, int n) { int v = 0; for (; n; n--, s++) if (isdigit(*s & 255)) v = v * 10 + *s - '0'; return v; }
/* what is wrong with a line, or 0. f: gets it */
static char *linewrong(char *all, int k, struct field *f)
{
    char n[NAME + 1], *s = all + k * 16, *wasp = p;
    int w = number3(s + 11, 3), d = number3(s + 14, 2), j;

    memcpy(n, s, 10); n[10] = 0;
    for (j = 10; j && n[j - 1] == ' '; j--) n[j - 1] = 0;
    p = n; j = isalpha(*n & 255) && name(n) && !*p; p = wasp;
    wrongat = 0;
    if (!j) return "A name: a letter, then letters, digits and _";
    for (j = 0; j < k; j++) if (!memcmp(all + j * 16, s, 10)) return "There is a field with this name";
    wrongat = 2;
    switch (s[10]) {
    case 'C': if (w < 1 || w > 254) return "The width must be 1 to 254"; d = 0; break;
    case 'N': if (w < 1 || w > 19) return "The width must be 1 to 19"; wrongat = 3; if (d && (d > w - 2 || d > 15)) return "Too many decimals for this width"; break;
    case 'D': w = 8; d = 0; break;
    case 'L': w = 1; d = 0; break;
    default: w = 10; d = 0;
    }
    f->name = symbol(n); f->type = s[10]; f->len = w; f->dec = d;
    return 0;
}
static void tell2(char *s) { wipe(rows - 1, 0, rows - 1, cols - 2); put1(rows - 1, 0, s, strlen(s), 0); }

int form(char *file, struct field *f)   /* how many fields, -1: none wanted */
{
    struct get g;
    char *all, *s, mask[12], *e = 0;
    int n = 1, k = 0, c = 0, from = 0, m, key1, redo = 1;

    if (!screened) error(E_PHRASE);
    if (!(all = calloc(FIELDS + 1, 16))) error(E_MEMORY);
    height = rows - LINES - 5;
#define EMPTYLINE(k) (memset(all + (k) * 16, ' ', 16), all[(k) * 16 + 10] = 'C')
    EMPTYLINE(0);
    memset(&g, 0, sizeof g);
    wipeall();
    put1(0, 0, "New table: ", 11, 0); put1(0, 11, file, strlen(file), 0);
    put1(LINES, 1, "  #  Name          Type        Width   Dec", 42, 0);
    put1(rows - 2, 0, "ENTER on an empty name: done   CTRL-U: takes a field away   Type: C N D L M", 75, 0);
    for (;;) {
        if (k < from) { from = k; redo = 1; } else if (k >= from + height) { from = k - height + 1; redo = 1; }
        if (redo) { wipe(LINES + 2, 0, rows - 3, cols - 1); for (m = from; m < n && m < from + height; m++) fieldline(all + m * 16, m, from); redo = 0; }
        s = all + k * 16;
        g.r = LINES + 2 + k - from; g.c = columns[c]; g.type = 'C'; g.n = widths[c];
        memset(mask, c == 0 ? '!' : c == 1 ? '!' : 'n', 12);
        if (c > 1) memset(mask, '#', 12);
        startat = 0;
        do key1 = edit1(&g, s + starts1[c], mask, widths[c]); while (key1 == HELP || key1 == OPTIONS || key1 == PANLEFT || key1 == PANRIGHT);
        if (e) { tell2(""); e = 0; }
        if (key1 == ESC) { n = -1; break; }
        if (c == 1) {
            if (!memchr("CNDLM", s[10], 5) || !s[10]) { bell(); s[10] = 'C'; }
            if (s[10] == 'D') memcpy(s + 11, "  8  ", 5); else if (s[10] == 'L') memcpy(s + 11, "  1  ", 5); else if (s[10] == 'M') memcpy(s + 11, " 10  ", 5);
        }
        if (c > 1) { char b[8]; m = number3(s + starts1[c], widths[c]); if (m) sprintf(b, c == 2 ? "%3d" : "%2d", m); else strcpy(b, "   "); memcpy(s + starts1[c], b, widths[c]); }
        fieldline(s, k, from);
        if (key1 == DELREC) {
            if (n > 1) { memmove(s, s + 16, (n - k - 1) * 16); n--; if (k == n) k--; }
            else EMPTYLINE(0);
            c = 0; redo = 1;
            continue;
        }
        if ((key1 == UP || key1 == PGUP) && k == n - 1 && k && !memcmp(s, "          ", 10)) { n--; k--; c = 0; redo = 1; continue; }
        if (key1 == SAVE || (!c && k == n - 1 && k && (key1 == ENTER || key1 == DOWN) && !memcmp(s, "          ", 10))) {
            if (k == n - 1 && k && !memcmp(s, "          ", 10)) n--;
            for (m = 0; m < n && !(e = linewrong(all, m, f + m)); m++) ;
            if (m == n) break;
            k = m; c = wrongat;
        } else if (key1 == LEFT || key1 == HOME) {
            if (c) { c--; if (c > 1 && s[10] != 'N') c = s[10] == 'C' ? 2 : 1; else if (c == 2 && s[10] != 'C' && s[10] != 'N') c = 1; } else if (k) k--;
        } else if (key1 == UP) { if (k) k--; }
        else if (key1 == DOWN && k < n - 1) k++;
        else if (key1 == PGUP) k = 0;
        else if (key1 == PGDN) k = n - 1;
        else if (c == 0 && !memcmp(s, "          ", 10)) e = "A name: a letter, then letters, digits and _";
        else if (key1 == DOWN || c == 3 || (c == 1 && s[10] != 'C' && s[10] != 'N') || (c == 2 && s[10] == 'C')) {
            if ((e = linewrong(all, k, f + k)) != 0) c = wrongat;
            else { if (k == n - 1) { if (n < FIELDS) { EMPTYLINE(n); n++; k++; redo = 1; } } else k++; c = 0; }
        } else c++;
        if (e) { bell(); tell2(e); }
    }
    free(all);
    wipeall();
    return n;
}
