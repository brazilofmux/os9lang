/* The time is that of NitrOS-9's clock: there are no time zones, so gmtime is the same as localtime. It goes from 1970 to 2105 */
#ifndef _TIME_H
#define _TIME_H
#include <stddef.h>
typedef unsigned long time_t;           /* seconds since the beginning of 1970 */
typedef long clock_t;
#define CLOCKS_PER_SEC 60
struct tm { int tm_sec, tm_min, tm_hour, tm_mday, tm_mon, tm_year, tm_wday, tm_yday, tm_isdst; };
time_t time(time_t *t);
clock_t clock(void);                    /* the time that went by, not only that of this program */
double difftime(time_t later, time_t earlier);
time_t mktime(struct tm *t);
struct tm *localtime(const time_t *t);
struct tm *gmtime(const time_t *t);
char *asctime(const struct tm *t);
char *ctime(const time_t *t);
size_t strftime(char *s, size_t n, const char *form, const struct tm *t);
#endif
