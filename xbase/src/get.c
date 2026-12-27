/* @ ... SAY ... GET, READ, menus. A field is edited as dBASE III PLUS does it: letters go over what is there */
#include "xb.h"
#include "codes.h"
#include "table.h"
#include "prog.h"
#include "screen.h"
#include "text.h"
#include "get.h"
#include "scope.h"

char *format = 0;                       /* SET FORMAT's file */
static int page1 = 0, wanted1;          /* 0: it is not running; the page it is at, the one that is wanted */
struct get *gets1 = 0;                  /* those that wait for READ */
static struct get *mine = 0;            /* those of the last one */
static struct get *busy1 = 0;           /* those of READs that run */
byte wordless = 0;                      /* HOME and END lead to other fields (BROWSE) */
char delimiter[2] = { ':', ':' };
byte changed1 = 0, inserting = 0;
static int ended1 = 0;                  /* READKEY() */
byte untouched = 0;                     /* 1: ENTER at once ends APPEND; 2: it did */
static struct sym *reads = 0;           /* READVAR() */

static void freelist(struct get **l)
{
    struct get *g;

    while ((g = *l) != 0) { *l = g->next; free(g); }
}
void freegets(void) { freelist(&gets1); freelist(&busy1); }

struct get *newget(int extra)
{
    struct get **l = &gets1, *g = calloc(1, sizeof *g + extra);

    if (!g) error(E_MEMORY);
    while (*l) l = &(*l)->next;
    return *l = g;
}

/* an expression that waits as text */
static struct value *later(char *s)
{
    char *wasp = p, *wasline = theline;
    struct value *v;
    int at;

    p = theline = s;
    at = expression();
    v = run(at);
    mark(at);
    p = wasp; theline = wasline;
    return v;
}
static int says(char *s)                /* a condition */
{
    struct value *v = later(s);
    int k = 0;

    if (NUMERIC(v)) k = real(v) != 0.0; else if (v->t != 'L') error(E_NOTLOGICAL); else k = v->u.l;
    sp--; forgetchars();
    return k;
}

/* ---------------------------------------------------------------- the value of a field */
static struct value *where(struct get *g)
{
    struct value ix[2];

    if (!g->i) return &known(g->name)->v;
    whole(ix, (i32)g->i); if (g->j) whole(ix + 1, (i32)g->j);
    return element(&known(g->name)->v, ix, g->j ? 2 : 1);
}
struct value *getvalue(struct get *g)
{
    struct area *a;

    if (sp == stack + STACK - 1) error(E_DEEP);
    if (g->area) {
        a = areas[g->area - 1];
        if (!a || (g->len = fieldno(a, g->name)) == 255) error(E_FIELD);
        getfield(a, g->len, ++sp);
        g->blank = a->f[g->len].type != 'C' && blankfield(a, g->len);
    } else *++sp = *where(g);
    return sp;
}
static void setget(struct get *g, struct value *v)
{
    struct area *a;

    if (g->area) {
        a = areas[g->area - 1];
        if (!a) error(E_ALIAS);
        putfield(a, fieldno(a, g->name), v);
    } else setvalue(where(g), v);
}

static char *flag1(struct get *g)       /* a logical field: the letter in the table. Y and N stay there as they were typed */
{
    struct area *a = areas[g->area - 1];
    int k = fieldno(a, g->name);

    return a->buf + a->f[k].at;
}

/* part of a field, from the place k on: it goes on below itself */
static void part(struct get *g, char *s, int k, int n, int from)
{
    int w = cols - g->c, m;

    s += from + k; 
    while (n > 0) {
        m = w - k % w; if (m > n) m = n;
        put1(g->r + k / w, g->c + k % w, s, m, 1);
        s += m; k += m; n -= m;
    }
}

