/* prog.c */
#define FRAMES 24                       /* DO and functions in one another */
int runprogram(char *file, int argc, char **argv);      /* 1: it is done, 0: that was QUIT, 2: it was cancelled */
int dofile(void);                       /* DO: the rest of the line says what */
void forgetunits(void);
void callfile(char *file);
void callf(struct sym *s, int n);       /* a function of one's own, the arguments are on the stack */
unsigned find1(struct sym *s, int files);        /* where that procedure is, 0: nowhere. files: it may have a file of its own */
int deep(void);                         /* is the machine's stack nearly full? */
void setprocedure(char *file);          /* 0: none */
void forgetprograms(void);
void onwhat(void);                      /* ON ERROR, ON ESCAPE, ON KEY */
void staticvars(void);
int execute(int floor1);
int isverb(char *line);
int progfunction(int f, struct value *a, int n);
extern int running, pending;
extern int ended;                       /* where the codes that ran last end */

/* vars.c */
struct var *bind(struct sym *s, int local);     /* a variable of this level, without a value */
struct var *known(struct sym *s);       /* the variable, or an error */
void parameter(struct sym *s, struct var *v, int local);
void sweep(void);
void leave(void);                       /* those of this level go away */
void hide(int back);                    /* LOCAL ones: while others are called */
void setvalue(struct value *to, struct value *from);
void freevalue(struct value *v);
void setto(struct sym *s, struct value *element, struct value *v);
struct value *target(struct sym **s);   /* the variable or element that is next in the line */
void declare(int how);                  /* D: DECLARE, P: PRIVATE, L: LOCAL, G: PUBLIC, S: STATIC */
void static1(unsigned at), forgetstatics(unsigned from);
struct value *element(struct value *a, struct value *index, int n);
extern int level;

/* array.c */
struct value *newarray(struct value *v, i32 rows, i32 cols);
int arrayfunction(int f, struct value *a, int n);

/* data.c: what a command that goes through records must keep while a function is called */
char *scansave(void);
void scanback(char *s);
void letgo(int d);
