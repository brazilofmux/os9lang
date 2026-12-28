/* The files of tables and indexes, by way of a cache: pieces of them in blocks of memory outside the 64K. What is changed is
 * written when its place is needed, by settle1 and when the file is closed */
#include "xb.h"
#ifdef OS9
#include <os9.h>
#include <far.h>
#include <errno.h>
#else
#include <fcntl.h>
#include <unistd.h>
#include <errno.h>
#endif

#define PIECE 2048
#define PER 4                           /* in a block */
#define PIECES 128                      /* so 256K at most: other programs need some, too */
#define FILES 14
#define NONE 255

static struct piece { byte file, dirty, used, next; unsigned short no; } pieces[PIECES];
static byte blocks[PIECES / PER];
static byte heads[64];
static int npieces = 0, hand = 0, full = 0, nfree = 0;
static struct { byte open, path, readonly, last, shared, whole; i32 size, disk, room; } files[FILES];     /* shared: 1: a .lck, 2: others; whole: locked. room: see roomfor */
static char io[PIECE];

/* ---------------------------------------------------------------- what the system does */
#ifdef OS9
#define SS_TICKS 0x10
#define SS_LOCK 0x11
/* a file has 48 pieces at most. If it grows by 8 sectors at a time, as it does if nothing is said, and another one does, too, 96K are its end.
 * So: 32 sectors. What is too much goes back when it is closed */
void bigpieces(int path)
{
    struct registers r;
    char o[32];

    r.rg_a = path; r.rg_b = SS_OPT; r.rg_x = (unsigned)o;
    if (_os9(I_GETSTT, &r) < 0 || o[0] != 1) return;            /* 1: a disk */
    o[14] = 32;
    r.rg_a = path; r.rg_b = SS_OPT; r.rg_x = (unsigned)o;
    _os9(I_SETSTT, &r);
}
/* 0: to read, 1: and write, 2: a new one, 4: as 1 and alone, 5: as 0 and alone. -1: another process has it */
static int rawopen1(char *name, int how, int *path)
{
    static char modes[] = { 1, 3, 3, 3, 0x43, 0x41 };
    struct registers r;
    char s[82];
    int k;

    strcpy(s, name); strcat(s, "\n");
    r.rg_x = (unsigned)s; r.rg_a = modes[how]; r.rg_b = 3;
    if (how == 2) _os9(I_DELETE, &r), r.rg_x = (unsigned)s, r.rg_a = 3, r.rg_b = 0x1b;
    for (k = 0; _os9(how == 2 ? I_CREATE : I_OPEN, &r) < 0; k++) {
        if (errno != 253) return 0;
        if (k == 2) return -1;
        _sleep(5);                      /* perhaps it is only somebody in inuse */
        r.rg_x = (unsigned)s; r.rg_a = modes[how]; r.rg_b = 3;
    }
    *path = r.rg_a;
    if (how && how != 5) bigpieces(*path);
    return 1;
}
static byte waits[16], naps = 0;        /* for each path: 1: the system was told not to wait. (Naps are not all of the same length) */
static void rawclose(int path) { struct registers r; waits[path & 15] = 0; r.rg_a = path; _os9(I_CLOSE, &r); }
static i32 rawsize(int path)
{
    struct registers r;

    r.rg_a = path; r.rg_b = SS_SIZE;
    return _os9(I_GETSTT, &r) < 0 ? 0L : (i32)r.rg_x << 16 | r.rg_u;
}
static int rawresize(int path, i32 n)
{
    struct registers r;

    r.rg_a = path; r.rg_b = SS_SIZE; r.rg_x = (unsigned)(n >> 16); r.rg_u = (unsigned)n;
    return _os9(I_SETSTT, &r) >= 0;
}
/* A path that is just being opened has the size of the directory where the system found the name; and who opens the file at that moment gets
 * his size from there. So a size that is the directory's: once more */
