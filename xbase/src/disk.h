/* disk.c: files by way of a cache. COBOL's tables use it, too (../../cobol/lib/table.c) */
void initdisk(void);
int diskopen(char *name, int how);      /* 1: to change it, if that is allowed, 2: a new one, 3: as 1, others may, too, 4: as 1, nobody else, 5: it is made if it is not there; 5, 6: a .lck */
int disklock(int f, i32 at, int ticks); /* that byte, or all of it: -1. 0: another has it, and kept it so long */
void diskunlock(int f), diskgrow(int f, i32 n), diskforget(int f), diskraw(int f, i32 at, char *to, int n);
int inuse(char *name), diskshare(char *lck, char *name);
i32 disksize(int f);
#ifdef TREE
i32 diskthere(int f);
int diskgate(int f, char *to, int n, int ticks);
#endif
int readonly(int f);
extern int moved;
int diskpeek(int f, i32 at, char *to, int n, int *block, unsigned *off);
void diskread(int f, i32 at, char *to, int n), diskwrite(int f, i32 at, char *from, int n);
void disktrim(int f, i32 size), disksettle(int f), diskclose(int f);
#ifndef OS9
void farget(int b, unsigned at, void *to, int n);
#endif
