/* The screen and the keys. On the CoCo a window of NitrOS-9's; elsewhere a terminal, or, for tests, only a picture of one: with
 * XBASE_KEYS=file what is on the screen goes to that file before each key, and the keys are what comes from the standard input */
#include "xb.h"
#include "screen.h"
#include "table.h"
#ifdef OS9
#include <os9.h>
#endif

int rows = 24, cols = 80, row = 23, lastkey = 0;
byte screened = 0;
static byte raw = 0, bright1 = 0;
static char typedahead[64];
static byte nahead = 0;
static byte colours[4];                 /* + 1: 0 if none was said: front and back, then those of bright */

#ifdef OS9
#define emit(s, n) fwrite(s, 1, n, stdout)
static char old[32];

static int option(int code, char *s)
{
    struct registers r;

    r.rg_a = 0; r.rg_b = SS_OPT; r.rg_x = (unsigned)s;
    return _os9(code, &r) >= 0;
}
void initscreen(void)
{
    struct registers r;

    screened = terminal1;
    if (!screened) return;
    r.rg_a = 1; r.rg_b = 0x26;          /* SS.ScSiz */
    if (_os9(I_GETSTT, &r) >= 0 && r.rg_x > 9 && r.rg_y > 3) { cols = r.rg_x; rows = r.rg_y; }
    row = rows - 1;                     /* nobody says where it is: as at the end of a long listing */
}
/* each key by itself, without echo; only BREAK keeps its meaning */
static void rawkeys(void)
{
    char s[32];
    int k;

    if (raw || !screened || !option(I_GETSTT, old)) return;
    memcpy(s, old, 32);
    s[4] = s[7] = 0;                    /* echo, pause */
    for (k = 9; k < 18; k++) if (k != 17) s[k] = 0;
    s[16] = 0; s[24] = s[25] = 0;       /* CTRL-C; XON, XOFF */
    if (option(I_SETSTT, s)) raw = 1;
}
void cooked(void) { fflush(stdout); if (raw) { raw = 0; option(I_SETSTT, old); } }

/* BREAK comes twice, as a signal and as a key. After the signal: the key goes, with those typed before it */
void swallow(void)
{
    struct registers r;
    char c = 0;

    rawkeys();
    if (raw) while (c != 5) {
        if (!_ready(0)) return;
        r.rg_a = 0; r.rg_x = (unsigned)&c; r.rg_y = 1;
        if (_os9(I_READ, &r) < 0) return;
    }
}

/* what the CoCo's keys are here: 0 to 31 */
static char keys[] = { 0, HOME, PANRIGHT, PGDN, RIGHT, ESC, END, DEL, LEFT, RIGHT, DOWN, 0, UP, ENTER, PANLEFT, OPTIONS,
    HOME, END, PGDN, PGUP, DELWORD, DELREC, INS, SAVE, BACK, DELREST, PGDN, ESC, PGUP, 0, 0, HELP };
static int thekey(int wait)
{
    struct registers r;
    char c;
    int k;

    rawkeys(); fflush(stdout);
    if (screened && wait >= 0) for (;;) {
        if (_ready(0)) break;
        if (pressed()) { swallow(); return ESC; }
        if (wait <= 0) return 0;
        wait -= 6;
        _sleep(6);
    }
    r.rg_a = 0; r.rg_x = (unsigned)&c; r.rg_y = 1;
    if (_os9(I_READ, &r) < 0) { if (pressed()) swallow(); return ESC; }
    k = c & 255;
    if (k == 5) pressed();              /* (the signal was first) */
    if (k == 0xb1) return HELP;
    if (k == 0xb2) return -1;
    return k < 32 ? keys[k] : k;
}
#else
#include <unistd.h>
#include <termios.h>
#include <poll.h>
static char cells[64][256], lit[64][256];
static FILE *trace;
static int tracing, traced;
static struct termios old;

