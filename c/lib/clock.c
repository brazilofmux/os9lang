/* clock: NitrOS-9 has the time in the first block of memory, at $28, and then the ticks that are left of a second. They go from
 * 60 down to 1; from 50 where the mains have 50 Hz, and then a second's first sixth is missing. Now and then it takes the time from a clock
 * chip: ours goes on from where it was if that is earlier */
#include <time.h>
#include <far.h>

int _spare(void);

clock_t clock(void)
{
    static clock_t last = 0;
    static long passed = 0;             /* the midnights, and what the clock was put back */
    unsigned char t[7], b[7];
    long now;

    if (!_spare()) return -1;
    do { farget(0, 0x28, t, 7); farget(0, 0x28, b, 7); } while (b[5] != t[5]);
    now = (t[3] * 3600L + t[4] * 60 + t[5]) * 60 + (t[6] && t[6] <= 60 ? 60 - t[6] : 0) + passed;
    if (now < last - 1800 * 60L) { passed += 86400L * 60; now += 86400L * 60; }
    if (now < last) { passed += last - now; now = last; }
    return last = now;
}
