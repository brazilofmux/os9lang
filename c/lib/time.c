/* Dates and times. An int has 16 bits, so seconds and days are longs */
#include <time.h>
#include <string.h>
#include <os9.h>
#define DAY 86400L
#define LAST 49673L                     /* the days until 2106 */

static char days[] = "SunMonTueWedThuFriSat", months[] = "JanFebMarAprMayJunJulAugSepOctNovDec";
static int before[] = { 0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334, 366 };

static int leap(int y) { return y % 4 == 0 && (y % 100 || y % 400 == 0); }
/* the days from the beginning of 1970 to that of year y, and in a year to that of month m */
static long yearday(long y) { y--; return 365 * (y - 1969) + y / 4 - y / 100 + y / 400 - 477; }
static int monthday(int y, int m) { return before[m] + (m > 1 && m < 12 && leap(y)); }

struct tm *localtime(const time_t *at)
{
    static struct tm t;
    long d = *at / DAY, s = *at % DAY;
    int y = 1970 + (int)(d / 366), m = 0;

    t.tm_hour = s / 3600; s %= 3600;
    t.tm_min = (int)s / 60; t.tm_sec = (int)s % 60;
    t.tm_wday = (d + 4) % 7;
    while (yearday(y + 1L) <= d) y++;
    t.tm_year = y - 1900;
    t.tm_yday = d - yearday(y);
    while (m < 11 && monthday(y, m + 1) <= t.tm_yday) m++;
    t.tm_mon = m;
    t.tm_mday = t.tm_yday - monthday(y, m) + 1;
    t.tm_isdst = 0;
    return &t;
}

struct tm *gmtime(const time_t *at) { return localtime(at); }

/* what is too large or too small goes on to the next field */
time_t mktime(struct tm *t)
{
    long s = t->tm_hour * 3600L + t->tm_min * 60L + t->tm_sec, y = t->tm_year + 1900L, d;
    int m = t->tm_mon % 12;
    time_t at;

    y += t->tm_mon / 12;
    if (m < 0) { m += 12; y--; }
    if (y < 1) return (time_t)-1;
    d = s / DAY; s %= DAY;
    if (s < 0) { s += DAY; d--; }
    d += yearday(y) + before[m] + t->tm_mday - 1;
    if (m > 1 && y % 4 == 0 && (y % 100 || y % 400 == 0)) d++;
    if (d < 0 || d >= LAST) return (time_t)-1;
    at = (time_t)d * DAY + s;
    *t = *localtime(&at);
    return at;
}

time_t time(time_t *to)
{
    unsigned char b[6];
    struct tm t;
    time_t at;

    _now(b);
    t.tm_year = b[0]; t.tm_mon = b[1] - 1; t.tm_mday = b[2];
    t.tm_hour = b[3]; t.tm_min = b[4]; t.tm_sec = b[5];
    at = mktime(&t);
    if (to) *to = at;
    return at;
}

double difftime(time_t later, time_t earlier) { return later >= earlier ? (double)(later - earlier) : -(double)(earlier - later); }

static char *full[] = { "Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "January", "February", "March", "April",
    "May", "June", "July", "August", "September", "October", "November", "December" };

/* n digits of v, or a blank for the first if it is 0 and fill is ' ' */
static char *digits(char *p, int v, int n, int fill)
{
    char *q = p + n;

    while (q > p) { *--q = v % 10 + '0'; v /= 10; }
    if (*p == '0') *p = fill;
    return p + n;
}

size_t strftime(char *s, size_t n, const char *form, const struct tm *t)
{
    char *p = s, *q, *e, b[32], *w;
    int k, c;

    for (; (c = *form) != 0; form++) {
        q = e = b;
        if (c != '%') *e++ = c;
        else switch (c = *++form) {
        case 0: form--; break;
        case 'a': case 'A': q = full[t->tm_wday]; e = q + (c == 'a' ? 3 : strlen(q)); break;
        case 'b': case 'B': q = full[t->tm_mon + 7]; e = q + (c == 'b' ? 3 : strlen(q)); break;
        case 'c':
            memcpy(b, days + 3 * t->tm_wday, 3); b[3] = b[7] = ' '; memcpy(b + 4, months + 3 * t->tm_mon, 3);
            e = digits(b + 8, t->tm_mday, 2, ' '); *e++ = ' ';
            e = digits(e, t->tm_hour, 2, '0'); *e++ = ':'; e = digits(e, t->tm_min, 2, '0'); *e++ = ':';
            e = digits(e, t->tm_sec, 2, '0'); *e++ = ' '; e = digits(e, t->tm_year + 1900, 4, '0');
            break;
        case 'd': e = digits(b, t->tm_mday, 2, '0'); break;
        case 'H': e = digits(b, t->tm_hour, 2, '0'); break;
        case 'I': k = t->tm_hour % 12; e = digits(b, k ? k : 12, 2, '0'); break;
        case 'j': e = digits(b, t->tm_yday + 1, 3, '0'); break;
        case 'm': e = digits(b, t->tm_mon + 1, 2, '0'); break;
        case 'M': e = digits(b, t->tm_min, 2, '0'); break;
        case 'p': q = t->tm_hour < 12 ? "AM" : "PM"; e = q + 2; break;
        case 'S': e = digits(b, t->tm_sec, 2, '0'); break;
        case 'U': e = digits(b, (t->tm_yday + 7 - t->tm_wday) / 7, 2, '0'); break;
        case 'w': e = digits(b, t->tm_wday, 1, '0'); break;
        case 'W': e = digits(b, (t->tm_yday + 7 - (t->tm_wday + 6) % 7) / 7, 2, '0'); break;
        case 'x': e = digits(b, t->tm_mon + 1, 2, '0'); *e++ = '/'; e = digits(e, t->tm_mday, 2, '0'); *e++ = '/';
            e = digits(e, t->tm_year % 100, 2, '0'); break;
        case 'X': e = digits(b, t->tm_hour, 2, '0'); *e++ = ':'; e = digits(e, t->tm_min, 2, '0'); *e++ = ':';
            e = digits(e, t->tm_sec, 2, '0'); break;
        case 'y': e = digits(b, t->tm_year % 100, 2, '0'); break;
        case 'Y': e = digits(b, t->tm_year + 1900, 4, '0'); break;
        case 'Z': break;                /* (none) */
        default: *e++ = c;
        }
        k = e - q;
        if ((size_t)k >= n) return 0;
        memcpy(p, q, k); p += k; n -= k;
    }
    if (!n) return 0;
    *p = 0;
    return p - s;
}

char *asctime(const struct tm *t)
{
    static char s[26];

    strftime(s, 26, "%c\n", t);
    return s;
}

char *ctime(const time_t *at) { return asctime(localtime(at)); }