static int early(char *name, int path)
{
    struct registers r;
    i32 n = rawsize(path);
    char s[82], *q;
    int k;

    if (!n || (unsigned)n & 31) return 0;
    strcpy(s, name);
    if ((q = strrchr(s, '/')) != 0 && q != s) strcpy(q, "\n"); else strcpy(s, ".\n");
    r.rg_x = (unsigned)s; r.rg_a = 0x81;
    if (_os9(I_OPEN, &r) < 0) return 0;
    k = r.rg_a;
    n -= rawsize(k);
    rawclose(k);
    return !n;
}
static int rawopen(char *name, int how, int *path)
{
    int k, n;

    for (n = 0; (k = rawopen1(name, how, path)) > 0 && !how && n < 6 && early(name, *path); n++) { rawclose(*path); _sleep(3 + (++naps & 3)); }
    return k;
}
/* n characters at at, from or to io */
static int rawio(int path, i32 at, int n, int write)
{
    struct registers r;
    int k;

    for (k = 0; ; k++) {
        r.rg_a = path; r.rg_x = (unsigned)(at >> 16); r.rg_u = (unsigned)at;
        if (_os9(I_SEEK, &r) < 0) return 0;
        r.rg_a = path; r.rg_x = (unsigned)io; r.rg_y = n;
        if (_os9(write ? I_WRITE : I_READ, &r) >= 0) return r.rg_y == n;
        if (errno != 252 || k == 600) return 0;
        _sleep(2 + (++naps & 3));               /* another process closes the file: see diskclose */
    }
}
/* n characters from at on are ours now, 0: none any more. The path has one such place at a time; but reading and writing leaves all of the file,
 * -1, locked. Another process has them: we wait so long, 1: not at all */
static int rawlock(int path, i32 at, i32 n, int ticks)
{
    struct registers r;
    int k;

    if (n && !waits[path & 15]) { r.rg_a = path; r.rg_b = SS_TICKS; r.rg_x = 1; _os9(I_SETSTT, &r); waits[path & 15] = 1; }
    /* The path keeps the last sector in memory; if another path writes all of that one, it does not know in some versions. A seek to another
     * sector writes it, if that is to be done, and forgets it. So before others may write: to one, and to another one */
    if (!n) { r.rg_a = path; r.rg_x = 0; r.rg_u = 256; _os9(I_SEEK, &r); }
    r.rg_a = path; r.rg_x = (unsigned)(at >> 16); r.rg_u = (unsigned)at; _os9(I_SEEK, &r);
    /* The system could wait for us, but in some versions of NitrOS-9 whoever had to wait goes on without the lock */
    for (;;) {
        r.rg_a = path; r.rg_b = SS_LOCK; r.rg_x = (unsigned)(n >> 16); r.rg_u = (unsigned)n;
        if (_os9(I_SETSTT, &r) >= 0) return 1;
        if (ticks <= 1) return 0;
        k = 1 + (++naps & 3);
        _sleep(k + 1); ticks -= k;
    }
}
static int rawall(int path)
{
    int k;

    for (k = 0; k < 60; k++) if (rawlock(path, 0L, -1L, 60)) return 1;
    return 0;
}
/* the path forgets what it knows of the file's pieces on the disk: another sector is in its memory now */
static void rawforget(int path)
{
    struct registers r;
    char c;

    r.rg_a = path; r.rg_x = r.rg_u = 0; _os9(I_SEEK, &r);
    r.rg_a = path; r.rg_x = (unsigned)&c; r.rg_y = 1; _os9(I_READ, &r);
    r.rg_a = path; r.rg_x = r.rg_u = 0; _os9(I_SEEK, &r);
}
/* A file that others change, too. The system writes the file's descriptor when it is opened to be changed, when it is closed and when it gets
 * longer, each time what it read before: if two do that at once, a piece of the file is lost. So all of that only with all of the file locked;
 * here by a path that only reads, for which nothing is written. It also knows the true size */
