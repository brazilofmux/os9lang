/* SCREEN SECTION: showing a screen, and filling it in; DISPLAY and ACCEPT with a place */
#include "cb.h"
#include "edit.h"
#include "screen.h"
#include <os9.h>

static int rows = 0, cols;
static int row = 0, column = 0;         /* behind what was written last */
static uchar front, back;               /* the window's own colours */
static int crt = 0;                     /* how the last ACCEPT ended, as CRT STATUS has it */
static int wasline = 0, wascol = 0;     /* and where the cursor was */
static int curline = 0, curcol = 0;     /* where it shall be at the next one */

static void emit(char *s, int n) { fwrite(s, 1, n, stdout); }
static void emit2(int a, int b) { putchar(a); putchar(b); }

static void go(int r, int c)
{
    putchar(2); emit2(c + 32, r + 32);
}

/* at the end the shell's prompt comes below all */
static void tidy(void) { go(rows - 1, 0); }

static void begin(void)
{
    struct registers r;

    if (rows) return;
    rows = 24; cols = 80; front = 0; back = 2;
    if (_terminal(1)) {                 /* (a file gives no error for these, but nonsense) */
        r.rg_a = 1; r.rg_b = 0x26;      /* SS.ScSiz */
        if (_os9(I_GETSTT, &r) >= 0 && r.rg_x > 9 && r.rg_y > 3) { cols = r.rg_x; rows = r.rg_y; }
        r.rg_a = 1; r.rg_b = 0x96;      /* SS.FBRgs */
        if (_os9(I_GETSTT, &r) >= 0) { front = r.rg_a & 15; back = r.rg_b & 15; }
    }
    atexit(tidy);
}

/* COBOL's numbers of the colours, as a window has them */
static uchar colour[] = { 2, 1, 3, 7, 4, 6, 5, 0 };

static void look(struct place *s, int on)
{
    int k = s->look, f = front, b = back;

    if (s->colours & 15) f = colour[(s->colours & 15) - 1];
    if (s->colours >> 4) b = colour[(s->colours >> 4) - 1];
    if (k & L_HIGH && !(s->colours & 15)) f = b & 1 || !b ? 1 : 5;  /* there is no brighter one: yellow, or blue where the back is white, green, yellow or cyan */
    if (f == b && k & L_HIGH) f = 0;
    if (f != front || b != back) {
        putchar(0x1b); emit2(0x32, on ? f : front);
        putchar(0x1b); emit2(0x33, on ? b : back);
    }
    if (k & L_REVERSE) emit2(0x1f, on ? 0x20 : 0x21);
    if (k & L_UNDER) emit2(0x1f, on ? 0x22 : 0x23);
    if (k & L_BLINK) emit2(0x1f, on ? 0x24 : 0x25);
}

/* n characters at row r and column c. The last place of the window stays free: it would move everything up */
static void put(int r, int c, char *t, int n)
{
    int m;

    while (n > 0 && r < rows) {
        go(r, c);
        m = cols - c; if (m > n) m = n;
        emit(t, r == rows - 1 && c + m == cols ? m - 1 : m);
        t += m; n -= m;
        r++; c = 0;
    }
}

static int originr = 0, originc = 0;     /* where a screen's line 1, column 1 is */

/* where s goes */
static void find(struct place *s)
{
    if (s->kind == S_CLEAR) { s->r = s->c = row = column = 0; return; }
    if (s->how & H_LINEPLUS) row += s->line; else if (s->line > 0) row = originr + s->line - 1;
    if (s->how & H_COLPLUS) column += s->col - 1; else if (s->col > 0) column = originc + s->col - 1; else if (s->line || s->how & H_LINEPLUS) column = originc;
    if (row < 0) row = 0;
    if (column < 0) column = 0;
    while (column >= cols) { column -= cols; row++; }
    if (row >= rows) row = rows - 1;
    s->r = row; s->c = column;
    column += s->size;
}

/* the item as its picture has it, into to */
static void image(struct place *s, char *to)
{
    if (s->from) cb_move(to, s->pic, s->from, s->ff);
    else if (s->kind == S_TO) memset(to, ' ', s->size); else cb_move(to, s->pic, s->p, s->f);
}

static void show(struct place *s)
{
    char *t = s->p, b[256];

    if (s->kind == S_CLEAR) { look(s, 1); putchar(12); look(s, 0); return; }
    if (s->pic) {
        image(s, t = b);
        if (s->how & H_SECURE) memset(t, ' ', s->size);
    }
    look(s, 1);
    if (s->look & L_BELL) putchar(7);
    if (s->how & H_BLANKLINE) { go(s->r, 0); putchar(4); }
    if (s->look & (L_EOL | L_EOS)) { go(s->r, s->c); putchar(s->look & L_EOS ? 11 : 4); }
    put(s->r, s->c, t, s->size);
    look(s, 0);
}