static char text1[LONGEST + 8];
/* a value as it is edited: without what a picture only adds. The length; mask (or 0): what may be typed where */
static int plain(struct get *g, struct value *v, char *s, char *mask)
{
    struct pict was;
    int n, b;

    was = g->q;
    g->q.credit = g->q.debit = g->q.paren = g->q.close = g->q.wide = 0;
    if (v->t == 'C') g->q.clear = g->q.left = 0;
    n = formatted(&g->q, v, s);
    if (mask) maskof(&g->q, v, mask);
    if (g->blank && v == sp) for (b = 0; b < n; b++) if (isalnum(s[b] & 255)) s[b] = ' ';       /* a number of a new record */
    g->q = was;
    return n;
}
static int textof(struct get *g, char *s, char *mask)
{
    int k, n;
    struct value *v = getvalue(g);

    if (v->t == 'U' || v->t == 'A') error(v->t == 'U' ? E_VARIABLE : E_TYPE);
    g->type = v->t == 'F' ? 'N' : v->t;
    g->n = plain(g, v, s, mask);
    g->dec = g->type == 'N' ? v->dec : 0;
    if (g->type == 'L' && g->area && !g->blank && ((k = toupper(*flag1(g))) == 'Y' || k == 'N')) for (n = 0; n < g->n; n++) if (isalnum(s[n] & 255)) s[n] = k;
    sp--;
    return g->n;
}
int (*memokey)(struct get *g) = 0;
int memoof(struct get *g)
{
    int k;

    if (!g->area) return -1;
    k = fieldno(areas[g->area - 1], g->name);
    return k >= 0 && areas[g->area - 1]->f[k].type == 'M' ? k : -1;
}
void showget(struct get *g)
{
    int n;

    if (memoof(g) >= 0) { put1(g->r, g->c, "memo", 4, 1); return; }
    n = textof(g, text1, (char *)0);

    if (set.delimiters && !wordless) { put1(g->r, g->c - 1, delimiter, 1, 0); }
    if (g->q.wide && n > g->q.wide) n = g->q.wide;
    part(g, text1, 0, n, 0);
    if (set.delimiters && !wordless) put1(g->r + n / (cols - g->c), g->c + n % (cols - g->c), delimiter + 1, 1, 0);
}

/* ---------------------------------------------------------------- one field */
void (*redraw)(void) = 0;               /* what a message covers (EDIT) */
void insertmark(void)
{
    if ((set.status || wordless) && redraw) (*redraw)();
    else if (set.scoreboard) put1(0, 40, inserting ? "Ins" : "   ", 3, 0);
}

static int allowed(int m, int k, int type)
{
    if (type == 'N') return isdigit(k) || k == '-' || k == '+' || (k == ' ' && m == '#');
    switch (m) {
    case 'D': case '9': return isdigit(k);
    case '#': return isdigit(k) || k == ' ' || k == '-' || k == '+' || k == '.';
    case 'A': return isalpha(k);
    case 'N': return isalnum(k);
    case 'L': return k && strchr("TtFfYyNn", k) != 0;
    case 'Y': return k && strchr("YyNn", k) != 0;
    }
    return 1;
}

static struct get *now;                 /* the field that is edited: its text, places, length, and what of it can be seen */
static char *ntext, *nmask;
static int nlen, nfrom, nwide, npoint;  /* the point of a number, or the length */

static void show1(int a, int b)
{
    if (nwide && b > nfrom + nwide) b = nfrom + nwide;
    if (a < nfrom) a = nfrom;
    if (a < b) part(now, ntext, a - nfrom, b - a, nfrom);
}
/* the next place, the one before; n and -1: there is none */
static int after(int at) { while (++at < nlen && !nmask[at]) ; return at; }
static int before(int at) { while (--at >= 0 && !nmask[at]) ; return at; }
/* going on: the comma of a number that is passed is shown if there is something before it */
static int forward(int at)
{
    int k = at;

    at = after(at);
    if (now->type == 'N' && at < nlen) while (++k < at) if (k != npoint) { ntext[k] = ntext[k - 1] == ' ' ? ' ' : now->q.t[k]; show1(k, k + 1); }
    return at;
}
/* where the piece ends that a place is in: at the next sign of a template that is none */
static int piece(int at)
{
    while (at < nlen && nmask[at]) at++;
    return at;
}
#define EMPTY (now->type == 'L' ? '?' : ' ')
/* what is behind a place moves to it */
static void close1(int at, int from)
{
    int end = piece(at), k;

    for (k = at; k < end; k++) if (nmask[k]) {
        while (from < end && !nmask[from]) from++;
        ntext[k] = from < end ? ntext[from++] : EMPTY;
    }
    show1(at, end);
}
static void blank1(int at) { int k; for (k = at; k < nlen; k++) if (nmask[k]) ntext[k] = EMPTY; else if (now->type == 'N' && k < npoint) ntext[k] = now->q.t[k]; show1(at, nlen); }