static int rawshare(char *name, int *path)
{
    int k, first;
    i32 n;

    if ((k = rawopen(name, 0, &first)) <= 0) return k;
    if (!rawall(first)) { rawclose(first); return -1; }
    n = rawsize(first);
    k = rawopen1(name, 1, path);
    if (k > 0 && rawsize(*path) != n) { rawresize(*path, n); rawforget(*path); }
    rawclose(first);
    return k;
}
#else
#define rawshare(name, path) rawopen(name, 1, path)
#define rawall(path) 1
#define rawforget(path)
static char *memory[PIECES + 16];
static int nmemory = 0;
int faralloc(void)
{
    if (nmemory == PIECES + 16) return 0;
    memory[nmemory] = calloc(1, 8192);
    return ++nmemory;
}
void farget(int b, unsigned at, void *to, int n) { if (at + n > 8192) abort(); memcpy(to, memory[b - 1] + at, n); }
void farput(int b, unsigned at, const void *from, int n) { if (at + n > 8192) abort(); memcpy(memory[b - 1] + at, from, n); }
/* as NitrOS-9 does it. A byte far behind says who has the file open: each has a part of that lock, or one all of it */
static int lock1(int path, int kind, off_t at, off_t n)
{
    struct flock l;

    memset(&l, 0, sizeof l); l.l_type = kind; l.l_whence = SEEK_SET; l.l_start = at; l.l_len = n;
    return fcntl(path, F_SETLK, &l) != -1 || errno == EBADF;
}
static int rawopen(char *name, int how, int *path)
{
    *path = open(name, how == 2 ? O_RDWR | O_CREAT : how && how != 5 ? O_RDWR : O_RDONLY, 0644);
    if (*path < 0) return 0;
    if (!lock1(*path, how == 2 || how >= 4 ? F_WRLCK : F_RDLCK, (off_t)1 << 40, 1)) { close(*path); return how == 2 ? 0 : -1; }
    if (how == 2) return !ftruncate(*path, 0) && lock1(*path, F_RDLCK, (off_t)1 << 40, 1);
    return 1;
}
static int rawlock(int path, i32 at, i32 n, int ticks)
{
    if (!n) return lock1(path, F_UNLCK, 0, (off_t)1 << 39);
    if (n > 0) lock1(path, F_UNLCK, 0, (off_t)1 << 39);
    while (!lock1(path, F_WRLCK, at, n < 0 ? (off_t)1 << 39 : n)) { if (--ticks <= 0) return 0; usleep(2000); }
    return 1;
}
static void rawclose(int path) { close(path); }
static i32 rawsize(int path) { return lseek(path, 0, SEEK_END); }
static int rawresize(int path, i32 n) { return !ftruncate(path, n); }
static int rawio(int path, i32 at, int n, int write1)
{
    lseek(path, at, SEEK_SET);
    return (write1 ? write(path, io, n) : read(path, io, n)) == n;
}
#endif

/* ---------------------------------------------------------------- the pieces */
#define WHERE(k) blocks[(unsigned)(k) / PER], ((unsigned)(k) % PER) * PIECE
int moved = 0;                          /* how often a piece went away */

#define HASH(f, no) (((no) + (f) * 23) & 63)

static void unlink1(int k)
{
    byte *q = &heads[HASH(pieces[k].file, pieces[k].no)];

    while (*q != k) q = &pieces[*q].next;
    *q = pieces[k].next;
    pieces[k].file = NONE; nfree++; moved++;
}

/* before a file gets longer. (It stays locked until diskunlock) */
static void longer(int f)
{
    if (files[f].shared < 2 || files[f].whole) return;
    if (!rawall(files[f].path)) error(E_WRITE);
    files[f].whole = 1;
}

#ifdef OS9
/* A file has 48 pieces on the disk at most, and with bigpieces they have 8K each if another file grows, too. So one that is long gets room for
 * more than it needs: a quarter, and from 512K on 512K at a time, which is what the system can give in one piece. So two that grow side by side
 * can have 15 megabytes each. The system believes that the file is so long; what is too much goes back when it is closed, or when the disk is
 * full. Not for files that others change, too */
