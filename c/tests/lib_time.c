/* time.h. What this prints was made with another C, with TZ=UTC0 */
#include <stdio.h>
#include <string.h>
#include <time.h>
static void show(struct tm *t)
{
    printf("%d-%d-%d %d:%d:%d w%d y%d\n", t->tm_year, t->tm_mon, t->tm_mday, t->tm_hour, t->tm_min, t->tm_sec, t->tm_wday, t->tm_yday);
}
static void set(struct tm *t, int y, int m, int d, int h, int mi, int s)
{
    t->tm_year = y; t->tm_mon = m; t->tm_mday = d; t->tm_hour = h; t->tm_min = mi; t->tm_sec = s; t->tm_isdst = 0;
}
int main(void)
{
    static unsigned long at[] = { 0, 1, 86399, 86400, 951782399, 951782400, 951868800, 1798329600, 2147483647, 2147483648, 4107542399, 4107542400, 4291747199 };
    static int f[][6] = { { 126, 11, 27, 11, 2, 3 }, { 100, 1, 30, 0, 0, 0 }, { 99, 12, 1, 0, 0, 0 }, { 99, -1, 1, 0, 0, 0 }, { 124, 25, 0, 25, 61, 61 },
        { 90, 0, 1, -1, -1, -1 }, { 72, 2, 0, 0, 0, 0 }, { 200, 2, 0, 0, 0, 0 }, { 100, 0, 32767, 32767, 32767, 32767 }, { 170, -32, -3000, 1, 1, 1 }, { 70, 0, 1, 0, 0, 0 } };
    struct tm t, *p;
    time_t a, b;
    char s[160];
    unsigned long sum = 0;
    int k, n;

    for (k = 0; k < 13; k++) {
        a = at[k];
        p = gmtime(&a); show(p); printf("%s", asctime(p));
        t = *p;
        printf("%d\n", mktime(&t) == a);
    }
    for (k = 0; k < 11; k++) { set(&t, f[k][0], f[k][1], f[k][2], f[k][3], f[k][4], f[k][5]); a = mktime(&t); printf("%lu ", (unsigned long)a); show(&t); }
    /* a year's end and beginning in each of 40 years: the weeks */
    for (k = 70; k < 206; k += 5) for (n = -3; n < 9; n += 5) {
        set(&t, k, 0, n, 13, 5, 9); if (k == 70 && n < 1) continue;
        a = mktime(&t);
        strftime(s, 160, "%a %A %b %B %d %H %I %j %m %M %p %S %U %w %W %x %X %y %Y %% %c", &t); printf("%s\n", s);
    }
    /* many times, there and back */
    for (a = 12345, k = 0; k < 300; k++, a += 14300007L) {
        t = *gmtime(&a); b = mktime(&t);
        if (a != b) printf("%lu %lu\n", (unsigned long)a, (unsigned long)b);
        sum = (sum * 31 + t.tm_yday * 7 + t.tm_wday * 5 + t.tm_mday * 3 + t.tm_mon + t.tm_year + t.tm_hour + t.tm_min + t.tm_sec) & 0xffffffffL;
    }
    printf("%lu\n", sum);
    a = 0; t = *gmtime(&a);
    k = strftime(s, 5, "%Y", &t); n = strftime(s, 4, "%Y", &t);
    printf("%d %d %d\n", k, n, (int)strftime(s, 80, "", &t)); printf("[%s]\n", s);
    printf("%d %d %d\n", (int)strlen(__DATE__), (int)strlen(__TIME__), __TIME__[2] == ':' && __DATE__[3] == ' ' && __DATE__[7] == '2');
    printf("%.0f %.0f %.0f\n", difftime(5, 7), difftime(7, 5), difftime(4000000000UL, 1));
    a = time(&b); p = localtime(&a);
    printf("%d %d %d\n", a == b, p->tm_year > 100, mktime(p) == a);
    printf("%d\n", strcmp(ctime(&a), asctime(localtime(&b))));
    return 0;
}
