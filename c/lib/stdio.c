#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <errno.h>
#include <os9.h>

int _flush(FILE *f);
int _put(const char *s, int n, FILE *f);
int _get(char *s, int n, FILE *f, int stop);
int _isline(int n);

static FILE *opened(FILE *f, const char *name, const char *mode)
{
    struct registers r;
    int plus = mode[1] == '+' || (mode[1] && mode[2] == '+'), path = -1;
    int access = mode[0] == 'r' && !plus ? 1 : plus ? 3 : 2;

    if (mode[0] != 'w') {
        r.rg_a = access; r.rg_x = (unsigned)name;
        path = _os9(I_OPEN, &r) < 0 ? -1 : r.rg_a;
        if (path < 0 && (mode[0] == 'r' || errno != ENOENT)) return 0;
    }
    if (path < 0) {
        r.rg_a = access; r.rg_b = 0x0b; r.rg_x = (unsigned)name;        /* others may read it */
        if (_os9(I_CREATE, &r) < 0) {
            if (mode[0] != 'w' || errno != EEXIST) return 0;            /* away with the old one */
            r.rg_a = 2; r.rg_x = (unsigned)name;
            _os9(I_DELETE, &r);
            r.rg_a = access; r.rg_b = 0x0b; r.rg_x = (unsigned)name;
            if (_os9(I_CREATE, &r) < 0) return 0;
        }
        path = r.rg_a;
    }
    f->_path = path;
    f->_n = 0;
    f->_size = BUFSIZ + 1;
    f->_buf = malloc(BUFSIZ + 1);
    if (!f->_buf) {
        r.rg_a = path;
        _os9(I_CLOSE, &r);
        errno = ENOMEM;
        return 0;
    }
    f->_flag = (access & 1 ? _READ : 0) | (access & 2 ? _WRITE : 0) | (_isline(path) ? _LINE : 0);
    if (mode[0] == 'a') fseek(f, 0L, SEEK_END);
    return f;
}

FILE *fopen(const char *name, const char *mode)
{
    FILE *f;

    for (f = _iob; f->_flag; f++) if (f == _iob + FOPEN_MAX + 1) return 0;
    return opened(f, name, mode);
}

/* our own buffer, if it is one of malloc's */
static void unbuffer(FILE *f)
{
    if (f->_buf >= (char *)_iob && f->_size == BUFSIZ + 1) free(f->_buf);
}

int fclose(FILE *f)
{
    struct registers r;
    int bad = _flush(f);

    if (f->_flag & _ERR) bad = -1;
    r.rg_a = f->_path;
    if (!(f->_flag & _STR) && _os9(I_CLOSE, &r) < 0) bad = -1;
    f->_flag = 0;
    unbuffer(f);
    return bad;
}

FILE *freopen(const char *name, const char *mode, FILE *f)
{
    fclose(f);
    return opened(f, name, mode);
}

int fflush(FILE *f)
{
    int bad = 0;

    if (f) return _flush(f);
    for (f = _iob; f < _iob + FOPEN_MAX + 2; f++) if (f->_flag && _flush(f)) bad = -1;
    return bad;
}

int setvbuf(FILE *f, char *buf, int mode, size_t size)
{
    if (buf && size > 1 && mode != _IONBF) { unbuffer(f); f->_buf = buf; f->_size = size == BUFSIZ + 1 ? BUFSIZ : size; }
    if (mode != _IOFBF) f->_flag |= _LINE;
    return 0;
}

void setbuf(FILE *f, char *buf)
{
    if (buf) setvbuf(f, buf, _IOFBF, BUFSIZ);
}

/* where path n is, or how long its file is */
static long place(FILE *f, int what)
{
    struct registers r;

    r.rg_a = f->_path; r.rg_b = what;
    if (_os9(I_GETSTT, &r) < 0) return -1;
    return (long)r.rg_x << 16 | r.rg_u;
}

long ftell(FILE *f)
{
    long at = place(f, SS_POS);

    if (at < 0) return at;
    if (f->_flag & _OUT) return at + f->_n;
    return f->_flag & _IN ? at - f->_n : at;
}