static byte touched, begun;              /* something is different; something was typed */
int startat;                     /* the place to begin at; afterwards the one it was left from */

/* s has n places, mask says what may be in each. The key that ended it; 0: it was full */
int edit1(struct get *g, char *s, char *mask, int n)
{
    int k, at, k2, w = cols - g->c, m, dot = g->q.swap ? ',' : '.', number = g->type == 'N', filled = 0;

    begun = 0; now = g; ntext = s; nmask = mask; nlen = n; nfrom = 0; nwide = g->q.wide && g->q.wide < n ? g->q.wide : 0;
    for (npoint = 0; npoint < n && !(number && s[npoint] == dot && !mask[npoint]); npoint++) ;
    if (!number) npoint = n;
    m = nwide ? nwide : n;
    at = startat < 0 || startat >= m ? m - 1 : startat;
    if (!mask[at]) at = startat < 0 ? before(at) : after(-1);
    if (at < 0 || at >= n) return ENTER;
    for (;;) {
        startat = at;
        if (nwide) {
            m = nfrom;
            if (at < nfrom) nfrom = at; else if (at >= nfrom + nwide) nfrom = at - nwide + 1;
            if (m != nfrom) show1(nfrom, nfrom + nwide);
        }
        k2 = at - nfrom; m = g->r + k2 / w; k2 = g->c + k2 % w;
        if (m != row || k2 != column) place(m, k2);
        k = key();
        if (k < 0 || k > 255) k = 0;
        if (k >= ' ' && k < 127) {
            if (number && k == dot) {     /* what was typed is all in front of the point */
                if (at < npoint) {
                    for (m = at, k2 = npoint - 1; k2 >= 0; k2--) if (mask[k2]) { m = m >= 0 ? before(m) : -1; s[k2] = m >= 0 ? s[m] : ' '; }
                    for (k2 = 1; k2 < npoint; k2++) if (!mask[k2]) s[k2] = s[k2 - 1] == ' ' ? ' ' : g->q.t[k2];
                    show1(0, npoint);
                }
                if (at < npoint) at = after(npoint);
                touched = 1;
                if (at < n) continue;
                bell();
                if (!set.confirm) return 0;
                at = before(n); continue;
            }
            m = mask[at];
            if (!allowed(m, k, g->type)) { bell(); continue; }
            if (m == '!' || m == 'L' || m == 'Y') k = toupper(k);
            if (!begun && g->q.first) blank1(at);
            if (s[at] != k || inserting) touched = 1;
            if (inserting && g->type != 'L') {
                m = piece(at);
                for (k2 = m; k2 > at; k2--) if (k2 < m && mask[k2]) s[k2] = s[before(k2)];
                s[at] = k; show1(at, m);
            } else { s[at] = k; show1(at, at + 1); }
            begun = 1;
            m = forward(at);
            if (m < n) { at = m; continue; }
            bell(); filled = 1;
            if (!set.confirm) return 0;
            continue;
        }
        switch (k) {
        case RIGHT:
            m = forward(at);
            if (m >= n) return k;
            at = m; break;
        case LEFT:
            m = before(at);
            if (m < 0) return k;
            at = m; break;
        case HOME:                      /* the word before */
            if (wordless) return k;
            if (before(at) < 0) return k;
            for (m = at - 1; m > 0 && s[m] == ' '; m--) ;
            for (; m > 0 && s[m - 1] != ' '; m--) ;
            if (!mask[m] && (m = before(m)) < 0) return k;
            at = m; break;
        case END:                       /* the next one, or behind the last one; from a blank the last place */
            if (wordless || after(at) >= n) return k;
            for (m = at + 1; m < n && s[m] != ' '; m++) ;
            for (; m < n && s[m] == ' '; m++) ;
            if (m >= n) {
                m = n - 1;
                if (s[at] != ' ') { for (m = n; s[m - 1] == ' '; m--) ; if (m == n) m--; }
            }
            if (!mask[m] && (m = after(m)) >= n) return k;
            at = m; break;
        case BACK:
            m = before(at);
            if (m < 0) { if (nwide) break; return LEFT; }
            at = m;
        case DEL:
            close1(at, at + 1); touched = begun = 1;
            break;
        case DELWORD:
            m = piece(at);
            if (s[at] == ' ') for (k2 = at; k2 < m && s[k2] == ' '; k2++) ;
            else {
                for (k2 = at; k2 < m && s[k2] != ' '; k2++) ;
                if (!at || s[at - 1] == ' ') for (; k2 < m && s[k2] == ' '; k2++) ;      /* a whole word */
            }
            close1(at, k2); touched = begun = 1;
            break;
        case DELREST: blank1(at); touched = 1; break;
        case INS: inserting = !inserting; insertmark(); break;
        case ENTER: if (number && at && !(filled && after(at) >= n)) { blank1(at); touched = 1; } return k;    /* (as in dBASE: what is behind the cursor does not count) */
        case UP: case DOWN: case PGUP: case PGDN: case ESC: case SAVE: case DELREC: case HELP: case OPTIONS: case PANLEFT: case PANRIGHT:
            return k;
        }
    }
}