static void emit(char *s, int n)
{
    int k;

    if (!tracing) { fwrite(s, 1, n, stdout); return; }
    for (k = 0; k < n; k++) if (row < rows && column + k < cols) { cells[row][column + k] = s[k]; lit[row][column + k] = bright1; }
}
void initscreen(void)
{
    char *s = getenv("XBASE_KEYS");
    int k;

    if (s && (trace = fopen(s, "w"))) tracing = screened = 1;
    else screened = terminal1;
    if ((s = getenv("XBASE_ROWS"))) rows = atoi(s);
    row = rows - 1;
    for (k = 0; k < 64; k++) memset(cells[k], ' ', 256);
}
#ifdef CHECK
char *onscreen(int r) { return cells[r]; }
#endif
void scrolled(void)
{
    if (!tracing) return;
    memmove(cells[0], cells[1], (rows - 1) * 256); memmove(lit[0], lit[1], (rows - 1) * 256);
    memset(cells[rows - 1], ' ', 256); memset(lit[rows - 1], 0, 256);
}
static void dump(void)
{
    int k, n;

    fprintf(trace, "== %d cursor %d %d\n", ++traced, row + 1, (column < 0 ? 0 : column) + 1);
    for (k = 0; k < rows; k++) { for (n = cols; n && cells[k][n - 1] == ' '; n--) ; fprintf(trace, "%.*s\n", n, cells[k]); }
    fprintf(trace, "-- bright");
    for (k = 0; k < rows; k++) for (n = 0; n < cols; n++) if (lit[k][n] && (!n || !lit[k][n - 1])) { int m = n; while (m < cols && lit[k][m]) m++; fprintf(trace, " %d,%d-%d", k, n, m - 1); }
    fprintf(trace, "\n"); fflush(trace);
}
static void rawkeys(void)
{
    struct termios t;

    if (raw || !terminal1) return;
    tcgetattr(0, &old); t = old;
    t.c_lflag &= ~(ICANON | ECHO); t.c_cc[VMIN] = 1; t.c_cc[VTIME] = 0;
    tcsetattr(0, TCSANOW, &t); raw = 1;
}
void cooked(void) { fflush(stdout); if (raw) { raw = 0; tcsetattr(0, TCSANOW, &old); } }
static int comes(int ms) { struct pollfd f; f.fd = 0; f.events = POLLIN; return poll(&f, 1, ms) > 0; }
static int byte1(void) { unsigned char c; return read(0, &c, 1) == 1 ? c : -1; }
static int thekey(int wait)
{
    int k, n = 0;

    fflush(stdout);
    if (tracing) {
        if (wait >= 0) return 0;
        dump();
        k = byte1();
        if (k < 0) { fprintf(trace, "-- end\n"); fclose(trace); fflush(stdout); _exit(0); }
        fprintf(trace, "-- key %02X\n", k);
        return k == 28 ? HELP : k;
    }
    rawkeys();
    if (wait >= 0 && !comes(wait * 1000 / 60)) return 0;
    k = byte1();
    if (k < 0) return ESC;
    if (k == 127) return BACK;
    if (k == 10) return ENTER;
    if (k != 27 || !terminal1 || !comes(30)) return k;
    k = byte1();
    if (k != '[' && k != 'O') return ESC;
    while ((k = byte1()) >= 0 && (isdigit(k) || k == ';')) n = k == ';' ? n * 100 : n * 10 + k - '0';
    switch (k) {
    case 'A': return UP; case 'B': return DOWN; case 'C': return n ? PANRIGHT : RIGHT; case 'D': return n ? PANLEFT : LEFT;
    case 'H': return n ? OPTIONS : HOME; case 'F': return END; case 'P': return HELP;
    case '~': return n == 2 ? INS : n == 3 ? DEL : n == 5 ? PGUP : n == 6 ? PGDN : n == 1 ? HOME : n == 4 ? END : 0;
    }
    return 0;
}
#endif

void moved1(int n)
{
    if (column < 0) column = 0;
    column += n;
    while (screened && column >= cols) {
        column -= cols;
        if (row < rows - 1) row++;
#ifndef OS9
        else scrolled();
#endif
    }
}
#ifndef OS9
/* what ? writes, on the picture */
void printed(char *s, int n)
{
    int m;

    if (!tracing) return;
    while (n > 0) {
        m = cols - (column < 0 ? 0 : column); if (m > n) m = n;
        if (column < 0) column = 0;
        emit(s, m); moved1(m);
        s += m; n -= m;
    }
}
int picture1(void) { return tracing; }
#endif

void place(int r, int c)
{
    char s[24];

#ifdef OS9
    s[0] = 2; s[1] = c + 32; s[2] = r + 32; fwrite(s, 1, 3, stdout);
#else
    if (!tracing) { sprintf(s, "\033[%d;%dH", r + 1, c + 1); fputs(s, stdout); }
#endif
    row = r; column = c;
}

static void light(int on)
{
#ifdef OS9
    char s[6];

    if (on == bright1) return;
    if (colours[2]) {
        s[0] = s[3] = 0x1b; s[1] = 0x32; s[2] = colours[on ? 2 : 0] - 1; s[4] = 0x33; s[5] = colours[on ? 3 : 1] - 1;
        fwrite(s, 1, 6, stdout);
    } else { s[0] = 0x1f; s[1] = on ? 0x20 : 0x21; fwrite(s, 1, 2, stdout); }
#else
    if (!tracing && on != bright1) fputs(on ? "\033[7m" : "\033[0m", stdout);
#endif
    bright1 = on;
}