#define LONG 0x7fffffffL
static void roomfor(int f, i32 n)
{
    i32 more = n < 524288L ? n >> 2 : 524288L - PIECE;

    if (n < 65536L || n <= files[f].room || files[f].shared) return;
    more = (n + more + PIECE - 1) & ~(i32)(PIECE - 1);
    if (rawresize(files[f].path, more)) files[f].room = more;
    else { rawresize(files[f].path, files[f].disk > files[f].room ? files[f].disk : files[f].room); if (files[f].room <= files[f].disk) files[f].room = LONG; }
}
/* 1: some was given back */
static int giveback(int f)
{
    i32 n = files[f].room;

    if (!files[f].open || !n || n == LONG) return 0;
    files[f].room = LONG;               /* (and it gets no more) */
    return n > files[f].disk && rawresize(files[f].path, files[f].disk);
}
static int givebacks(void) { int f, some = 0; for (f = 0; f < FILES; f++) some |= giveback(f); return some; }
#else
#define roomfor(f, n)
#define giveback(f) 0
#define givebacks() 0
#endif

static void writepiece(int k)
{
    struct piece *q = &pieces[k];
    i32 at = (i32)q->no * PIECE, n = files[q->file].size - at;

    if (n > PIECE) n = PIECE;
    if (n > 0) {
        farget(WHERE(k), io, (int)n);
        if (at + n > files[q->file].disk) longer(q->file);
        roomfor(q->file, at + n);
        if (!rawio(files[q->file].path, at, (int)n, 1) && (!givebacks() || !rawio(files[q->file].path, at, (int)n, 1))) error(E_WRITE);
        if (at + n > files[q->file].disk) files[q->file].disk = at + n;
    }
    q->dirty = 0;
}

/* a place for one: a free one, a new one, or that of one that was not used for a while */
static int place(void)
{
    int b, k;

#ifndef OS9
    if (getenv("BLOCKS") && npieces / PER >= atoi(getenv("BLOCKS"))) full = 1;   /* (for tests: a small cache) */
#endif
    if (!nfree && !full && npieces < PIECES) {
        b = faralloc();
        if (b) {
            blocks[npieces / PER] = b;
            hand = npieces;
            for (k = 0; k < PER; k++) pieces[npieces++].file = NONE;
            nfree = PER;
        } else full = 1;
    }
    if (!npieces) error(E_MEMORY);
    for (;;) {
        if (hand >= npieces) hand = 0;
        k = hand++;
        if (pieces[k].file == NONE) { nfree--; return k; }
        if (nfree) continue;
        if (pieces[k].used) { pieces[k].used = 0; continue; }
        if (pieces[k].dirty) writepiece(k);
        unlink1(k); nfree--;
        return k;
    }
}

/* piece no of file f; whole: all of it will be written, so it need not be read */
static int piece(int f, unsigned no, int whole)
{
    int k = files[f].last, h;
    i32 at, n;

    if (k != NONE && pieces[k].no == no && pieces[k].file == f) return k;
    h = HASH(f, no);
    for (k = heads[h]; k != NONE; k = pieces[k].next) if (pieces[k].no == no && pieces[k].file == f) { pieces[k].used = 1; files[f].last = k; return k; }
    k = place();
    at = (i32)no * PIECE;
    n = files[f].disk - at;
    if (n > PIECE) n = PIECE;
    if (n > 0 && !whole) {
        if (!rawio(files[f].path, at, (int)n, 0)) { nfree++; error(E_READ); }
        farput(WHERE(k), io, (int)n);
    }
    pieces[k].file = f; pieces[k].no = no; pieces[k].used = 1; pieces[k].dirty = 0;
    pieces[k].next = heads[h]; heads[h] = k;
    files[f].last = k;
    return k;
}

/* ---------------------------------------------------------------- files */
void initdisk(void) { memset(heads, NONE, sizeof heads); }