/* a message until the space bar: as in dBASE no other key takes it away */
void waitspace(char *s, struct get *g)
{
    int r = row, c = column, n = strlen(s), k, r1 = 0, c1 = 39;

    bell();
    if (!set.scoreboard) return;
    if (set.status || wordless) { r1 = rows - 1; c1 = (cols - n) / 2; }
    put1(r1, c1, s, n, 0);
    if (g) { c = g->q.wide && g->q.wide < g->n ? g->q.wide : g->n; r = g->r + c / (cols - g->c); c = g->c + c % (cols - g->c); }
    place(r, c < 0 ? 0 : c);
    while ((k = key()) != ' ' && k != ESC) ;
    wipe(r1, c1, r1, c1 + n - 1);
    if (redraw) (*redraw)(); else insertmark();
}

static int inrange(struct get *g, struct value *v, int behind)
{
    char buf[100], *q = buf;
    struct pict no;
    int k;

    if (!g->ranges) return 1;
    if ((!(g->ranges & 1) || order(v, &g->low) >= 0) && (!(g->ranges & 2) || order(v, &g->high) <= 0)) return 1;
    memset(&no, 0, sizeof no);
    strcpy(q, "RANGE is "); q += 9;
    for (k = 0; k < 2; k++) {
        if (k) { strcpy(q, " to "); q += 4; }
        if (!(g->ranges & (k + 1))) { strcpy(q, "None"); q += 4; continue; }
        *q = 0; { char t[40]; struct value *b = k ? &g->high : &g->low; int n, i; if (NUMERIC(b) && b->dec < g->dec) rescale(b, g->dec); n = text(b, t); for (i = 0; i < n && t[i] == ' '; i++) ; memcpy(q, t + i, n - i); q += n - i; }
    }
    if (q - buf < cols - 53) strcpy(q, " (press SPACE)"); else *q = 0;
    waitspace(buf, behind ? g : (struct get *)0);
    return 0;
}

/* what was typed becomes the value. 0: it is none, 2: it is not in the range */
static int store1(struct get *g, char *s, char *mask, int n, int full)
{
    struct value v;
    char buf[LONGEST + 8];
    int k, m = 0;

    v.len = v.dec = 0; v.t = g->type;
    switch (g->type) {
    case 'C':
        getvalue(g); v = *sp--;
        for (k = 0; k < n; k++) if (mask[k] || !g->q.only) buf[m++] = s[k];
        for (; m < v.len; m++) buf[m] = v.u.s[m];
        if (m > v.len) m = v.len;
        v.len = m; v.u.s = buf;
        break;
    case 'L': for (k = 0; k < n && !mask[k]; k++) ; v.u.l = s[k] == 'T' || s[k] == 'Y' || (s[k] == '?' && !g->area); break;
    case 'D':
        v.u.l = readdate(s, n);
        for (k = m = 0; k < n; k++) if (mask[k]) { if (!isdigit(s[k] & 255)) m |= 1; else m |= 2; }
        if (m & 2 && (m & 1 || !v.u.l)) return 0;
        break;
    default:
        for (k = 0; k < n; k++) {       /* as far as it is a number */
            if (s[k] == (g->q.swap ? ',' : '.')) buf[m++] = '.';
            else if (isdigit(s[k] & 255)) buf[m++] = s[k];
            else if (s[k] == '-' || s[k] == '+') { if (m) break; buf[m++] = s[k]; }
            else if (g->area && s[k] == ' ' && m) break;        /* (a field is read as VAL() does, a variable is not) */
        }
        buf[m] = 0;
        readnumber(buf, m, &v);
        if (g->dec != v.dec) rescale(&v, g->dec);
        for (v.len = k = 0; k < n; k++) if (mask[k] || s[k] == '.' || s[k] == ',') v.len += mask[k] != 0 || s[k] == (g->q.swap ? ',' : '.');
    }
    if (v.t == 'N') part(g, s, 0, plain(g, &v, s, (char *)0), 0);
    if (!inrange(g, &v, v.t == 'N' || full)) return 2;
    if (g->area && !mayedit(areas[g->area - 1])) return 3;
    setget(g, &v);
    if (g->area && v.t == 'L') { if (s[k] == '?' || s[k] == ' ') *flag1(g) = ' '; else if (s[k] == 'Y' || s[k] == 'N') *flag1(g) = s[k]; }
    return 1;
}

