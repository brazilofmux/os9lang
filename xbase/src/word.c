/* A text on the screen, to be changed: for memos and MODIFY COMMAND. Lines are broken between words, but only on the screen */
#include "xb.h"
#include "table.h"
#include "screen.h"
#include "get.h"
#include "scope.h"
#include "text.h"
#include "memo.h"
#include "prog.h"

#define MOST 5000                       /* characters */
#define TALL 50
static char *s;                         /* the text; '\n' ends a line */
static int n, max, at, high, top1, goal; /* how many characters, room, where the cursor is; lines on the screen, its first row; the column that UP and DOWN keep */
static int st[TALL + 1];                /* where each line begins */
static byte len1[TALL];                 /* what is on the screen */

static int following(int k)             /* where the line after the one at k begins */
{
    int from = k, blank = 0;

    for (; k < n; k++) {
        if (s[k] == '\n') return k + 1;
        if (k - from == cols - 1) return s[k] == ' ' ? k + 1 : blank ? blank : k;
        if (s[k] == ' ') blank = k + 1;
    }
    return n;
}
static int before(int k)                /* where the line before the one at k begins */
{
    int a, b;

    for (a = k - 1; a > 0 && s[a - 1] != '\n'; a--) ;
    while ((b = following(a)) < k) a = b;
    return a < 0 ? 0 : a;
}

static void line1(int r)
{
    int k = st[r + 1] - st[r], c;
    char *q = s + st[r];

    if (st[r] >= n) k = 0;
    if (k && q[k - 1] == '\n') k--;
    if (k > cols - 1) k = cols - 1;
    for (c = 0; c < k && (q[c] & 255) >= ' '; c++) ;
    if (c == k) { if (k) put1(top1 + r, 0, q, k, 0); }
    else for (c = 0; c < k; c++) put1(top1 + r, c, (q[c] & 255) >= ' ' ? q + c : " ", 1, 0);
    if (len1[r] > k) wipe(top1 + r, k, top1 + r, len1[r] - 1);
    len1[r] = k;
}
static void lines(void)                 /* all, from st[0] on */
{
    int r;

    for (r = 0; r < high; r++) { st[r + 1] = following(st[r]); line1(r); }
}
static int row2(void)                   /* the line with the cursor. It is on the screen afterwards */
{
    int r, k;

    if (at < st[0]) {
        for (k = high / 2, r = 0; r < k || st[0] > at; r++) { if (!st[0]) break; st[0] = before(st[0]); }
        lines();
    }
    for (;;) {
        for (r = 0; r < high; r++) if (at < st[r + 1] || (at == n && st[r + 1] == n && !(n && s[n - 1] == '\n' && st[r] < n))) return r;
        st[0] = st[high / 2]; lines();
    }
}

/* d characters more, or less, at the cursor: the lines are made anew as far as they differ */
static void changed2(int r, int d)
{
    int k, a, b;

    if (r) r--;
    for (k = r; k < high; k++) {
        a = st[k + 1]; b = following(st[k]);
        st[k + 1] = b;
        line1(k);
        if (k > r + 1 && b == a + d) {  /* from here on they only moved */
            for (k++; k < high; k++) st[k + 1] = st[k + 1] + d > n ? n : st[k + 1] + d;
            return;
        }
    }
}
static int put3(int c)
{
    if (n == max) { bell(); return 0; }
    memmove(s + at + 1, s + at, n - at); s[at++] = c; n++;
    return 1;
}
static void away(int k) { memmove(s + at, s + at + k, n - at - k); n -= k; }

static void mode(void) { put1(0, 60, inserting ? "Ins" : "   ", 3, 0); }

