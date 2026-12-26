#ifndef _STDIO_H
#define _STDIO_H
#include <stddef.h>
typedef struct _file {          /* engine/natives.asm knows it, too */
    char *_p;                   /* the next character to read */
    int _n;                     /* how many are left; or how many wait to be written */
    char *_buf;
    int _size;
    unsigned char _flag;
    unsigned char _path;
} FILE;
typedef long fpos_t;
#define _READ 1
#define _WRITE 2
#define _LINE 4
#define _EOF 8
#define _ERR 16
#define _OUT 32
#define _IN 64
#define _STR 128
#define EOF (-1)
#define BUFSIZ 256
#define FOPEN_MAX 14
#define FILENAME_MAX 80
#define L_tmpnam 20
#define TMP_MAX 1000
#define SEEK_SET 0
#define SEEK_CUR 1
#define SEEK_END 2
#define _IOFBF 0
#define _IOLBF 4
#define _IONBF 8
extern FILE _iob[];
#define stdin (&_iob[0])
#define stdout (&_iob[1])
#define stderr (&_iob[2])
FILE *fopen(const char *name, const char *mode);
FILE *freopen(const char *name, const char *mode, FILE *f);
FILE *tmpfile(void);
char *tmpnam(char *s);
int fclose(FILE *f);
int fflush(FILE *f);
int setvbuf(FILE *f, char *buf, int mode, size_t size);
void setbuf(FILE *f, char *buf);
int fseek(FILE *f, long at, int from);
long ftell(FILE *f);
void rewind(FILE *f);
int fgetpos(FILE *f, fpos_t *at);
int fsetpos(FILE *f, const fpos_t *at);
int fgetc(FILE *f);
int fputc(int c, FILE *f);
int getchar(void);
int putchar(int c);
int ungetc(int c, FILE *f);
char *fgets(char *s, int n, FILE *f);
char *gets(char *s);
int fputs(const char *s, FILE *f);
int puts(const char *s);
size_t fread(void *p, size_t size, size_t n, FILE *f);
size_t fwrite(const void *p, size_t size, size_t n, FILE *f);
int printf(const char *form, ...);
int fprintf(FILE *f, const char *form, ...);
int sprintf(char *s, const char *form, ...);
int vprintf(const char *form, char *args);
int vfprintf(FILE *f, const char *form, char *args);
int vsprintf(char *s, const char *form, char *args);
int scanf(const char *form, ...);
int fscanf(FILE *f, const char *form, ...);
int sscanf(const char *s, const char *form, ...);
int remove(const char *name);
int rename(const char *old, const char *new);
void perror(const char *s);
#define getc(f) fgetc(f)
#define putc(c, f) fputc(c, f)
#define feof(f) ((f)->_flag & _EOF)
#define ferror(f) ((f)->_flag & _ERR)
#define clearerr(f) ((void)((f)->_flag &= ~(_EOF | _ERR)))
#define fileno(f) ((f)->_path)
int (feof)(FILE *f), (ferror)(FILE *f);
void (clearerr)(FILE *f);
#endif
