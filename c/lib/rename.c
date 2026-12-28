#include <stdio.h>
#include <string.h>
#include <ctype.h>
#include <errno.h>
#include <os9.h>

#define F_PRSNAM 0x10
#define DIRUPDATE 0x83
#define EBPNAM 215                      /* no good name */

/* the last part of a path, that is a good name: its length, 0: it is none */
static int lastname(const char *s, const char **at)
{
    struct registers r;
    const char *q = strrchr(s, '/');

    *at = q ? q + 1 : s;
    r.rg_x = (unsigned)*at;
    if (!**at || q == s || _os9(F_PRSNAM, &r) < 0 || r.rg_b != strlen(*at) || r.rg_b > 29) return 0;
    return r.rg_b;
}

/* a directory's entry: 29 characters, the last one of the name with bit 7, and the file's sector */
static int is(const char *e, const char *name, int n)
{
    int k;

    for (k = 0; k < n; k++) if (toupper(e[k] & 127) != toupper(name[k] & 127) || (e[k] & 128) != (k == n - 1 ? 128 : 0)) return 0;
    return 1;
}

/* OS-9 has no call for this; its command, which may be on another disk, writes into the directory, too */
int rename(const char *old, const char *new)
{
    struct registers r;
    const char *a, *b;
    char e[32], found[32], dir[FILENAME_MAX];
    int n = lastname(old, &a), m = lastname(new, &b), path, bad = ENOENT;
    unsigned at = 0, where = 0;

    if (!n || !m || a - old >= sizeof dir) { errno = EBPNAM; return -1; }
    if (b != new && (b - new != a - old || memcmp(old, new, a - old))) { errno = EBPNAM; return -1; }
    strcpy(dir, ".");
    if (a != old) { memcpy(dir, old, a - old - 1); dir[a - old - 1] = 0; }
    r.rg_a = DIRUPDATE; r.rg_x = (unsigned)dir;
    if (_os9(I_OPEN, &r) < 0) return -1;
    path = r.rg_a;
    for (; ; at += 32) {
        r.rg_a = path; r.rg_x = (unsigned)e; r.rg_y = 32;
        if (_os9(I_READ, &r) < 0 || r.rg_y != 32) break;
        if (is(e, a, n)) { memcpy(found, e, 32); where = at; if (bad == ENOENT) bad = 0; }
        else if (is(e, b, m)) { bad = EEXIST; break; }
    }
    if (!bad) {
        memset(found, 0, 29); memcpy(found, b, m); found[m - 1] |= 128;
        r.rg_a = path; r.rg_x = 0; r.rg_u = where;
        if (_os9(I_SEEK, &r) < 0) bad = errno;
        r.rg_a = path; r.rg_x = (unsigned)found; r.rg_y = 32;
        if (!bad && _os9(I_WRITE, &r) < 0) bad = errno;
    }
    r.rg_a = path;
    if (_os9(I_CLOSE, &r) < 0 && !bad) bad = errno;
    if (bad) { errno = bad; return -1; }
    return 0;
}