void readkey1(int k) { ended1 = k; }
void ending(int k, int changed)
{
    static char codes[] = { LEFT, 0, RIGHT, 1, HOME, 2, END, 3, UP, 4, DOWN, 5, PGUP, 6, PGDN, 7, ESC, 12, SAVE, 14, ENTER, 15, OPTIONS, 33, HELP, 36, PANLEFT, 8, PANRIGHT, 9 };
    int j;

    for (j = 0, ended1 = 15; j < (int)sizeof codes; j += 2) if (codes[j] == k) ended1 = codes[j + 1];
    if (changed) ended1 += 256;
}

void showbusy(void);
/* one field, until a key leads away from it. s and mask are room for its text. special: does what other keys say, or is 0 */
int field1(struct get *g, char *s, char *mask, int (*special)(int k))
{
    int k, n, m, bad;

    if (memoof(g) >= 0) for (;;) {
        place(g->r, g->c);
        k = key();
        if (k == OPTIONS) { if (wordless) return k; if (!memokey) bell(); else if ((*memokey)(g)) changed1 = 1; }
        else if (k == DELREC || k == HELP || k == PANLEFT || k == PANRIGHT) { if (special && !(*special)(k)) return k; }
        else if (k == ESC || k == UP || k == DOWN || k == LEFT || k == RIGHT || k == HOME || k == END || k == ENTER || k == PGUP || k == PGDN || k == SAVE) return k;
    }
    n = textof(g, s, mask);
    if (g->q.wide && n > g->q.wide) part(g, s, 0, g->q.wide, 0);
    for (bad = touched = 0; ; ) {
        k = edit1(g, s, mask, n);
        if (k == DELREC || k == HELP || k == OPTIONS || k == PANLEFT || k == PANRIGHT) {
            m = special ? (*special)(k) : 1;
            if (m == 2) touched = 1;    /* (then the field is stored, too) */
            if (m) continue;
        }
        if (k == ESC || !(touched || bad)) break;
        bad = 1;
        if (touched) {
            m = store1(g, s, mask, n, !k); forgetchars();
            if (m == 3) { n = textof(g, s, mask); showbusy(); break; }
            if (!m) waitspace("Invalid date. (press SPACE)", (struct get *)0);
            changed1 = 1;
            if (m != 1) goto again;
            touched = 0;
        }
        if (!g->valid || says(g->valid)) break;
        if (g->message) { later(g->message); if (sp->t == 'C') { m = sp->len < 40 ? sp->len : 40; memcpy(s, sp->u.s, m); s[m] = 0; waitspace(s, g); } sp--; }
        n = textof(g, s, mask);
again:  if (k != UP && k != DOWN) startat = k == LEFT || (k == HOME && !wordless) ? -1 : 0;
    }
    return k;
}

static struct get *earlier(struct get *l, struct get *g)        /* the one before g, or 0 */
{
    struct get *q = 0;

    for (; l != g; l = l->next) q = l;
    return q;
}

