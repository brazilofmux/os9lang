/* OPEN, CLOSE, READ, WRITE, REWRITE */
#include "file.h"

void cb_perform(int k, int to);
int cb_int(char *p, struct field *f);

static struct file *opened = 0;
static uchar ends = 0;

static void say(char *s) { fputs(s, stderr); }

char *cb_filename(struct file *f)
{
    static char s[82];
    word n = f->nname;

    while (n && f->name[n - 1] == ' ') n--;
    if (n > 80) n = 0;
    memcpy(s, f->name, n);
    s[n] = 0;
    return s;
}

/* The statement ends with this file status. how: 1 if it has a phrase for what is no error (AT END). 0: it was done, 1: that phrase's
 * turn, 2: an error. Without a phrase it is that of a section of DECLARATIVES, or the program looks at FILE STATUS; or it ends */
int cb_result(struct file *f, int st, int how)
{
    int k, *u = f->use;
    char s[3];

    s[0] = st / 10 + '0'; s[1] = st % 10 + '0'; s[2] = 0;
    if (f->status) { f->status[0] = s[0]; f->status[1] = s[1]; }
    if (st < 10) return 0;
    if (st < 30 && how) return 1;
    k = f->mode ? f->mode : f->tried;
    if (k) k = u[k - 1];
    else if (u[0] == u[1] && u[1] == u[2] && u[2] == u[3]) k = *u;     /* never opened: only one for this file */
    if (k) cb_perform(k, k);
    else if (!f->status) {
        fflush(stdout);
        say("file status "); say(s); say(": "); say(cb_filename(f)); say("\n");
        exit(1);
    }
    return 2;
}

/* a file status for errno */
int cb_error(int st)
{
    switch (errno) {
    case ENOSPC: case 217: return 34;           /* 217: it is in too many pieces */
    case ENOENT: return 35;
    case EACCES: case 242: return 37;           /* write protected */
    case 215: return 31;                        /* this is no name */
    case 252: case 253: return 61;              /* somebody else has it */
    }
    return st;
}

word cb_trim(char *s, word n)
{
    while (n && s[n - 1] == ' ') n--;
    return n;
}

/* n bytes, or as many as there are: stretches of the file's buffer, not one after another as fread does it */
static word get(char *to, word n, FILE *g)
{
    word k = 0, m;
    int c;

    while (k < n) {
        if (!(g->_flag & _IN) || !g->_n) {      /* (this reads the next ones) */
            if ((c = fgetc(g)) == EOF) break;
            to[k++] = c;
            continue;
        }
        m = n - k;
        if (m > g->_n) m = g->_n;
        memcpy(to + k, g->_p, m);
        g->_p += m; g->_n -= m; k += m;
    }
    return k;
}

/* a line's first n characters. more: there were others. How many; -1 at the end */
static int getline(char *to, word n, FILE *g, int *more)
{
    word k = 0, m, j;
    int c, some = 0;
    char *e;

    for (;; some = 1) {
        if (!(g->_flag & _IN) || !g->_n) {
            if ((c = fgetc(g)) == EOF) return some ? k : -1;
            if (c == '\n') return k;
            if (k < n) to[k++] = c; else *more = 1;
            continue;
        }
        m = g->_n;
        if ((e = memchr(g->_p, '\n', m)) != 0) m = e - g->_p;
        j = n - k;
        if (j < m) *more = 1; else j = m;
        memcpy(to + k, g->_p, j);
        k += j;
        if (e) m++;
        g->_p += m; g->_n -= m;
        if (e) return k;
    }
}

/* and out */
static void bytes(char *s, word n, FILE *g)
{
    word m;

    while (n) {
        if ((g->_flag & (_OUT | _LINE)) == _OUT) {      /* its buffer never is full: the last one that fits makes it go out */
            m = g->_size - g->_n - 1;
            if (m > n) m = n;
            memcpy(g->_buf + g->_n, s, m);
            g->_n += m; s += m;
            if (!(n -= m)) break;
        }
        fputc(*s++, g);
        n--;
    }
}

/* the program ends: a last line gets its end */
static void closeall(void)
{
    for (; opened; opened = opened->next) if (opened->at >= BEGUN) fputc('\n', opened->f);
}

