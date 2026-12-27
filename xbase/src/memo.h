/* memo.c: text of any length, from a memo or a value */
struct text { i32 at, end, from; int f, n; char *s; char stop, b[64]; };             /* stop: this one ends a line, too, if it is not 0 */
void opentext(struct text *t, struct value *v);
int nextof(struct text *t), lineof(struct text *t, int w, char *to);
i32 sizeofmemo(struct value *v), inmemo(struct value *what, struct value *v);
int memofunction(int f, struct value *a, int n);
void openform(struct text *t, char *s);
void restmemo(void), memotidy(void);
void memoagain(struct area *a);
void openmemo(struct area *a, int new1), zapmemo(struct area *a);
void memofrom(struct area *a, int k, struct value *v), memostore(struct area *a, int k, char *s, int n);
int memoload(struct area *a, int k, char *s, int max);
void appendmemo(void), copymemo(void);