/* the fields that wait, from the one with this number on (-1: the last one). They go away, if keep1 is 0. The key that ended it */
void showbusy(void) { struct get *g; for (g = mine; g; g = g->next) showget(g); }
int reading(int keep1, int first, int (*special)(int k))
{
    struct get *l = gets1, *g, **end;
    char *s, *mask;
    struct sym *was = reads;
    struct get *mine0 = mine;
    int k = ENTER;

    if (!l) { k = key(); ending(k, 0); return k; }
    gets1 = 0; mine = l;
    for (end = &busy1; *end; end = &(*end)->next) ;             /* (after an error they go away with those) */
    *end = l;
    s = room1(LONGEST + 8); mask = room1(LONGEST + 8);
    changed1 = 0;
    for (g = l; first && g->next; first--) g = g->next;
    while (g) {
        sp = base; forgetchars();
        reads = g->name;
        if (!g->when || says(g->when)) {
            k = field1(g, s, mask, special);
            if (k == ESC || k == SAVE || k == PGUP || k == PGDN) break;
            if (untouched && k == ENTER && g == l && !startat && !changed1) { untouched = 2; break; }
        }
        if (k != UP && k != DOWN) startat = 0;
        if (k == UP || k == LEFT || k == HOME) {
            if (k != UP) startat = -1;
            g = earlier(l, g);
        } else g = g->next;
    }
    reads = was; mine = mine0;
    ending(k, k == SAVE || (changed1 && k != ESC));
    for (end = &busy1; *end != l; end = &(*end)->next) ;
    *end = 0;
    if (keep1) gets1 = l; else freelist(&l);
    return k;
}

static void read2(void)
{
    int k = word("SAVE"), n, all, any = 0;

    skip(); if (*p) wrong(E_PHRASE, p);
    if (page1) { page1++; return; }
    if (!screened) { freegets(); return; }
    startat = 0;
    if (format) for (n = 1; ; ) {
        all = formatpage(n);
        if (!gets1 && n > 1) break;     /* (a READ at the end of the file) */
        k = reading(0, 0, (int (*)(int))0); any |= changed1;
        if (k == ESC || k == SAVE) break;
        if (k == UP || k == LEFT || k == HOME || k == PGUP) { if (n > 1) n--; else if (k != PGUP) break; }
        else if (n < all) n++; else break;
        startat = 0;
    } else { reading(k, 0, (int (*)(int))0); return; }
    ending(k, k == SAVE || (any && k != ESC));
}

/* READ; then the cursor is on the last line but one, as in dBASE, also if there was nothing to read */
void read1(void)
{
    int was = page1;

    read2();
    if (screened && !was) place(rows - 2, 0);
}

/* ---------------------------------------------------------------- @ */
static int coordinate(int limit)
{
    int k;

    eval('N'); k = integer(sp); sp--;
    if (k < 0 || k >= limit) error(E_SCREEN);
    return k;
}
static void comma(void) { skip(); if (*p != ',') wrong(E_SYNTAX, p); p++; }

/* an expression that is needed later: its text */
static char *kept1(int *n)
{
    char *s;
    int at;

    skip(); s = p;
    at = expression(); mark(at);
    *n = p - s;
    return s;
}

static struct prompt { struct prompt *next; byte r, c, n, m; char s[1]; } *prompts = 0;
static int nprompts = 0;
static void freeprompts(void) { struct prompt *q; while ((q = prompts) != 0) { prompts = q->next; free(q); } nprompts = 0; }

/* SET FORMAT TO file: its @ commands are a screen, or several, with READ between them. It runs anew for each */
void setformat(char *file)
{
    if (format) { free(format); format = 0; }
    if (!file) return;
    if (!exists(file)) error(E_NOFILE);
    if (!(format = malloc(strlen(file) + 1))) error(E_MEMORY);
    strcpy(format, file);
}
int formatpage(int n)                   /* shows page n, from 1 on. How many there are */
{
    int k;

    freegets(); wipeall();
    page1 = 1; wanted1 = n;
    callfile(format);
    k = page1; page1 = 0;
    return k;
}
void screentidy(void) { editlost(); page1 = 0; redraw = 0; memokey = 0; wordless = untouched = 0; }     /* after an error */