int fseek(FILE *f, long at, int from)
{
    struct registers r;

    if (from == SEEK_CUR) at += ftell(f);
    if (_flush(f)) return -1;
    if (from == SEEK_END) at += place(f, SS_SIZE);
    if (at < 0) return -1;
    f->_flag &= ~(_EOF | _IN | _OUT);
    f->_n = 0;
    r.rg_a = f->_path; r.rg_x = at >> 16; r.rg_u = (unsigned)at;
    return _os9(I_SEEK, &r);
}

void rewind(FILE *f)
{
    fseek(f, 0L, SEEK_SET);
    clearerr(f);
}

int fgetpos(FILE *f, fpos_t *at)
{
    *at = ftell(f);
    return *at < 0 ? -1 : 0;
}

int fsetpos(FILE *f, const fpos_t *at)
{
    return fseek(f, *at, SEEK_SET);
}

int ungetc(int c, FILE *f)
{
    if (c == EOF || !(f->_flag & _READ)) return EOF;
    if (!(f->_flag & _IN)) {
        if (_flush(f)) return EOF;
        f->_flag = f->_flag & ~_OUT | _IN;
        f->_n = 0;
    }
    if (!f->_n) f->_p = f->_buf + 1;
    else if (f->_p == f->_buf) return EOF;
    *--f->_p = c;
    f->_n++;
    f->_flag &= ~_EOF;
    return c & 255;
}

char *fgets(char *s, int n, FILE *f)
{
    int k;

    if (n < 1) return 0;
    k = _get(s, n - 1, f, 1);
    if ((k == 0 && n > 1) || f->_flag & _ERR) return 0;
    s[k] = 0;
    return s;
}

char *gets(char *s)
{
    int k = _get(s, 32767, stdin, 1);

    if (k == 0) return 0;
    if (s[k - 1] == '\n') k--;
    s[k] = 0;
    return s;
}

int fputs(const char *s, FILE *f)
{
    int n = strlen(s);

    return _put(s, n, f) == n ? 0 : EOF;
}

int puts(const char *s)
{
    return fputs(s, stdout) ? EOF : putchar('\n');
}

size_t fread(void *p, size_t size, size_t n, FILE *f)
{
    return size ? (unsigned)_get(p, size * n, f, 0) / size : 0;
}

size_t fwrite(const void *p, size_t size, size_t n, FILE *f)
{
    return size ? (unsigned)_put(p, size * n, f) / size : 0;
}

int (feof)(FILE *f) { return feof(f); }
int (ferror)(FILE *f) { return ferror(f); }
void (clearerr)(FILE *f) { clearerr(f); }

int remove(const char *name)
{
    struct registers r;

    r.rg_a = 2; r.rg_x = (unsigned)name;
    return _os9(I_DELETE, &r);
}

/* OS-9 has no call for this: its command does it */
int rename(const char *old, const char *new)
{
    char line[2 * FILENAME_MAX + 10];

    if (strlen(old) + strlen(new) > 2 * FILENAME_MAX) return -1;
    strcpy(line, "rename ");
    strcat(line, old);
    strcat(line, " ");
    strcat(line, new);
    return system(line) ? -1 : 0;
}

char *tmpnam(char *s)
{
    static char name[L_tmpnam];
    static int n;
    struct registers r;
    int k;
    char *p;

    if (!s) s = name;
    _os9(F_ID, &r);
    strcpy(s, "tmp");
    p = s + 3;
    for (k = 1000 + r.rg_a; k; k /= 10) *p++ = k % 10 + '0';
    *p++ = '_';
    for (k = 1000 + n++; k; k /= 10) *p++ = k % 10 + '0';
    *p = 0;
    return s;
}

static char *temps[8];
static int ntemps;

static void away(void)
{
    fflush(0);
    while (ntemps) remove(temps[--ntemps]);
}

FILE *tmpfile(void)
{
    FILE *f;
    char *name;

    if (ntemps == 8 || !(name = malloc(L_tmpnam))) return 0;
    f = fopen(tmpnam(name), "w+");
    if (!f) { free(name); return 0; }
    if (!ntemps) atexit(away);
    temps[ntemps++] = name;
    return f;
}

void perror(const char *s)
{
    if (s && *s) fprintf(stderr, "%s: ", s);
    fprintf(stderr, "%s\n", strerror(errno));
}
