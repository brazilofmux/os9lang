/* Dates: a day is its Julian number, so that .mem files need nothing else. 0 is no date */
#include "xb.h"

i32 daynumber(int y, int m, int d)
{
    static char days[] = { 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31 };
    int a;
    i32 z;

    if (m < 1 || m > 12 || d < 1 || y < 1 || y > 9999) return 0;
    if (d > days[m - 1] + (m == 2 && y % 4 == 0 && (y % 100 || y % 400 == 0))) return 0;
    a = m < 3;
    z = y + 4800 - a;
    m += a ? 9 : -3;
    return d + (153 * m + 2) / 5 + 365 * z + z / 4 - z / 100 + z / 400 - 32045L;
}

void dayof(i32 n, int *ymd)
{
    i32 l, k, i, j;

    if (!n) { ymd[0] = ymd[1] = ymd[2] = 0; return; }
    l = n + 68569L;
    k = 4 * l / 146097L;
    l -= (146097L * k + 3) / 4;
    i = 4000 * (l + 1) / 1461001L;
    l = l - 1461 * i / 4 + 31;
    j = 80 * l / 2447;
    ymd[2] = (int)(l - 2447 * j / 80);
    l = j / 11;
    ymd[1] = (int)(j + 2 - 12 * l);
    ymd[0] = (int)(100 * (k - 49) + i + l);
}

/* SET DATE: the order of day, month and year, and what is between them */
struct form { char *name, order[4], sep; };
struct form forms[] = { { "AMERICAN", "mdy", '/' }, { "ANSI", "ymd", '.' }, { "BRITISH", "dmy", '/' }, { "FRENCH", "dmy", '/' },
    { "GERMAN", "dmy", '.' }, { "ITALIAN", "dmy", '-' }, { "", "", 0 } };

/* a year of two digits is one from SET EPOCH on */
i32 readdate(char *s, int n)
{
    int v[3], k, y = 0, m = 0, d = 0, c;

    for (k = 0; k < 3; k++) {
        v[k] = 0;
        while (n && !isdigit(*s & 255)) { s++; n--; }
        while (n && isdigit(*s & 255)) { if (v[k] < 3000) v[k] = v[k] * 10 + *s - '0'; s++; n--; }
        c = forms[set.date].order[k];
        if (c == 'y') y = v[k]; else if (c == 'm') m = v[k]; else d = v[k];
    }
    if (y < 100) y += set.epoch / 100 * 100 + (y < set.epoch % 100 ? 100 : 0);
    return daynumber(y, m, d);
}

int writedate(i32 day, char *to)
{
    int v[3], k, c;
    char *s = to;

    dayof(day, v);
    for (k = 0; k < 3; k++) {
        if (k) *s++ = forms[set.date].sep;
        c = forms[set.date].order[k];
        if (c != 'y') { if (day) sprintf(s, "%02d", v[c == 'm' ? 1 : 2]); else strcpy(s, "  "); s += 2; }
        else if (!day) { strcpy(s, set.century ? "    " : "  "); s += set.century ? 4 : 2; }
        else { if (set.century) { sprintf(s, "%04d", v[0]); s += 4; } else { sprintf(s, "%02d", v[0] % 100); s += 2; } }
    }
    *s = 0;
    return s - to;
}
