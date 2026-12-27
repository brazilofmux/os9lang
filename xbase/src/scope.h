/* data.c: which records a command is for; order.c uses it, too */
enum { NOTHING, ALL, NEXT, RECORD, REST };
void noclauses(void), clauses(void);    /* before the first ones; those that are next in the line */
void begin(int otherwise);
int another(void);
int wanted(void);                       /* does FOR take the record that is there? */
int true1(int at);
void tell(i32 n, char *what);
void lineend(void);
int fieldlist(struct area *a, byte *to);
struct field *newfields(int n);
void copyfields(struct area *from, struct area *to, byte *map);