/* is it there? */
static int exists(char *s)
{
    struct registers r;

    r.rg_a = 2; r.rg_x = (word)s;
    if (_os9(I_OPEN, &r) < 0) return errno != ENOENT;
    _os9(I_CLOSE, &r);
    return 1;
}

/* a file has 48 pieces at most. If it grows by 8 sectors at a time, as it does if nothing is said, and another one does, too, 96K are its end.
 * So: 32 sectors. What is too much goes back when it is closed */
static void bigpieces(int path)
{
    struct registers r;
    char o[32];
    int was = errno;

    r.rg_a = path; r.rg_b = SS_OPT; r.rg_x = (word)o;
    if (_os9(I_GETSTT, &r) >= 0 && o[0] == 1) {                 /* 1: a disk */
        o[14] = 32;
        r.rg_a = path; r.rg_b = SS_OPT; r.rg_x = (word)o;
        _os9(I_SETSTT, &r);
    }
    errno = was;
}

void cb_open(struct file *f, int mode)
{
    static char *modes[] = { "r", "w", "r+", "a" };
    char *s;
    int st = 0;

    f->tried = mode;
    if (f->mode) { cb_result(f, 41, 0); return; }
    if (f->locked) { cb_result(f, 38, 0); return; }
    f->eof = 0; f->last = f->col = 0; f->at = ABOVE;
    errno = 0;
    if (f->flags & STANDARD) f->f = mode == INPUT ? stdin : stdout;
    else {
        s = cb_filename(f);
        if (!*s) { cb_result(f, 31, 0); return; }
        if (mode == EXTEND && !exists(s)) f->f = 0;     /* (fopen would make one) */
        else f->f = fopen(s, modes[mode - 1]);
        if (!f->f) {
            if (errno != ENOENT || !(f->flags & OPTIONAL)) { cb_result(f, cb_error(30), 0); return; }
            st = 5;
            if (mode == INPUT) f->eof = 1;
            else if (!(f->f = fopen(s, mode == IO ? "w+" : "w"))) { cb_result(f, cb_error(30), 0); return; }
        }
    }
    f->mode = mode;
    if (f->f) {
        if (mode != INPUT) bigpieces(fileno(f->f));
        if (!ends) { ends = 1; atexit(closeall); }
        f->next = opened; opened = f;
    }
    if (f->lin) (*f->lin->open)(f);
    cb_result(f, st, 0);
}

/* how: 1 WITH LOCK, 2 what only a tape can do: the end of a REEL, 4: and NO REWIND */
void cb_close(struct file *f, int how)
{
    struct file **p;
    int st = 0;

    if (!f->mode) { cb_result(f, 42, 0); return; }
    if (how == 2) { cb_result(f, 7, 0); return; }
    if (how == 4) st = 7;
    errno = 0;
    if (f->f) {
        if (f->at >= BEGUN) fputc('\n', f->f);
        for (p = &opened; *p != f; p = &(*p)->next) ;
        *p = f->next;
        if (f->flags & STANDARD ? fflush(f->f) : fclose(f->f)) st = cb_error(30);
    }
    f->f = 0; f->mode = f->at = 0;
    if (how == 1) f->locked = 1;
    cb_result(f, st, 0);
}

int cb_read(struct file *f, int how)
{
    static struct field size = { F_COMP5, 0, 2, 5, 0, 0 };
    FILE *g = f->f;
    uchar h[4];
    word n, more = 0, k;
    int st = 0, c;

    if (f->mode != INPUT && f->mode != IO) return cb_result(f, 47, how);
    f->last = 0;
    if (f->eof) {
        if (f->eof == 2) return cb_result(f, 46, how);
        goto end;
    }
    errno = 0;
    n = f->size;
    if (f->org == LINES) {
        c = 0;
        if ((n = getline(f->rec, n, g, &c)) == (word)-1) goto none;
        if (c) st = 4;                          /* what else is in the line is lost */
    } else {
        if (f->org == VARYING) {
            k = get((char *)h, 4, g);
            if (!k) goto none;
            n = *(word *)h - 4;
            if (k < 4 || *(word *)h < 4) return cb_result(f, 30, how);
            if (n > f->size) { more = n - f->size; n = f->size; st = 4; }
        }
        k = get(f->rec, n, g);
        if (k < n) {
            if (!k) goto none;
            n = k; st = 4;
        }
        while (more--) fgetc(g);
    }
    if (ferror(g)) { clearerr(g); return cb_result(f, 30, how); }
    if (n < f->size && f->org != VARYING) memset(f->rec + n, ' ', f->size - n);
    f->last = n;
    if (f->dep) cb_number(f->dep, f->depf, (char *)&n, &size);
    if (!n) f->last = 1;                        /* (an empty line) */
    return cb_result(f, st, how);
none:
    if (ferror(g)) { clearerr(g); return cb_result(f, 30, how); }
end:
    f->eof = 2;
    return cb_result(f, 10, how);
}

