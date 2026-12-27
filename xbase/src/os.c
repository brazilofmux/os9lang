/* What NitrOS-9 has to do; and the same for the computer where the tests are run first */
#include "xb.h"
#include "screen.h"
#ifdef OS9
#include <os9.h>

byte terminal1;
static byte stop;
static byte signal[4] = { 0x7c, 0, 0, 0x3b };   /* inc stop; rti */

static int isterminal(int path)
{
    struct registers r;
    char s[32];

    r.rg_a = path; r.rg_b = SS_OPT; r.rg_x = (unsigned)s;
    return _os9(I_GETSTT, &r) >= 0 && !s[0];
}

void initos(void)
{
    struct registers r;

    terminal1 = isterminal(0) && isterminal(1);
    *(byte **)(signal + 1) = &stop;
    r.rg_x = (unsigned)signal; r.rg_u = 0;
    _os9(F_ICPT, &r);
}

void rest(int ticks) { struct registers r; r.rg_x = ticks; _os9(F_SLEEP, &r); }
int pressed(void) { byte s = stop; stop = 0; return s; }
void checkbreak(void) { if (stop) { stop = 0; if (set.escape) { swallow(); error(E_BREAK); } } }
char *_sbrk(int n);
int deep(void) { char c; return &c - _sbrk(0) < 2600; }

/* a line from the terminal, or the file that is there instead. -2: Break */
int getline1(char *to, int n)
{
    int k;

    cooked();
    if (!fgets(to, n, stdin)) {
        if (!stop) return -1;
        stop = 0; clearerr(stdin); *to = 0;
        putchar('\n');
        return -2;
    }
    k = strlen(to);
    if (k && to[k - 1] == '\n') to[--k] = 0;
    if (terminal1 && row < rows - 1) row++;
    return k;
}

/* year from 1900 on, month, day, hour, minute, second */
static void now(byte *t)
{
    struct registers r;

    r.rg_x = (unsigned)t;
    _os9(F_TIME, &r);
}
i32 today(void) { byte t[6]; now(t); return daynumber(1900 + t[0], t[1], t[2]); }
i32 seconds(void) { byte t[6]; now(t); return t[3] * 3600L + t[4] * 60 + t[5]; }
int setfolder(char *name)
{
    struct registers r;

    r.rg_a = 3; r.rg_x = (unsigned)name;
    name[strlen(name) + 1] = 0; name[strlen(name)] = '\n';
    return _os9(I_CHGDIR, &r) >= 0;
}
#else
#include <time.h>
#include <unistd.h>

void rest(int ticks) { usleep(ticks * 2000); }
byte terminal1;
void scrolled(void);
void initos(void) { terminal1 = isatty(0) && isatty(1); }
void checkbreak(void) { }
int deep(void) { return 0; }
int getline1(char *to, int n)
{
    cooked();
    if (!fgets(to, n, stdin)) return -1;
    if (screened && row < rows - 1) row++; else scrolled();
    to[strcspn(to, "\n")] = 0;
    return strlen(to);
}
int setfolder(char *name) { return !chdir(name); }
static struct tm *now(void) { time_t t = time(0); return localtime(&t); }
i32 today(void) { struct tm *t = now(); return daynumber(1900 + t->tm_year, t->tm_mon + 1, t->tm_mday); }
i32 seconds(void) { struct tm *t = now(); return t->tm_hour * 3600L + t->tm_min * 60 + t->tm_sec; }
#endif