#ifdef CHECK
char *onscreen(int r);
static void checked(void)
{
    int k, i, b = st[0], m;

    for (k = 0; k < high; k++) {
        if (st[k] != b) { fprintf(stderr, "line %d begins at %d, not %d\n", k, st[k], b); abort(); }
        b = following(b);
        m = st[k + 1] - st[k]; if (m && s[b - 1] == '\n') m--;
        if (m > cols - 1) m = cols - 1;
        for (i = 0; i < cols - 1; i++) if (onscreen(top1 + k)[i] != (i < m ? s[st[k] + i] : ' ')) { fprintf(stderr, "line %d, %d\n", k, i); abort(); }
    }
    if (at < 0 || at > n || n > max) abort();
}
#endif
int edittext(char *text, int size, int most, char *title)       /* its new length, or -1: ESC, it stays as it was */
{
    int k, r, c, any = 0, all = 0, d;
    byte was = inserting;

    s = text; n = size; max = most; at = 0; goal = -1; inserting = 1;
    wipeall(); memset(len1, 0, sizeof len1);
    top1 = set.menu ? 8 : 2;
    help(2);
    high = rows - 1 - top1; if (high > TALL) high = TALL;
    put1(0, 0, title, strlen(title), 0); mode();
    st[0] = 0; lines();
    for (;;) {
        r = row2(); c = at - st[r];
#ifdef CHECK                            /* (for tests: is the screen as if it were all drawn anew?) */
        checked();
#endif
        place(top1 + r, c > cols - 1 ? cols - 1 : c);
        k = key(); d = 0;
        if (all) { wipe(rows - 1, 0, rows - 1, 60); all = 0; continue; }
        if (k != UP && k != DOWN && k != PGUP && k != PGDN) goal = -1; else if (goal < 0) goal = c;
        switch (k) {
        case LEFT: if (at) at--; break;
        case RIGHT: if (at < n) at++; break;
        case UP: case DOWN: case PGUP: case PGDN:
            c = k == PGUP || k == PGDN ? high - 1 : 1;
            d = st[r];
            for (; c > 0; c--) {
                if (k == UP || k == PGUP) { if (!d) break; d = before(d); }
                else { int e = following(d); if (e == n && !(n && s[n - 1] == '\n' && d < n)) break; d = e; }
            }
            c = following(d); if (c > d && (s[c - 1] == '\n' || c < n)) c--;
            at = d + goal > c ? c : d + goal;
            break;
        case HOME: while (at && (s[at - 1] == ' ' || s[at - 1] == '\n')) at--; while (at && s[at - 1] != ' ' && s[at - 1] != '\n') at--; break;
        case END: while (at < n && s[at] != ' ' && s[at] != '\n') at++; while (at < n && (s[at] == ' ' || s[at] == '\n')) at++; break;
        case PANLEFT: at = st[r]; break;
        case PANRIGHT: at = st[r + 1]; if (at > st[r] && (at < n || s[at - 1] == '\n')) at--; break;
        case INS: inserting = !inserting; mode(); break;
        case BACK: if (!at) break; at--; if (at < st[r]) r = row2();
        case DEL: if (at < n) { away(1); any = 1; changed2(r, -1); } break;
        case DELWORD:
            for (c = at; c < n && s[c] != ' ' && s[c] != '\n'; c++) ;
            while (c < n && s[c] == ' ') c++;
            if (c == at && c < n) c++;
            if ((c -= at) > 0) { away(c); any = 1; changed2(r, -c); }
            break;
        case DELREST:
            at = st[r]; c = st[r + 1] - at;
            if (c > 0) { away(c); any = 1; changed2(r, -c); }
            break;
        case SAVE: inserting = was; wipeall(); return n;
        case ESC:
            if (any) {
                put1(rows - 1, 0, "Leave it as it was? (Y/N)", 25, 0);
                k = key();
                if (k != 'y' && k != 'Y') { wipe(rows - 1, 0, rows - 1, 25); break; }
            }
            inserting = was; wipeall();
            return -1;
        case ENTER:
            if (!inserting && at < n) {
                at = st[r + 1];
                break;
            }
            k = '\n';
        default:
            if (k != '\n' && (k < ' ' || k > 255 || k == 127)) break;
            if (!inserting && at < n && s[at] != '\n' && k != '\n') { s[at++] = k; any = 1; changed2(r, 0); }
            else if (put3(k)) { any = 1; changed2(r, 1); }
            else { put1(rows - 1, 0, "There is no room for more.", 26, 0); all = 1; }
        }
    }
}

static char *space1(int *size)          /* as much as there is */
{
    char *t = 0;

    for (*size = MOST; *size >= 600 && !(t = malloc(*size + 1500)); *size -= 400) ;
    if (t) { free(t); t = malloc(*size); }      /* (some must be left for others) */
    return t;
}
int editmemo(struct area *a, int k)     /* 1: it is another text now */
{
    char title[40], *t;
    int m, l;

    t = space1(&m);
    if (!t) { waitspace("Insufficient memory. (press SPACE)", (struct get *)0); return 0; }
    l = memoload(a, k, t, m);
    if (l < 0) { free(t); waitspace("Memo is too long. (press SPACE)", (struct get *)0); return 0; }
    sprintf(title, "Memo: %s", a->f[k].name->name);
    l = edittext(t, l, m, title);
    if (l >= 0) memostore(a, k, t, l);
    free(t);
    return l >= 0;
}
void modifyfile(char *file, char *ext)  /* MODIFY COMMAND, MODIFY FILE */
{
    char f[80], *t;
    FILE *i;
    int m, l = 0, c = 0, bad = 0;

    if (file) strcpy(f, file); else filename(f, ext);
    lineend();
    if (!*f) error(E_SYNTAX);
    if (!screened) error(E_PHRASE);
    theopen(f, -1);
    t = space1(&m);
    if (!t) error(E_MEMORY);
    if (exists(f)) {
        i = readtext(f);
        while (l < m && (c = nextchar(i)) != EOF) t[l++] = c == '\t' ? ' ' : c;
        fclose(i);
        if (c != EOF) { free(t); error(E_TOOLONG); }
    }
    l = edittext(t, l, m, f);
    if (l >= 0) {
        i = fopen(f, "w");
        if (i) { fwrite(t, 1, l, i); if (l && t[l - 1] != '\n') putc('\n', i); bad = ferror(i); if (fclose(i)) bad = 1; }
        free(t);
        if (!i) error(E_CREATE);
        if (bad) error(E_WRITE);
        forgetunits();
    } else free(t);
}
