#ifndef _STDDEF_H
#define _STDDEF_H
#ifndef NULL
#define NULL ((void *)0)
#endif
#ifndef _SIZE_T
#define _SIZE_T
typedef unsigned size_t;
#endif
typedef int ptrdiff_t;
typedef char wchar_t;
#define offsetof(type, field) ((size_t)&((type *)0)->field)
#endif