void atcommand(void)
{
    int r, c, r2, c2, n, k, nf = 0, np = 0, done = 0, nv = 0, nw = 0, nm = 0, i = 0, j = 0, area;
    struct value *say = 0, low, high;
    char *f = "", *s = "", *v = "", *w = "", *m = "", *was, buf[LONGEST + 8], nm1[NAME + 1];
    struct pict q;
    struct get *g;
    struct sym *name1;
    struct area *a;

    if (page1 && page1 != wanted1) { p += strlen(p); return; }
    r = coordinate(device ? 32000 : rows);
    comma(); c = coordinate(device ? 255 : cols); skip();
    if (*p == ',') { p++; goto sides; } /* @ 1, 2, 3, 4 BOX: a frame */
    if (word("CLEAR")) {
        r2 = rows - 1; c2 = cols - 1;
        if (word("TO")) { r2 = coordinate(rows); comma(); c2 = coordinate(cols); }
        lineend(); wipe(r, c, r2, c2); place(r, c);
        return;
    }
    if (word("TO")) {
sides:
        r2 = coordinate(rows); comma(); c2 = coordinate(cols);
        k = word("DOUBLE");
        if (word("CLEAR")) { lineend(); wipe(r, c, r2, c2); return; }
        if (word("BOX")) { eval('C'); k = sp->len && (*sp->u.s & 255) == 201; }
        lineend();
        if (r2 < r || c2 < c) error(E_SCREEN);
        box(r, c, r2, c2, k);
        return;
    }
    if (word("PROMPT")) {
        struct prompt *t, **e = &prompts;
        say = eval('C'); n = say->len;
        if (word("MESSAGE")) { m = eval('C')->u.s; nm = sp->len; }
        lineend();
        if (!(t = malloc(sizeof *t + n + nm))) error(E_MEMORY);
        while (*e) e = &(*e)->next;
        *e = t; t->next = 0; t->r = r; t->c = c; t->n = n; t->m = nm; memcpy(t->s, say->u.s, n); memcpy(t->s + n, m, nm);
        nprompts++;
        put1(r, c, t->s, n, 0);
        return;
    }
    if (word("SAY")) {
        say = eval(0);
        for (;;) {
            if (word("PICTURE")) { s = eval('C')->u.s; np = sp->len; }
            else if (word("FUNCTION")) { f = eval('C')->u.s; nf = sp->len; }
            else break;
        }
        skip(); was = p;
        if (*p && !word("GET")) wrong(E_PHRASE, p);
        p = was;
        picture(&q, f, nf, s, np);
        n = formatted(&q, say, buf);
        if (device) paperat(r, c, buf, n);
        else if (screened) { for (k = 0; k < n; k += nf) { nf = cols - c; if (nf > n - k) nf = n - k; put1(r, c, buf + k, nf, 0); c += nf; if (c >= cols) { r++; c = 0; if (r >= rows) break; } } }
        else { while (r > row || column < 0) { newline(); if (row >= r) break; } if (c < column) newline(); while (column < c) out(" ", 1); row = r; out(buf, n); c = column; }
        done = 1; nf = np = 0; s = f = "";
        if (*p) c++;
    }
    if (word("GET")) {
        if (r >= rows || c >= cols) error(E_SCREEN);
        area = 0; name1 = 0; low.t = high.t = 0;
        skip(); was = p;
        if (!name(nm1)) wrong(E_SYNTAX, p);
        a = here;
        if (*p == '-' && p[1] == '>') {
            if (!strcmp(nm1, "M")) { a = 0; p += 2; }
            else { a = aliased(symbol(nm1)); p += 2; }
            if (!name(nm1)) wrong(E_SYNTAX, p);
            name1 = symbol(nm1);
            if (a && fieldno(a, name1) < 0) error(E_FIELD);
        } else name1 = symbol(nm1);
        if (a && fieldno(a, name1) >= 0) area = a->no + 1;
        else { a = 0; if (!name1->v) wrong(E_VARIABLE, was); }
        skip();
        if (!a && *p == '[') {
            n = mark(-1); k = indexes(); put(K_END);
            run(n); mark(n);
            i = integer(sp - k + 1); if (k == 2) j = integer(sp);
            sp -= k;
        }
        for (;;) {
            if (word("PICTURE")) { s = eval('C')->u.s; np = sp->len; }
            else if (word("FUNCTION")) { f = eval('C')->u.s; nf = sp->len; }
            else if (word("VALID")) v = kept1(&nv);
            else if (word("WHEN")) w = kept1(&nw);
            else if (word("MESSAGE")) m = kept1(&nm);
            else if (word("ERROR")) m = kept1(&nm);
            else if (word("RANGE")) {
                skip(); if (*p != ',') low = *eval(0);
                skip(); if (*p == ',') { p++; skip(); if (*p) high = *eval(0); }
            } else break;
        }
        lineend();
        if (low.t == 'C' || high.t == 'C') error(E_TYPE);
        if (!screened || device) return;
        n = (nf ? nf + 1 : 0) + np + nv + nw + nm + 8;
        g = newget(n);
        g->name = name1; g->area = area; g->r = r; g->c = c; g->i = i; g->j = j;
        was = (char *)(g + 1);
        memcpy(was, s, np);
        picture(&g->q, f, nf, was, np);
        was += np;
        if (nv) { g->valid = was; memcpy(was, v, nv); was += nv; *was++ = 0; }
        if (nw) { g->when = was; memcpy(was, w, nw); was += nw; *was++ = 0; }
        if (nm) { g->message = was; memcpy(was, m, nm); was += nm; *was++ = 0; }
        if (low.t) { g->low = low; g->ranges |= 1; }
        if (high.t) { g->high = high; g->ranges |= 2; }
        if (set.delimiters) g->c++;
        showget(g);
        return;
    }
    lineend();
    if (!done && screened && !device) { wipe(r, c, r, cols - 1); place(r, c); }
}

