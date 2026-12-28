/* Indexes, filters, relations: ndx.c, sort.c, order.c */
#define LEVELS 12
#define INDEXES 7                       /* for one table */
#define KEY 100                         /* the longest key, as in dBASE */

/* an expression that stays: its codes, then its text */
struct kept { int n; char *text; byte codes[1]; };
struct kept *keepcode(void);            /* the one that is next in the line */
struct value *runkept(struct area *a, struct kept *k);  /* its value for the record of a; characters are good until the next one */

struct ndx {
    char *name;
    int file;
    int from;                           /* if the key is just a field: where that is in the record; or 0 */
    byte type, unique, changed, len, most, depth, between;      /* type: C, N, D, L; most: keys in a page; between: the place is before slot, not on it */
    int size;
    i32 root, pages, unused;            /* unused: pages that are free again, a chain that is forgotten when the file is closed */
    i32 at;                             /* the record where the place is, 0: there is none */
    i32 page[LEVELS]; byte slot[LEVELS];
    struct kept *key;
    char old[KEY];                      /* the key before the record was changed */
};

struct relation { struct relation *next; struct area *child; struct kept *key; };

/* ndx.c: the tree. Keys are such that memcmp says their order */
void keyvalue(struct ndx *x, struct value *v, char *to), keyof(struct area *a, struct ndx *x, char *to);
i32 treestep(struct ndx *x, int by), treeend(struct ndx *x, int last);  /* the record there, 0: none */
i32 treeseek(struct ndx *x, char *key, int n, int after);       /* the first one that is not before the key (after: that is behind it) */
int treesame(struct ndx *x, char *key, int n);  /* is it that key there? */
void treefind(struct ndx *x, char *key, i32 rec);
void treeinsert(struct ndx *x, char *key, i32 rec), treeremove(struct ndx *x, char *key, i32 rec);
void indexopen(struct area *a, char *name), indexnew(struct area *a, char *name, int unique), indexbuild(struct area *a, struct ndx *x);
void indexsettle(struct ndx *x), indexclose(struct area *a);
void indexagain(struct area *a);         /* all indexes from the records */
void indexfresh(struct ndx *x);          /* another process changed it */
void indexlost(struct area *a);          /* the last one is not open any more */
void number8(struct value *v, char *to), double8(double d, char *to);
#ifdef TREE
void treekey(struct ndx *x, char *to), treenew(struct ndx *x), free1(struct ndx *x);
#endif
extern int length1(byte *c);

/* sort.c */
void sortbegin(int n), sortput(char *key, i32 rec), sortend(void), sortdone(void);      /* done: also after an error */
int sortnext(char *key, i32 *rec);

/* order.c: the commands */
void indexing(void), seeking(int find), reindex(void), sorting(void), totalling(void), updating(void), joining(void), status(int stop);
int setorder(void);                     /* SET INDEX, ORDER, FILTER, RELATION: 0 if it is none of them */
void indexlist(struct area *a);
