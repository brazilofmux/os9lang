/* Memory outside of the program's 64K, in blocks of 8192 bytes. It is not reached by pointers, but copied from and to */
#ifndef _FAR_H
#define _FAR_H
int faralloc(void);                             /* a block: its number, or 0. They go back when the program ends */
void farfree(int block);
void farget(int block, unsigned at, void *to, int n);
void farput(int block, unsigned at, const void *from, int n);
#endif
