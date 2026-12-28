/* Indexed and relative files: xBase's tables. The compiler writes the first part of struct table, struct column and struct tkey:
 * see ../src/tables.c */
#include "file.h"

struct column {                         /* a field of the table */
    char name[11];
    uchar type, len, dec;               /* C or N, as wide as we make it */
    word at;                            /* where the item is in the record */
    struct field *f;                    /* 0: its characters as they are */
};
struct tkey {
    word at, size;                      /* in the record */
    uchar dups;                         /* WITH DUPLICATES */
    /* from here on 0 at the beginning */
    uchar a, b, from;                   /* the columns that it is in; it begins so far behind the beginning of the first */
    struct ndx *x;
};
struct table {
    uchar access, n, nkeys;
    uchar sharing;                      /* what SELECT says of others: S_ and M_ */
    struct column *col;
    struct tkey *key;                   /* the first one is RECORD KEY */
    char *rel; struct field *relf;      /* RELATIVE KEY */
    /* from here on 0 at the beginning */
    struct file *next;                  /* those that are open */
    int file, head, length;             /* the .dbf; how long its header is, and a record with the byte that says if it is deleted */
    long count;
    char *buf, *old;                    /* a record as it is in the table, and another one, or what it was before */
    uchar ref, state, changed, written; /* the key of reference; where READ NEXT goes on; changed 2: something could not be written */
    long rec, got;                      /* the record there; that of the last READ, for REWRITE and DELETE: 0 if that was not successful */
    char *poskey, *low, *last;          /* its key; what comes in between this one and it is still to be read; the last one written in order */
    uchar shared, gated;                /* others may change it, too; now it is ours for a moment: see gate */
    long version, lowrec;               /* the number in the header that is another one after each change; the record of low */
    struct locks *lk;
    uchar tlen[1];                      /* (more:) how wide the fields are in the file, then their types */
};
#define LOCKS 8                         /* for one file at a time; and one more to look if another program has a record */
struct locks { long rec[LOCKS + 1]; int file[LOCKS + 1]; };     /* 0: none; NAME.lck, open so often, + 1: NitrOS-9 keeps one lock for each */
#define S_ALL 1                         /* sharing: ALL OTHER */
#define S_NONE 2                        /* NO OTHER, LOCK MODE EXCLUSIVE */
#define M_MANUAL 4
#define M_AUTO 8
#define M_MANY 16                       /* LOCK ON MULTIPLE RECORDS */
#define L_WITH 1                        /* cb_locking: WITH LOCK (for OPEN: S_ALL, S_NONE) */
#define L_NO 2                          /* WITH NO LOCK */
#define L_IGNORE 4
#define L_SKIP 8                        /* ADVANCING ON LOCK */
#define L_TIMES 16                      /* RETRY n TIMES, FOR n SECONDS, FOREVER */
#define L_SECONDS 32
#define L_FOREVER 64
enum { SEQUENTIAL, RANDOM, DYNAMIC };   /* access */
enum { NOWHERE, FIRST, ON, AHEAD };     /* state: READ NEXT is an error; begins; takes the one behind rec; takes rec, 0: there was none */
