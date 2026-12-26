#ifndef _STDARG_H
#define _STDARG_H
typedef char *va_list;
#define va_start(ap, last) ((void)((ap) = (char *)&(last) + sizeof(last)))
#define va_arg(ap, type) (*(type *)(((ap) += (sizeof(type) + 1) & ~1) - ((sizeof(type) + 1) & ~1)))
#define va_end(ap) ((void)0)
#endif
