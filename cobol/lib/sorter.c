/* Sorting records: see sort.h. A record's place in the file goes with its key; as that grows, those with the same key stay in order */
#include "cb.h"
#include "sort.h"
#ifdef OS9
#include <os9.h>
#else
#include <unistd.h>
#endif

typedef unsigned char byte;
typedef long i32;
#include "disk.h"
void sortbegin(int n), sortput(char *key, i32 rec), sortend(void), sortdone(void);
int sortnext(char *key, i32 *rec);
extern char *sorttemp;
void cb_disk(void);

static char temp[82], temp2[82];        /* the files for the records and for the keys: each process has its own */
static int file = -1;
static long end;
static int id;
static uchar ends = 0;
static char *spare = 0;                 /* a key that nobody asked for */

void checkbreak(void) { }

void sr_done(void)
{
    sortdone();
    if (file >= 0) { diskclose(file); file = -1; remove(temp); }
    if (spare) { free(spare); spare = 0; }
}

void sr_begin(int keysize, char *folder)
{
    int n;
#ifdef OS9
    struct registers r;
#endif

    if (!ends) {
        ends = 1; cb_disk(); atexit(sr_done);
#ifdef OS9
        _os9(F_ID, &r); id = r.rg_a & 255;
#else
        id = getpid() & 255;
#endif
    }
    sr_done();
    for (n = folder ? strlen(folder) : 0; n && folder[n - 1] != '/'; n--) ;
    if (n > 60) n = 0;
    sprintf(temp, "%.*ssrt%03u.rec", n, folder ? folder : "", id);
    sprintf(temp2, "%.*ssrt%03u.key", n, folder ? folder : "", id);
    sorttemp = temp2;
    spare = malloc(keysize);
    sortbegin(keysize);
    file = diskopen(temp, 2);
    end = 0;
}

void sr_put(char *key, char *rec, word n)
{
    sortput(key, end);
    diskwrite(file, end, (char *)&n, 2);
    if (n) diskwrite(file, end + 2, rec, n);
    end += n; end += 2;
}

int sr_id(void) { return id; }
void sr_end(void) { sortend(); }

int sr_next(char *key, char *rec, word *n)
{
    long at;

    if (!sortnext(key ? key : spare, &at)) return 0;
    *n = 0;
    diskread(file, at, (char *)n, 2);
    if (*n) diskread(file, at + 2, rec, *n);
    return 1;
}
