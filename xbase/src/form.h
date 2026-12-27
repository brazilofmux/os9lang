/* form.c: what is in .frm and .lbl files */
#define COLUMNS 24
struct frm {
    char text[1440], *title, *group, *sub, *ghead, *shead;
    int width, lines, left, right, n;
    byte spaced, summary, eject, plain, noeject, after;
    struct { char *expr, *header; int width, dec; byte total, number; } c[COLUMNS];
};
void readfrm(char *file, struct frm *f);
void writefrm(char *file, struct frm *f, char **texts);  /* title, group, subgroup, their headings, then two for each column */
int compiled(char *s);                  /* report.c */
#define LABELLINES 16
struct lbl { char line[LABELLINES][61]; int height, width, left, between, spaces, across; };
void readlbl(char *file, struct lbl *l), writelbl(char *file, struct lbl *l);
void designreport(void), designlabel(void);     /* design.c */
