/* text.c: what is written elsewhere than on the screen, and text files */
extern byte sinks, device, console, printing;
extern int margin, prow, pcol;
void others(char *s, int n), othersline(void), echoed(char *s), flushothers(void), closeothers(void), closealternate(void);
void otherspage(void);                  /* a form feed where all goes but the screen */
void reporting(void);
void labeling(void);
void eject(void), paperat(int r, int c, char *s, int n);
int whereto(void), setothers(void);
void usual(int quiet);
void type1(void), copyfile(void);
int textform(void);
int nextchar(FILE *f);                  /* '\n' at a line's end, however it is written there */
FILE *readtext(char *file);
i32 copytext(char *file, byte *map, int m), appendtext(char *file);