int diskopen(char *name, int how)
{
    int f, path, k;

    for (f = 0; f < FILES && files[f].open; f++) ;
    if (f == FILES) error(E_FILES);
    files[f].readonly = files[f].whole = 0; files[f].shared = how == 3 ? 2 : how >= 5;
    k = how >= 5 ? 1 : how;
    if (!(k = how == 3 ? rawshare(name, &path) : rawopen(name, k, &path)) && how != 2) {
        if (how == 5) {                 /* two may make it at the same time */
            if ((k = rawopen(name, 2, &path)) <= 0 && (k = rawopen(name, 1, &path)) <= 0) error(E_CREATE);
        } else {
            k = rawopen(name, how == 4 ? 5 : 0, &path);
            files[f].readonly = 1;
        }
    }
    if (k <= 0) error(k ? E_INUSE : how == 2 ? E_CREATE : E_NOFILE);
    files[f].path = path; files[f].last = NONE;
    files[f].size = files[f].disk = how == 2 ? 0L : rawsize(path);
    files[f].room = 0;
    files[f].open = 1;
    return f;
}

/* ---------------------------------------------------------------- others have it open, too */
int disklock(int f, i32 at, int ticks)
{
    int k = rawlock(files[f].path, at < 0 ? 0L : at, at < 0 ? -1L : 1L, ticks);

    if (k) files[f].whole = at < 0;
    return k;
}
void diskunlock(int f) { files[f].whole = 0; rawlock(files[f].path, 0L, 0L, 1); }
void diskgrow(int f, i32 n)             /* so long at least. (It never gets shorter) */
{
    if (files[f].size >= n) return;
    giveback(f);
    longer(f);
    files[f].size = rawsize(files[f].path);
    if (files[f].size < n) { if (!rawresize(files[f].path, n)) error(E_WRITE); files[f].size = n; if (files[f].shared) rawforget(files[f].path); }
}
void diskraw(int f, i32 at, char *to, int n)    /* what the disk has now */
{
    if (!rawio(files[f].path, at, n, 0)) error(E_READ);
    memcpy(to, io, n);
}
#ifdef TREE
/* disklock for all of it, and what is at the beginning */
int diskgate(int f, char *to, int n, int ticks)
{
    struct registers r;

    if (!disklock(f, -1L, ticks)) return 0;
    r.rg_a = files[f].path; r.rg_x = (unsigned)to; r.rg_y = n;          /* (it is there already) */
    if (_os9(I_READ, &r) < 0 || r.rg_y != n) error(E_READ);
    return 1;
}
#endif
void diskforget(int f)                  /* what we have of it is not true any more */
{
    int k;

    for (k = 0; k < npieces; k++) if (pieces[k].file == f) unlink1(k);
    files[f].last = NONE;
    files[f].size = files[f].disk = rawsize(files[f].path);
}

/* Those who share a table and change it, and those who only read it, without the gate, must not come together. OS-9 says only if somebody
 * has a file open at all. So those who share have NAME.lck open. Whoever shares opens that first, and then looks if others have the table,
 * when nobody has the .lck; whoever only reads opens the table first, and then looks for the .lck. One of the two sees the other */
#ifdef OS9
void diskclose(int f);
int inuse(char *name)                   /* does somebody have it open, this program, too? */
{
    struct registers r;
    char s[92];

    strcpy(s, name); strcat(s, "\n");
    r.rg_x = (unsigned)s; r.rg_a = 0x41;
    if (_os9(I_OPEN, &r) < 0) return errno == 253;
    _os9(I_CLOSE, &r);
    return 0;
}
/* the .lck of table name, before that is opened. -1: somebody reads it who does not share it, -2: there cannot be one: nobody can change it */
int diskshare(char *lck, char *name)
{
    static int f;                       /* (static: errors) */
    int k, path, others;

    for (k = 0; k < 4; k++) {
        if (k) _sleep(20 + 7 * (++naps & 3));
        for (others = 0; others < 4 && inuse(lck); others++) _sleep(3 + 2 * (++naps & 3));      /* (not one who just looks) */
        if (others < 4 && inuse(name)) continue;        /* (and so the .lck is not touched, or others would take us for one who has it) */
        if (rawopen(lck, 0, &path) > 0 || rawopen(lck, 2, &path) > 0 || rawopen(lck, 0, &path) > 0) rawclose(path);     /* (it is there now) */
        else return -2;
        f = diskopen(lck, 6);
        if (files[f].readonly) { diskclose(f); return -2; }
        if (others == 4 || !inuse(name)) return f;
        diskclose(f);
    }
    return -1;
}
#else
int diskshare(char *lck, char *name) { return *name ? diskopen(lck, 5) : -2; }
#endif

