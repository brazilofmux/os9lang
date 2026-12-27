#define AREAS 10                        /* and one more, for the other table of COPY and APPEND FROM */
#define FIELDS 128
#define LARGEST 4000                    /* a record */

struct field { struct sym *name; byte type, len, dec; int at; };
struct area {
    struct sym *alias;
    char *name;                         /* of the file */
    struct field *f;
    int fields, got;
    int file;
    int head, length;                   /* how long the header is, and a record with the byte that says if it is deleted */
    i32 count, rec, place, updated;                 /* place: where the record is in the file */
    char *buf;                          /* the record, if loaded */
    char *sought;                       /* what LOCATE looked for */
    byte no, nix, order;                /* which area it is; how many indexes, and which one says the order: 0 for none */
    byte keyed;                         /* the record changes: 1: ndx.old has the keys that it had, 2: it is new */
    byte stale;                         /* the record that parent has now says where it should be, by how */
    struct ndx *ix[7];
    struct kept *filter;
    struct relation *relations, *how;
    struct area *parent;
    int block, moved; unsigned off;     /* where the record is in memory, if moved is that of disk.c */
    int lock;                           /* shared: the file with the locks, or -1 */
    i32 locked, version;                /* the record that is locked, or 0; the number in the header */
    byte shared, flocked;
    int memofile; i32 memonext;         /* memos: the first block that is free */
    byte eof, bof, found, loaded, dirty, changed, memo /* 2: its file is open */, stamp, held;             /* held: by a command that calls a function (data.c) */
};
extern struct area *areas[], *here;
extern int current;

struct area *needed(void);              /* the current one, or an error */
void select1(int k);
void go(struct area *a, i32 n), gotop(struct area *a), gobottom(struct area *a), skiprecords(struct area *a, i32 n), nextrecord(struct area *a);
void load(struct area *a), keep(struct area *a), touch(struct area *a);
void resolve(struct area *a), related(struct area *a), unrelate(struct area *a, int close);
int seek(struct area *a, struct value *v, int soft);
struct value *runat(struct area *a, int at);
extern int lent;                        /* the area that is selected again after an error, or -1 */
void appendblank(struct area *a);
void shorten(struct area *a, i32 n), takeback(struct area *a);
int blankfield(struct area *a, int k);
int fieldno(struct area *a, struct sym *s);
void getfield(struct area *a, int k, struct value *v), putfield(struct area *a, int k, struct value *v);
void opentable(char *name, int k, struct sym *alias), maketable(char *name, struct field *x, int n, int k);
void closearea(int k), closeall(void), settle(void);
struct area *aliased(struct sym *s);
void theopen(char *name, int k);
void lentmark(int f, int on);

/* share.c */
extern byte nshared, gates, neterr, soft, openas;
#define GATE do if (nshared && !gates) opengate(); while (0)     /* before anything is read */
void opengate(void), shutgate(void), refresh(struct area *a), letothers(struct area *a), lend(int on);
int lockrecord(struct area *a), locknew(struct area *a), owns(struct area *a), sharefunction(int f, struct value *a, int n);
void unlock1(struct area *a), mustown(struct area *a), alone(struct area *a), lockall(struct area *a), giveback(void), forgetlock(struct area *a), unlocking(void), lineend1(void);
i32 versionof(char *head);
byte *test(byte *c);

/* data.c */
void use(void), selecting(void), create(void), gorecord(void), skipping(void), locate(void), continue1(void), replace(void), replace1(int at, int n),
    mark1(int c1), pack(void), zap(void), count(void), sum(int average), list(int one, int stop), copy(void), append(void), tidy(int was);

/* disk.c */
void initdisk(void);
int diskopen(char *name, int how);      /* 1: to change it, if that is allowed, 2: a new one, 3: as 1, others may, too, 4: as 1, nobody else, 5: it is made if it is not there */
int disklock(int f, i32 at, int ticks); /* that byte, or all of it: -1. 0: another has it, and kept it so long */
void diskunlock(int f), diskgrow(int f, i32 n), diskforget(int f), diskraw(int f, i32 at, char *to, int n);
i32 disksize(int f);
int readonly(int f);
extern int moved;
int diskpeek(int f, i32 at, char *to, int n, int *block, unsigned *off);
void diskread(int f, i32 at, char *to, int n), diskwrite(int f, i32 at, char *from, int n);
void disktrim(int f, i32 size), disksettle(int f), diskclose(int f);
#ifndef OS9
void farget(int b, unsigned at, void *to, int n);
#endif
