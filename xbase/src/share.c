/* Tables that several processes have open at once (SET EXCLUSIVE OFF).
 *
 * The gate: whoever reads or writes a shared table first locks all of the .dbf, for a moment: until a key is waited for, or for some
 * statements of a program. A number in the header, from byte 16 on, is another one after each change, so everybody knows if what is in
 * the cache is still true. All shared tables are locked together, or none, so two processes cannot wait for each other.
 *
 * RLOCK() and FLOCK() lock a byte for each record, or all of it, in a file beside the table, .lck. So a record that is locked can be read
 * by the others. NitrOS-9 keeps one lock for each open file, and it is gone when the process ends */
#include "xb.h"
#include "table.h"
#include "ndx.h"
#include "memo.h"
#include "codes.h"

byte nshared = 0, gates = 0;            /* how many are shared; for how many statements they are still ours */
byte neterr = 0, soft = 0;              /* NETERR(); a program goes on after an E_INUSE from here */
byte openas = 0;                        /* for the next table: 1: shared, 2: alone, 0: as SET EXCLUSIVE says */

static i32 low4(char *s) { return (i32)(s[3] & 127) << 24 | (i32)(s[2] & 255) << 16 | (i32)(s[1] & 255) << 8 | (s[0] & 255); }
i32 versionof(char *head) { return low4(head + 16); }

/* the others may have changed it */
void refresh(struct area *a)
{
    char h[20];
    int k;
    i32 v;

    diskraw(a->file, 0L, h, 20);
    v = versionof(h);
    if (v == a->version) return;
    a->version = v; a->count = low4(h + 4);
    diskforget(a->file);
    if (a->memo == 2) { diskforget(a->memofile); memoagain(a); }
    for (k = 0; k < a->nix; k++) { diskforget(a->ix[k]->file); indexfresh(a->ix[k]); }
    a->block = 0; a->loaded = 0;
    if (a->eof || a->rec > a->count) { a->eof = 1; a->rec = a->count + 1; a->place = a->head + a->count * a->length; }
}

/* what reading left locked, and the table itself */
void letothers(struct area *a)
{
    int k;

    for (k = 0; k < a->nix; k++) diskunlock(a->ix[k]->file);
    if (a->memo == 2) diskunlock(a->memofile);
    diskunlock(a->file);
}

void opengate(void)
{
    int k, tries, first;
    struct area *a;

    for (tries = 0; ; tries++) {
        for (first = 1, k = 0; k <= AREAS; k++) if ((a = areas[k]) != 0 && a->shared) {
            if (!disklock(a->file, -1L, first ? 60 : 1)) break;
            first = 0;
        }
        if (k > AREAS) break;
        while (k--) if ((a = areas[k]) != 0 && a->shared) diskunlock(a->file);
        checkbreak();
        if (tries == 15) error(E_INUSE);
        if (!first) rest(3);
    }
    gates = 100;
    for (k = 0; k <= AREAS; k++) if ((a = areas[k]) != 0 && a->shared) refresh(a);
}

/* only settle calls this: all is written */
void shutgate(void)
{
    int k;
    struct area *a;

    for (k = 0; k <= AREAS; k++) if ((a = areas[k]) != 0 && a->shared) { a->loaded = 0; letothers(a); }
    gates = 0;
}

/* RUN: another program may want to read what is ours alone. on: ours again */
void lend(int on)
{
    int k, n;
    struct area *a;

    for (k = 0; k <= AREAS; k++) if ((a = areas[k]) != 0 && !a->shared) {
        if (!on) {
            lentmark(a->file, 1); letothers(a);
            continue;
        }
        for (n = 0; !disklock(a->file, -1L, 60); ) if (++n == 15) error(E_INUSE);
        lentmark(a->file, 0);
    }
}

/* ---------------------------------------------------------------- locks */
static int lock1(struct area *a, i32 n)         /* record n, or all: -1. What was locked before is not any more */
{
    a->locked = 0; a->flocked = 0;
    if (a->lock < 0) return 0;
    diskgrow(a->lock, n < 0 ? 256L : (n | 255) + 1);
    if (!disklock(a->lock, n, 1)) { diskunlock(a->lock); return 0; }
    if (n < 0) a->flocked = 1; else a->locked = n;
    return 1;
}

int lockrecord(struct area *a)
{
    if (!a->shared) return 1;
    GATE;
    if (a->stale) resolve(a);
    if (a->flocked) return 1;
    if (a->eof) { unlock1(a); return 1; }
    return lock1(a, a->rec);
}
int locknew(struct area *a) { return !a->shared || a->flocked || lock1(a, a->count + 1); }
static int lockfile(struct area *a)
{
    if (!a->shared || a->flocked) return 1;
    GATE;
    return lock1(a, -1L);
}
void unlock1(struct area *a)
{
    if (a->shared && a->lock >= 0 && (a->locked || a->flocked)) diskunlock(a->lock);
    a->locked = 0; a->flocked = 0;
}

int owns(struct area *a) { return !a->shared || a->flocked || a->locked == a->rec; }
void mustown(struct area *a) { if (!owns(a)) error(E_NOTLOCKED); }
void alone(struct area *a) { if (a->shared) error(E_EXCLUSIVE); }

/* a command that changes many records locks the file as long as it runs */
static struct area *whole2 = 0;
static i32 had;
void lockall(struct area *a)
{
    if (!a->shared || a->flocked) return;
    had = a->locked;
    if (!lockfile(a)) { if (had) lock1(a, had); error(E_INUSE); }
    whole2 = a;
}
void giveback(void)
{
    struct area *a = whole2;

    whole2 = 0;
    if (a) { unlock1(a); if (had) lock1(a, had); }
}
void forgetlock(struct area *a) { if (whole2 == a) whole2 = 0; }

void unlocking(void)                    /* UNLOCK [ALL] */
{
    int k, all = word("ALL");

    lineend1();
    if (!all) needed();
    if (gates) settle();                /* the others see it now */
    for (k = 0; k < AREAS; k++) if (areas[k] && (all || k == current)) unlock1(areas[k]);
}

int sharefunction(int f, struct value *a, int n)
{
    switch (f) {
    case F_RLOCK: case F_LOCK: n = here && lockrecord(here); break;
    case F_FLOCK: n = here && lockfile(here); break;
    case F_NETERR: n = neterr; break;
    default: return 0;
    }
    a->t = 'L'; a->len = a->dec = 0; a->u.l = n;
    return 1;
}
