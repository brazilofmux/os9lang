/* Sorting records of any kind: sorter.c. The keys with xBase's sort.c, the records in a file; both are mostly in memory outside the 64K.
 * Errors: see errors.c */
void sr_begin(int keysize, char *folder);       /* how long a key is; the work files are where this file would be (0: here) */
void sr_put(char *key, char *rec, word n);
void sr_end(void);
int sr_next(char *key, char *rec, word *n);     /* 0: there are no more; key can be 0 */
void sr_done(void);
int sr_id(void);                                /* this process: for names of files */
#define MOSTKEY 500                             /* the longest key */

/* What the compiler writes of a SORT: see ../src/sort.c */
struct skey { word at; struct field *f; uchar down, pad; };
