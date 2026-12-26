#ifndef _CTYPE_H
#define _CTYPE_H
int isalnum(int c), isalpha(int c), iscntrl(int c), isdigit(int c), isgraph(int c), islower(int c), isprint(int c),
    ispunct(int c), isspace(int c), isupper(int c), isxdigit(int c), tolower(int c), toupper(int c);
extern unsigned char _ctype[];          /* from EOF, -1 */
#define _UP 1
#define _LO 2
#define _DI 4
#define _SP 8
#define _PU 16
#define _CT 32
#define _XD 64
#define _BL 128
#define isalnum(c) (_ctype[(c) + 1] & (_UP | _LO | _DI))
#define isalpha(c) (_ctype[(c) + 1] & (_UP | _LO))
#define iscntrl(c) (_ctype[(c) + 1] & _CT)
#define isdigit(c) (_ctype[(c) + 1] & _DI)
#define isgraph(c) (_ctype[(c) + 1] & (_UP | _LO | _DI | _PU))
#define islower(c) (_ctype[(c) + 1] & _LO)
#define isprint(c) (_ctype[(c) + 1] & (_UP | _LO | _DI | _PU | _BL))
#define ispunct(c) (_ctype[(c) + 1] & _PU)
#define isspace(c) (_ctype[(c) + 1] & _SP)
#define isupper(c) (_ctype[(c) + 1] & _UP)
#define isxdigit(c) (_ctype[(c) + 1] & (_DI | _XD))
#endif