/* READ INTO, if the record is not always the same */
void cb_into(struct file *f, char *p, struct field *to)
{
    struct field g;

    g.type = F_ALNUM; g.flags = 0; g.size = f->org == VARYING ? f->last : f->size; g.digits = g.scale = 0; g.pic = 0;
    cb_move(p, to, f->rec, &g);
}

/* text on the line where the printer is; what is there stays, and is printed over */
void cb_ink(struct file *f, char *s, word n)
{
    n = cb_trim(s, n);
    if (f->at < BEGUN) f->at = BEGUN;
    if (!n) return;
    for (; f->col; f->col--) fputc('\b', f->f);         /* (OS-9 cannot return the carriage without a new line) */
    bytes(s, n, f->f);
    f->col = n;
    f->at = INK;
}

void cb_newlines(struct file *f, int n)
{
    if (!n) return;
    while (n--) fputc('\n', f->f);
    f->col = 0;
}

static void print(struct file *f, int how, int n, word size)
{
    if (how != 2) {                             /* AFTER */
        if (n < 0) {
            if (f->at >= BEGUN) cb_newlines(f, 1);
            fputc('\f', f->f);
            f->at = BEGUN;
        } else if (n) {
            cb_newlines(f, f->at == ABOVE ? n - 1 : n);
            f->at = BEGUN;
        }
        cb_ink(f, f->rec, size);
    } else {
        cb_ink(f, f->rec, size);
        if (n < 0) { cb_newlines(f, 1); fputc('\f', f->f); f->at = ABOVE; }
        else if (n) { cb_newlines(f, n); f->at = FRESH; }
    }
    if (f->f->_flag & _LINE) fflush(f->f);              /* somebody can be looking at it */
}

/* n characters of the record, and blanks up to its full length */
static void put(struct file *f, word n)
{
    bytes(f->rec, n, f->f);
    for (; n < f->size; n++) fputc(' ', f->f);
}

static int varying(struct file *f, word *size)
{
    if (f->dep) *size = cb_int(f->dep, f->depf);
    return *size >= f->least && *size <= f->size;
}

/* how: 0 nothing is said, 1 AFTER, 2 BEFORE ADVANCING n lines; n = -1: a page. size: of the record with this name. 0, 2: an error */
int cb_write(struct file *f, int how, int n, word size)
{
    FILE *g = f->f;
    word h[2];
    int st = 0;

    if (f->mode != OUTPUT && f->mode != EXTEND) { f->last = 0; return cb_result(f, 48, 0); }
    errno = 0;
    if (!how) n = 1;
    if (n < -1) n = 0;
    if (f->lin) (*f->lin->write)(f, how, n, size);
    else if (f->org == LINES) print(f, how, n, size);
    else if (f->org == VARYING) {
        if (!varying(f, &size)) return cb_result(f, 44, 0);
        h[0] = size + 4; h[1] = 0;
        bytes((char *)h, 4, g);
        bytes(f->rec, size, g);
    } else put(f, size);
    if (ferror(g)) { clearerr(g); st = cb_error(30); }
    return cb_result(f, st, 0);
}

int cb_rewrite(struct file *f, word size)
{
    FILE *g = f->f;
    long at;
    int st = 0;

    if (f->mode != IO) return cb_result(f, 49, 0);
    if (!f->last) return cb_result(f, 43, 0);
    if (f->org == VARYING && (!varying(f, &size) || size != f->last)) return cb_result(f, 44, 0);
    errno = 0;
    at = ftell(g);
    fseek(g, at - f->last, SEEK_SET);
    if (f->org == VARYING) bytes(f->rec, size, g); else put(f, size);
    fseek(g, at, SEEK_SET);
    f->last = 0;
    if (ferror(g)) { clearerr(g); st = cb_error(30); }
    return cb_result(f, st, 0);
}
