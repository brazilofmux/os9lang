/* get.c: a field on the screen */
struct get {
    struct get *next;
    struct sym *name;                   /* a variable, or a field of the table in area - 1 */
    byte area, r, c, type, dec, len;    /* len: of the value; for a number how wide it is */
    byte n, ranges;                     /* 1: there is a least one, 2: a largest one */
    byte blank;                         /* nothing is in it yet */
    int i, j;                           /* which element of an array; 0: none */
    struct value low, high;
    char *valid, *when, *message;       /* expressions */
    struct pict q;                      /* its template is behind this */
};
extern char delimiter[2];
struct get *newget(int extra);          /* at the end of the list */
extern struct get *gets1;
void showget(struct get *g);
void readkey1(int k), ending(int k, int changed);        /* what READKEY() says */
void showbusy(void);
int reading(int keep1, int first, int (*special)(int k)), field1(struct get *g, char *s, char *mask, int (*special)(int k));
extern int startat;                     /* where the cursor begins in a field: -1: at its end */
extern byte changed1, inserting, untouched, wordless;
void waitspace(char *s, struct get *g);                /* a message in the first line, until the space bar */
int edit1(struct get *g, char *s, char *mask, int n);
struct value *getvalue(struct get *g);  /* on the stack */
extern void (*redraw)(void);
void insertmark(void);
void marks(void);
extern char *format;
void setformat(char *file), screentidy(void);
int formatpage(int n);
/* word.c */
int edittext(char *text, int size, int most, char *title), editmemo(struct area *a, int k);
void modifyfile(char *file, char *ext);
/* edit.c */
void help(int what);
extern int (*memokey)(struct get *g);    /* what CTRL-HOME does in a memo field; 0: nothing. 1: it is changed */
int memoof(struct get *g);               /* which field that is; -1: another */
void editing(int how), browsing(void), insert(void);
int mayedit(struct area *a);             /* 0: a shared record that another has, or has changed */
void editlost(void);                     /* after an error */
int form(char *file, struct field *f);