static void display(struct place *s, int n)
{
    int k;

    row = originr; column = originc;
    for (k = 0; k < n; k++) { find(s + k); show(s + k); }
}

/* ---------------------------------------------------------------- the keys */
static int option(int code, char *s)
{
    struct registers r;

    r.rg_a = 0; r.rg_b = SS_OPT; r.rg_x = (unsigned)s;
    return _os9(code, &r) >= 0;
}

enum { K_ENTER = 20, K_DOWN, K_UP, K_HOME, K_PGUP, K_PGDN, K_ESC, K_F0 };        /* F1 is K_F0 + 1 */
static uchar keys[] = { 0, K_UNDO, 0, 0, 0, K_ESC, 0, K_DEL, K_LEFT, K_RIGHT, K_DOWN, 0, K_UP, K_ENTER, 0, 0,
    K_HOME, K_END, K_PGDN, K_PGUP, 0, K_CLEAR, K_INS, 0, K_BACK, K_CLEAREND, K_PGDN, K_ESC, K_PGUP, 0, K_END, 0 };

/* the next key: K_CHAR, with the character in *c, or another of them */
extern void (*cb_idle)(void);             /* see file.h */
static int key(int *c)
{
    struct registers r;
    uchar b;

    fflush(stdout);
    (*cb_idle)();
    r.rg_a = 0; r.rg_x = (unsigned)&b; r.rg_y = 1;
    if (_os9(I_READ, &r) < 0) return K_ESC;
    *c = b;
    if (b >= 0xb0 && b <= 0xb9) return K_F0 + (b == 0xb0 ? 10 : b - 0xb0);        /* ALT and a digit; F1 and F2 are the same as the first two */
    return b < 32 ? keys[b] : b < 127 ? K_CHAR : 0;
}

/* ---------------------------------------------------------------- ACCEPT */
static char *shown = 0;                 /* what is on the screen of the field where the cursor is */

/* What the field shows. cur: the cursor is in it. Then a number shows what is typed: also 0, where the picture suppresses it */
static void drawn(struct place *s, char *to, int cur)
{
    char d[MAXD];
    struct field f;
    int k, n, was;

    if (!ed.number) {
        n = ed_len();
        for (k = 0; k < ed.wide; k++) to[k] = ed.lit[k] ? ed.lit[k] : ' ';
        for (k = 0; k < ed.n; k++) {
            was = k < n ? ed.d[k] : cur ? '_' : ' ';
            if (s->how & H_SECURE && k < n && was != ' ') was = '*';
            to[ed.col[k]] = was;
        }
        return;
    }
    f = *s->pic;
    if (cur) f.flags &= ~BLANKZERO;
    memcpy(d, ed.d, ed.n);
    for (k = 0; k < ed.ints && d[k] == '0'; k++) ;
    was = cur && f.type == F_NED && ed.lead < k;
    if (was) d[ed.lead] = '1';                  /* as a digit that shows */
    cb_put(to, &f, d, ed.neg);
    if (was) to[ed.col[ed.lead]] = '0';
    if (cur && f.type == F_NED) {
        if (ed.point >= 0) to[ed.point] = '.';
        for (k = ed.ints; k < ed.n; k++) to[ed.col[k]] = ed.d[k];
    }
    if (s->how & H_SECURE) for (k = 0; k < s->size; k++) if (to[k] != ' ') to[k] = '*';
}

/* only what has changed is written. all: everything */
static void paint(struct place *s, int cur, int all)
{
    char t[256];
    int a = 0, b = s->size;

    if (b > 255) b = 255;
    memset(t, ' ', b);
    drawn(s, t, cur);
    if (!all) {
        while (a < b && t[a] == shown[a]) a++;
        while (b > a && t[b - 1] == shown[b - 1]) b--;
    }
    if (a < b) {
        memcpy(shown + a, t + a, b - a);
        look(s, 1); put(s->r, s->c + a, t + a, b - a); look(s, 0);
    }
}

static int input(struct place *s) { return s->kind >= S_TO; }

/* what was typed so far is kept for each field: its characters, and for a number the sign behind them */
static int room(struct place *s) { return (s->size < WIDE ? s->size : WIDE) + 1; }

static void enter(struct place *s, char *store, int atend)
{
    ed_field(s->pic);
    memset(ed.d, ed.number ? '0' : ' ', WIDE);
    memcpy(ed.d, store, ed.n);
    ed.neg = store[ed.n];
    ed_enter(atend);
    paint(s, 1, 1);
}

