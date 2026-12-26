#ifndef _ERRNO_H
#define _ERRNO_H
extern int errno;               /* OS-9's number, or one of these */
#define EDOM 1
#define ERANGE 2
#define ENOENT 216              /* E$PNNF */
#define EEXIST 218              /* E$CEF */
#define EACCES 214              /* E$FNA */
#define ENOMEM 207              /* E$MemFul */
#define ENOSPC 248              /* E$Full */
#endif
