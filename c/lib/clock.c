/* clock: NitrOS-9 has the time in the first block of memory, at $28, with the ticks that are left of a second, and how many it has */
#include <time.h>
#include <far.h>

int _spare(void);

clock_t clock(void)
{
    static clock_t last = 0;
    static long passed = 0;             /* the midnights */
    unsigned char t[8], b[8];
    long now;

    if (!_spare()) return -1;
    do { farget(0, 0x28, t, 8); farget(0, 0x28, b, 8); } while (b[5] != t[5]);
    now = (t[3] * 3600L + t[4] * 60 + t[5]) * 60 + (t[7] && t[6] <= t[7] ? (t[7] - t[6]) * 60 / t[7] : 0) + passed;
    if (now < last - 1800 * 60L) { passed += 86400L * 60; now += 86400L * 60; }
    return last = now;
}