static void leave(struct place *s, char *store)
{
    int n, m;

    if (!ed.number && s->pic->flags & JUST) {
        n = ed_len(); m = ed.n - n;
        if (n && m) { memmove(ed.d + m, ed.d, n); memset(ed.d, ' ', m); ed.end = 0; }
    }
    memcpy(store, ed.d, ed.n);
    store[ed.n] = ed.neg;
    paint(s, 0, 0);
}

/* how each field begins */
static void start(struct place *s, char *store)
{
    char t[WIDE + 1], u[256];
    struct field f;
    int k;

    ed_field(s->pic);
    if (ed.number) {
        memset(store, '0', ed.n);
        store[ed.n] = 0;
        if (s->from || s->kind == S_USING) {
            f.type = F_DISP; f.flags = SIGNED | SEPARATE; f.digits = ed.n; f.size = ed.n + 1; f.scale = s->pic->scale; f.pic = 0;
            if (s->from) cb_move(t, &f, s->from, s->ff); else cb_move(t, &f, s->p, s->f);
            memcpy(store, t, ed.n);
            store[ed.n] = t[ed.n] == '-';
        }
    } else {
        store[ed.n] = 0;
        memset(store, ' ', ed.n);
        if (s->from || s->kind == S_USING) {
            image(s, u);
            for (k = 0; k < ed.n; k++) store[k] = u[ed.col[k]];
        }
    }
    memset(ed.d, ' ', WIDE);
    memcpy(ed.d, store, ed.n);
    ed.neg = store[ed.n]; ed.end = 0;
    paint(s, 0, 1);
}

static void finish(struct place *s, char *store)
{
    struct field f;
    char t[256];
    int k;

    ed_field(s->pic);
    if (ed.number) {
        f.type = F_DISP; f.flags = SIGNED | SEPARATE; f.digits = ed.n; f.size = ed.n + 1; f.scale = s->pic->scale; f.pic = 0;
        store[ed.n] = store[ed.n] ? '-' : '+';
        cb_move(s->p, s->f, store, &f);
        return;
    }
    if (s->size > ed.wide) image(s, t);         /* (only so much of it could be changed) */
    memcpy(t, ed.lit, ed.wide);
    for (k = 0; k < ed.n; k++) t[ed.col[k]] = store[k];
    f = *s->pic; f.type = F_ALNUM; f.flags = 0;
    cb_move(s->p, s->f, t, &f);
}

static int may(struct place *s)
{
    if (s->how & H_REQUIRED && (ed.number ? ed_zero() : !ed_len())) return 0;
    return !(s->how & H_FULL) || ed_isfull();
}

static void accept(struct place *s, int n)
{
    char old[32], raw[32];
    struct place **in;
    char **store, *all;
    int count = 0, total = 0, k, cur = 0, inside = 0, to, v, c, end = -1, atend, israw;

    crt = 8000;
    for (k = 0; k < n; k++) if (input(s + k)) { count++; total += room(s + k); }
    if (!count) return;
    in = (struct place **)malloc(count * sizeof *in);
    store = (char **)malloc(count * sizeof *store);
    all = (char *)malloc(total);
    shown = (char *)malloc(256);
    if (!in || !store || !all || !shown) { fputs("ACCEPT: there is not enough memory\015", stderr); exit(1); }
    israw = option(I_GETSTT, old) && !old[0];
    if (israw) {                        /* each key by itself; BREAK is one, too */
        memcpy(raw, old, 32);
        raw[4] = raw[7] = raw[16] = raw[17] = raw[24] = raw[25] = 0;
        for (k = 9; k < 16; k++) raw[k] = 0;
        option(I_SETSTT, raw);
    }
    for (count = k = 0; k < n; k++) if (input(s + k)) {
        in[count] = s + k; store[count] = all;
        all += room(s + k);
        start(s + k, store[count++]);
    }
    for (k = 0; k < count; k++) if (curline == in[k]->r + 1 && curcol > in[k]->c && curcol <= in[k]->c + in[k]->size) { cur = k; inside = 1; }
    ed_inserting = 0;
    enter(in[cur], store[cur], 0);
    if (inside && !ed.number) while (ed.pos < ed.n - 1 && ed.pos < ed_len() && in[cur]->c + ed.col[ed.pos] + 1 < curcol) ed.pos++;
    while (end < 0) {
        s = in[cur];
        go(s->r, s->c + ed_cursor());
        k = key(&c);
        if (!k) continue;
        to = -1; atend = 0;
        if (k >= K_ENTER) {
            if (k == K_ESC) { end = 2005; break; }
            if (k > K_F0) { end = 1000 + k - K_F0; break; }
            if (k == K_PGUP) { end = 2001; break; }
            if (k == K_PGDN) { end = 2002; break; }
            if (k == K_ENTER) { if (may(s)) end = 0; else putchar(7); continue; }
            to = k == K_HOME ? 0 : k == K_DOWN ? (cur + 1) % count : (cur + count - 1) % count;
        } else {
            if (ed.number && k == K_CHAR && (c < '0' || c > '9')) {
                if (c != '.' && c != '-' && c != '+') { putchar(7); continue; }
                k = c;
            }
            v = ed_key(k, c);
            if (v == E_NO) { if (k == K_CHAR || k > 32) putchar(7); continue; }
            if (v == E_OK || v == E_FULL) paint(s, 1, 0);
            if (v == E_FULL && s->how & H_AUTO) { if (cur + 1 == count) { if (may(s)) end = 0; else putchar(7); continue; } to = cur + 1; }
            if (v == E_PREV) { if (!cur) continue; to = cur - 1; atend = 1; }
            if (v == E_NEXT) { if (cur + 1 == count) continue; to = cur + 1; }
            if (v == E_LAST) { if (cur + 1 == count) continue; to = count - 1; }
        }
        if (to < 0) continue;
        if (!may(s)) { putchar(7); continue; }
        leave(s, store[cur]);
        cur = to;
        enter(in[cur], store[cur], atend);
    }
    curline = curcol = 0;
    wasline = in[cur]->r + 1; wascol = in[cur]->c + ed_cursor() + 1;
    leave(in[cur], store[cur]);
    crt = end;
    go(wasline - 1, wascol - 1);        /* (leave has moved it) */
    if (end != 2005) for (k = 0; k < count; k++) finish(in[k], store[k]);
    fflush(stdout);
    if (israw) option(I_SETSTT, old);
    free(*store); free((char *)store); free((char *)in); free(shown);
}

