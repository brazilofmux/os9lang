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
    uchar tlen[1];                      /* (more:) how wide the fields are in the file, then their types */
};
enum { SEQUENTIAL, RANDOM, DYNAMIC };   /* access */
enum { NOWHERE, FIRST, ON, AHEAD };     /* state: READ NEXT is an error; begins; takes the one behind rec; takes rec, 0: there was none */