/* the last place of the screen stays as it is: writing there would move all of it up */
void put1(int r, int c, char *s, int n, int bright)
{
    if (r >= rows || c >= cols) return;
    if (n > cols - c) n = cols - c;
    if (r == rows - 1 && c + n == cols) n--;
    if (n <= 0) return;
    if (r != row || c != column) place(r, c);
    light(bright && set.intensity);
    emit(s, n); column += n;
    light(0);
    if (column >= cols) { row++; column = -1; }         /* (that is where a window goes) */
}

static void blanks(int r, int c, int n)
{
    static char s[] = "                                ";
    int m;

    if (r == rows - 1 && c + n == cols) n--;
    if (r != row || c != column) place(r, c);
    for (; n > 0; n -= m) { m = n < 32 ? n : 32; emit(s, m); column += m; }
    if (column >= cols) { row++; column = -1; }
}
void wipe(int r, int c, int r2, int c2)
{
    if (r2 >= rows) r2 = rows - 1;
    if (c2 >= cols) c2 = cols - 1;
    for (; r <= r2; r++) if (c <= c2) blanks(r, c, c2 - c + 1);
}
void wipeall(void)
{
#ifdef OS9
    putchar(12);
#else
    int k;
    if (tracing) for (k = 0; k < 64; k++) { memset(cells[k], ' ', 256); memset(lit[k], 0, 256); }
    else fputs("\033[2J\033[H", stdout);
#endif
    row = 0; column = 0;
}

void box(int r, int c, int r2, int c2, int two)
{
    char s[256];
    int k, n;

    if (c2 >= cols) c2 = cols - 1;
    n = c2 - c + 1;
    memset(s, two ? '=' : '-', n);
    if (r != r2 && n > 1) s[0] = s[n - 1] = '+';
    if (n == 1) { for (k = r; k <= r2; k++) put1(k, c, "|", 1, 0); return; }
    put1(r, c, s, n, 0);
    if (r == r2) return;
    for (k = r + 1; k < r2; k++) { put1(k, c, "|", 1, 0); put1(k, c2, "|", 1, 0); }
    put1(r2, c, s, n, 0);
}

void cursor(int on)
{
#ifdef OS9
    char s[2];
    s[0] = 5; s[1] = on ? 0x21 : 0x20; if (screened) fwrite(s, 1, 2, stdout);
#else
    if (!tracing && terminal1) fputs(on ? "\033[?25h" : "\033[?25l", stdout);
#endif
}
void bell(void) { if (set.bell && screened) putchar(7); }

/* SET COLOR TO W+/B,N/W: letters as with a PC; the numbers of a window's first eight colours */
static int colour1(char **s, char *e)
{
    static char names[] = "W\0B\0N\0G\0R\0GR\0RB\0BG\0";         /* white, blue, black, green, red, yellow, magenta, cyan */
    char w[4], *q;
    int n = 0, k;

    while (*s < e && **s != '/' && **s != ',') { if (isalpha(**s & 255) && n < 2) w[n++] = toupper(**s & 255); (*s)++; }
    w[n] = 0;
    for (q = names, k = 0; k < 8; k++, q += strlen(q) + 1) if (n && !strcmp(q, w)) return k + 1;
    return 0;
}
void colour(char *s, int n)
{
    char *e = s + n;
    byte was = colours[0];
    int k;

    if (!n) memset(colours, 0, 4);
    for (k = 0; k < 4 && s < e; k += 2) {
        colours[k] = colour1(&s, e);
        colours[k + 1] = s < e && *s == '/' ? (s++, colour1(&s, e)) : 0;
        if (s < e) s++;
    }
    if (colours[0] && !colours[1]) colours[1] = 3;
    if (colours[2] && !colours[3]) colours[3] = 3;
    if (!colours[0] && (was || colours[2])) { colours[0] = 1; colours[1] = 3; }
    if (!screened || !colours[0]) return;
#ifdef OS9
    bright1 = 1; k = colours[2]; colours[2] = 1; light(0); colours[2] = k;
#endif
}

/* ---------------------------------------------------------------- keys */
void typeahead(char *s, int n)
{
    nahead = 0;
    for (; n > 0 && nahead < sizeof typedahead; n--) typedahead[nahead++] = *s++;
}
int nextkey(void) { return nahead ? *typedahead & 255 : 0; }
int waiting(void)
{
#ifdef OS9
    if (!nahead && screened) { rawkeys(); return _ready(0); }
#else
    if (!nahead && screened && !tracing) { rawkeys(); return comes(0); }
#endif
    return nahead;
}

/* 0: none came. The next one is taken */
int ready(int ticks)
{
    int k;

    if (nahead) { k = *typedahead & 255; memmove(typedahead, typedahead + 1, --nahead); return lastkey = k; }
    if (gates && ticks) settle();       /* the others may use the tables now */
    k = thekey(ticks);
    if (k) lastkey = k;
    return k;
}
int key(void)
{
    int k;

    while (!(k = ready(-1))) ;
    return k;
}