/* ---------------------------------------------------------------- what the compiler calls */
void cb_origin(int line, int col)       /* for the next one */
{
    if (col == -1) { col = line % 100; line /= 100; }
    originr = line > 0 ? line - 1 : 0; originc = col > 0 ? col - 1 : 0;
}

void cb_screen(struct place *s, int n)
{
    begin();
    display(s, n);
    originr = originc = 0;
}

/* ACCEPT of a screen shows its fields, but not what is around them: a message that the program has put there stays. If the screen was
 * never shown, all of it. Is it something else than Enter that has ended it? */
int cb_accepts(struct place *s, int n)
{
    int k;

    begin();
    for (k = 0; k < n; k++) if (s[k].r < 0) { display(s, n); break; }
    originr = originc = 0;
    accept(s, n);
    return crt != 0;
}

/* CRT STATUS, CURSOR. what: 0 the status, 1 where the cursor was, 2: it shall be there */
void cb_status(char *p, struct field *f, int what)
{
    char d[7];
    struct field g;

    g.type = F_DISP; g.flags = 0; g.scale = 0; g.pic = 0;
    g.size = g.digits = what ? 6 : 4;
    if (what == 2) {
        cb_move(d, &g, p, f);
        d[6] = 0;
        curcol = atoi(d + 3); d[3] = 0;
        curline = atoi(d);
        return;
    }
    if (what) sprintf(d, "%03d%03d", wasline, wascol); else sprintf(d, "%04d", crt);
    cb_move(p, f, d, &g);
}

/* DISPLAY and ACCEPT with a place: what is said there, for the next ones. col -1: line is both, as in AT 0510 */
static struct place at;
static void puts1(char *t, int n)
{
    at.kind = S_TEXT; at.pic = 0; at.size = n; at.p = t;
    find(&at); show(&at);
    at.line = at.col = 0;                       /* the next one behind it */
    at.look &= ~(L_EOL | L_EOS | L_BELL); at.how = 0;
}
void cb_at(int line, int col, int how, int looks, int colours)
{
    begin();
    if (col == -1) { col = line % 100; line /= 100; }
    at.line = line; at.col = col; at.how = how; at.look = looks; at.colours = colours;
    cb_out = puts1;
}
void cb_atend(void) { cb_out = cb_plain; }
void cb_clear(void) { struct place s; s.kind = S_CLEAR; s.look = 0; s.colours = at.colours; find(&s); show(&s); }

int cb_accat(char *p, struct field *f)
{
    static struct field g;
    int k;

    g = *f;
    if (ISNUM(f)) { g.type = F_DISP; g.flags &= SIGNED | SEPARATE | LEADING; g.size = g.digits + (g.flags & SEPARATE ? 1 : 0); if (f->type != F_DISP) g.flags &= SIGNED; }
    else if (f->type == F_GROUP) g.type = F_ALNUM;
    at.kind = S_USING; at.p = p; at.f = f; at.pic = &g; at.size = g.size;
    find(&at);
    if (at.look & (L_EOL | L_EOS)) { go(at.r, at.c); putchar(at.look & L_EOS ? 11 : 4); }
    accept(&at, 1);
    cb_out = cb_plain;
    return crt != 0;
}