i32 disksize(int f) { return files[f].size; }
#ifdef TREE
i32 diskthere(int f) { return files[f].disk; }          /* so much of it is on the disk */
#endif
int readonly(int f) { return files[f].readonly; }

/* which piece at is in, without long arithmetic: at / PIECE */
#ifdef OS9
#define NUMBER(at) (*(unsigned *)&(at) << 5 | (unsigned)(at) >> 11)     /* (a long begins with its high half) */
#else
#define NUMBER(at) ((unsigned)((at) >> 16) << 5 | ((unsigned)(at) & 0xffff) >> 11)
#endif
#define INSIDE(at) ((unsigned)(at) & (PIECE - 1))

void diskread(int f, i32 at, char *to, int n)
{
    int k, i;

    if (at + n > files[f].size) error(E_READ);
    while (n) {
        k = piece(f, NUMBER(at), 0);
        i = INSIDE(at);
        if (n < PIECE - i) { farget(WHERE(k) + i, to, n); return; }
        i = PIECE - i;
        farget(WHERE(k) + PIECE - i, to, i);
        to += i; at += i; n -= i;
    }
}

/* the same if all of it is in one piece, and where it is: 0 if not. As long as moved is the same, what is behind it in the piece can
 * be read with farget */
int diskpeek(int f, i32 at, char *to, int n, int *block, unsigned *off)
{
    int k;

    if (INSIDE(at) + n > PIECE || at + n > files[f].size) return 0;
    k = piece(f, NUMBER(at), 0);
    *block = blocks[(unsigned)k / PER]; *off = ((unsigned)k % PER) * PIECE + INSIDE(at);
    farget(*block, *off, to, n);
    return 1;
}

void diskwrite(int f, i32 at, char *from, int n)
{
    int k, i, m;

    if (files[f].readonly) error(E_READONLY);
    while (n) {
        i = INSIDE(at); m = PIECE - i; if (m > n) m = n;
        k = piece(f, NUMBER(at), m == PIECE);
        farput(WHERE(k) + i, from, m);
        pieces[k].dirty = 1;
        from += m; at += m; n -= m;
        if (at > files[f].size) files[f].size = at;
    }
}

/* the file is shorter now */
void disktrim(int f, i32 size)
{
    int k;

    for (k = 0; k < npieces; k++) if (pieces[k].file == f && (i32)pieces[k].no * PIECE >= size) unlink1(k);
    files[f].size = size; files[f].last = NONE;
    giveback(f); files[f].room = 0;
    if (files[f].disk > size && !files[f].shared) { if (!rawresize(files[f].path, size)) error(E_WRITE); files[f].disk = size; }
}

void disksettle(int f)
{
    int k;

    if (!files[f].readonly) for (k = 0; k < npieces; k++) if (pieces[k].file == f && pieces[k].dirty) writepiece(k);
}

/* what is not written yet is lost: disksettle comes before */
void diskclose(int f)
{
    int k;

    for (k = 0; k < npieces; k++) if (pieces[k].file == f) unlink1(k);
#ifdef OS9
    /* Closing a file, or making it shorter, gives sectors behind its end back, if the path is at the end, also when others have the file open;
     * and they go on writing there, into what may be another file by then. So: not at the end. And see rawshare */
    if (files[f].shared) {
        if (files[f].shared == 2 && !files[f].readonly && !files[f].whole) rawall(files[f].path);
        rawforget(files[f].path);
    }
#endif
    giveback(f);
    rawclose(files[f].path);
    files[f].open = 0;
}
