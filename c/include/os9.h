/* OS-9's own calls. _os9 is -1 if the call fails; then errno says why */
#ifndef _OS9_H
#define _OS9_H
struct registers { unsigned char rg_cc, rg_a, rg_b, rg_dp; unsigned rg_x, rg_y, rg_u; };
int _os9(int code, struct registers *r);
#define F_FORK 0x03
#define F_WAIT 0x04
#define F_EXIT 0x06
#define F_SEND 0x08
#define F_ICPT 0x09
#define F_SLEEP 0x0a
#define F_ID 0x0c
#define F_PERR 0x0f
#define F_TIME 0x15
#define I_DUP 0x82
#define I_CREATE 0x83
#define I_OPEN 0x84
#define I_MAKDIR 0x85
#define I_CHGDIR 0x86
#define I_DELETE 0x87
#define I_SEEK 0x88
#define I_READ 0x89
#define I_WRITE 0x8a
#define I_READLN 0x8b
#define I_WRITLN 0x8c
#define I_GETSTT 0x8d
#define I_SETSTT 0x8e
#define I_CLOSE 0x8f
#define SS_OPT 0
#define SS_READY 1
#define SS_SIZE 2
#define SS_POS 5
#define SS_EOF 6
int _terminal(int path);                /* is it one? */
int _ready(int path);                   /* is there something to read? */
void _sleep(int ticks);                 /* 60ths of a second (or 50ths) */
void _now(unsigned char *t);            /* 6 bytes: year - 1900, month, day, hour, minute, second */
void _catch(char *flag);                /* a signal, as Break sends, does not end the program any more, but adds 1 to *flag */
int _block(void);                       /* 8K of memory: the block's number, or 0. They go back when the program ends */
void _giveback(int block);
#endif