/* ---------------------------------------------------------------- menus */
void menuto(void)
{
    struct sym *s;
    struct value *e, v;
    struct prompt *q;
    int k = 1, j, c, c2;

    if (!word("TO")) wrong(E_SYNTAX, p);
    e = target(&s); lineend();
    if (!screened || !prompts) { freeprompts(); whole(&v, 0L); setto(s, e, &v); return; }
    if (s->v) { struct value *o = e ? e : &s->v->v; if (NUMERIC(o)) { k = real(o) >= 1.0 && real(o) <= nprompts ? integer(o) : 1; } }
    cursor(0);
    for (;;) {
        for (q = prompts, j = 1; j < k; j++) q = q->next;
        put1(q->r, q->c, q->s, q->n, 1);
        if (set.message) { wipe(set.message, 0, set.message, cols - 1); put1(set.message, 0, q->s + q->n, q->m, 0); }
        c = key();
        put1(q->r, q->c, q->s, q->n, c == ENTER || c == PGUP || c == PGDN);
        if (c == ENTER || c == PGUP || c == PGDN) break;
        if (c == ESC) { k = 0; break; }
        if (c == UP || c == LEFT) { if (k > 1) k--; else if (set.wrap) k = nprompts; }
        else if (c == DOWN || c == RIGHT) { if (k < nprompts) k++; else if (set.wrap) k = 1; }
        else if (c == HOME) k = 1;
        else if (c == END) k = nprompts;
        else if (c > ' ') {
            for (j = 1, q = prompts; q; q = q->next, j++) { c2 = q->n ? *q->s & 255 : 0; if (toupper(c2) == toupper(c)) break; }
            if (q) { k = j; put1(q->r, q->c, q->s, q->n, 1); break; }
        }
    }
    cursor(1);
    freeprompts();
    whole(&v, (i32)k); setto(s, e, &v);
}

void keyboard(void)                     /* KEYBOARD text: as if it were typed */
{
    struct value *v = eval('C');

    lineend();
    typeahead(v->u.s, v->len);
}

int screenfunction(int f, struct value *a, int n)
{
    struct pict q;
    char *s;
    int k;
    i32 w;

    switch (f) {
    case F_TRANSFORM:
        picture(&q, "", 0, a[1].u.s, a[1].len);
        s = room(LONGEST);
        k = formatted(&q, a, s);
        top = s + k;
        result(s, k);
        break;
    case F_PROW: whole(a, (i32)prow); a->len = 5; break;
    case F_PCOL: whole(a, (i32)pcol); a->len = 5; break;
    case F_ROW: whole(a, (i32)row); break;
    case F_COL: whole(a, column < 0 ? 0L : (i32)column); break;
    case F_MAXROW: whole(a, (i32)rows - 1); break;
    case F_MAXCOL: whole(a, (i32)cols - 1); break;
    case F_LASTKEY: whole(a, (i32)lastkey); break;
    case F_NEXTKEY: whole(a, (i32)nextkey()); break;
    case F_READKEY: whole(a, (i32)ended1); a->len = 3; break;
    case F_READVAR: s = reads ? reads->name : ""; result(s, strlen(s)); break;
    case F_UPDATED: a->t = 'L'; a->len = a->dec = 0; a->u.l = ended1 >= 256; break;
    case F_ISCOLOR: a->t = 'L'; a->len = a->dec = 0; a->u.l = 1; break;
    case F_INKEY:
        if (n) { w = (i32)(real(a) * 60.0); k = w <= 0 ? key() : ready(w > 32000L ? 32000 : (int)w); }
        else k = ready(0);
        whole(a, (i32)k);
        break;
    default: return 0;
    }
    return 1;
}
