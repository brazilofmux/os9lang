/* The machine for the codes of expr.c, and the functions */
#include "xb.h"
#include "codes.h"
#include "table.h"
#include "prog.h"
#include "ndx.h"
#include "screen.h"
#include "memo.h"

struct value stack[STACK], *sp = stack, *base = stack;
int ended;
#define ROOM 2600
static char chars[ROOM];                /* characters that belong to nobody: until the command is done */
char *top = chars, *topfloor = chars;
void forgetchars(void) { top = topfloor; }

char *room(int n)
{
    char *s = top;

    if (n > LONGEST) error(E_LONG);
    if (n > ROOM - (top - chars)) error(E_MEMORY);
    top += n;
    return s;
}

struct room { struct room *next; };
struct room *rooms = 0;
struct room *roomfloor = 0;
char *room1(int n)
{
    struct room *r = malloc(sizeof *r + n);

    if (!r) error(E_MEMORY);
    r->next = rooms; rooms = r;
    return (char *)(r + 1);
}
void forgetroom(void) { struct room *r; while ((r = rooms) != roomfloor) { rooms = r->next; free(r); } }

void result(char *s, int n) { sp->t = 'C'; sp->len = n; sp->dec = 0; sp->u.s = s; }
static void logical(int b) { sp->t = 'L'; sp->len = sp->dec = 0; sp->u.l = b != 0; }

/* SET EXACT OFF: a may be longer. ON: blanks at the end do not count */
int same(struct value *a, struct value *b, int exactly)
{
    int n = a->len, m = b->len, k;

    if (exactly) {
        while (n && a->u.s[n - 1] == ' ') n--;
        while (m && b->u.s[m - 1] == ' ') m--;
    }
    k = memcmp(a->u.s, b->u.s, n < m ? n : m);
    if (k) return k < 0 ? -1 : 1;
    if (n == m || (!exactly && n > m)) return 0;
    return n < m ? -1 : 1;
}

static int find(char *what, int n, char *s, int m, int from)
{
    if (!n) return -1;
    for (; from + n <= m; from++) if (s[from] == *what && !memcmp(s + from, what, n)) return from;
    return -1;
}

void plus(struct value *a, struct value *b, int minus)
{
    char *s;
    int n, m;
    i32 d;

    aschars(a); aschars(b);
    if (NUMERIC(a) && NUMERIC(b)) add(a, b, minus);
    else if (a->t == 'C' && b->t == 'C') {
        n = a->len; m = b->len;
        if (n + m > LONGEST) error(E_LONG);
        if (a->u.s + n == top && a->u.s >= chars) { s = a->u.s; room(m); }      /* a is there already */
        else { s = room(n + m); memcpy(s, a->u.s, n); }
        if (minus) while (n && s[n - 1] == ' ') n--;
        memmove(s + n, b->u.s, m);
        if (minus) memset(s + n + m, ' ', a->len - n);
        a->u.s = s; a->len += m;
    } else if (a->t == 'D' && b->t == 'D' && minus) whole(a, a->u.l - b->u.l);
    else {
        if (b->t == 'D' && NUMERIC(a) && !minus) { struct value t; t = *a; *a = *b; *b = t; }
        if (a->t != 'D' || !NUMERIC(b)) error(E_TYPE);
        if (a->u.l) {                   /* a date that is none stays none */
            truncate1(b);
            if (b->t != 'N' || b->dec) error(E_OVERFLOW);
            d = a->u.l + (minus ? -b->u.l : b->u.l);
            a->u.l = d < 1721426L || d > 5373484L ? 0L : d;     /* the years 1 to 9999 */
        }
    }
}

int order(struct value *a, struct value *b)
{
    if (NUMERIC(a) && NUMERIC(b)) return compare(a, b);
    aschars(a); aschars(b);
    if (a->t != b->t || a->t == 'U' || a->t == 'A') error(E_TYPE);
    if (a->t == 'C') return same(a, b, set.exact);
    return a->u.l < b->u.l ? -1 : a->u.l > b->u.l;
}

#define MANY 1000000000L
#ifdef OS9
#define GET(to, c) (to) = *(i32 *)(c)
#else
#define GET(to, c) memcpy(&(to), c, 4)
#endif
struct value *run(int at)
{
    register byte *c = code + at;
    struct value *b;
    struct var *v;
    int k;

    for (;;) {
        k = *c++;
        if (k <= K_IN && k) {
            b = sp--;
            if (sp->t == 'N' && b->t == 'N' && sp->dec == b->dec && (k <= K_SUB || (k >= K_EQ && k <= K_GE))) {        /* as most are */
                i32 x = sp->u.l, y = b->u.l;
                if (k > K_SUB) {
                    k = k == K_LT ? x < y : k == K_GT ? x > y : k == K_EQ ? x == y : k == K_LE ? x <= y : k == K_GE ? x >= y : x != y;
                    sp->t = 'L'; sp->len = sp->dec = 0; sp->u.l = k;
                    continue;
                }
                if (x < MANY && x > -MANY && y < MANY && y > -MANY) { sp->u.l = k == K_ADD ? x + y : x - y; sp->len = 0; continue; }
            }
            switch (k) {
            case K_ADD: plus(sp, b, 0); continue;
            case K_SUB: plus(sp, b, 1); continue;
            case K_MUL: case K_DIV: case K_MOD: case K_POW:
                if (!NUMERIC(sp) || !NUMERIC(b)) error(E_TYPE);
                if (k == K_MUL) multiply(sp, b); else if (k == K_DIV) divide(sp, b);
                else if (k == K_MOD) remainder1(sp, b); else power(sp, b);
                continue;
            case K_SAME:
                aschars(sp); aschars(b);
                if (sp->t == 'C' && b->t == 'C') { logical(sp->len == b->len && !memcmp(sp->u.s, b->u.s, sp->len)); continue; }
            case K_EQ: logical(order(sp, b) == 0); continue;
            case K_NE: logical(order(sp, b) != 0); continue;
            case K_LT: logical(order(sp, b) < 0); continue;
            case K_GT: logical(order(sp, b) > 0); continue;
            case K_LE: logical(order(sp, b) <= 0); continue;
            case K_GE: logical(order(sp, b) >= 0); continue;
            case K_IN:
                aschars(sp);
                if (sp->t == 'C' && b->t == 'M') { logical(inmemo(sp, b) != 0); continue; }
                if (sp->t != 'C' || b->t != 'C') error(E_TYPE);
                logical(find(sp->u.s, sp->len, b->u.s, b->len, 0) >= 0);
                continue;
            }
        }
        switch (k) {
        case K_END: ended = c - code; return sp;
        case K_NEG: if (!NUMERIC(sp)) error(E_TYPE); negate(sp); break;
        case K_PLUS: if (!NUMERIC(sp)) error(E_TYPE); break;
        case K_NOT: if (sp->t != 'L') error(E_TYPE); sp->u.l = !sp->u.l; break;
        case K_LOGICAL: if (sp->t != 'L') error(E_TYPE); break;
        case K_AND: case K_OR:
            if (sp->t != 'L') error(E_TYPE);
            if ((sp->u.l != 0) == (k == K_OR)) c += c[0] << 8 | c[1]; else { sp--; c += 2; }
            break;
        case K_ELSE:
            if (sp->t != 'L') error(E_TYPE);
            k = sp-- ->u.l != 0;
            if (k) { c += 2; break; }
        case K_JUMP: c += c[0] << 8 | c[1]; break;
        case K_CALL: k = *c++; call(k, *c++); break;
        case K_VALUE: break;
        case K_USER: k = c[2]; callf(SYMBOL(c), k); c += 3; break;
        case K_INDEX: k = *c++; b = sp - k; *b = *element(b, b + 1, k); sp = b; if (b->t == 'U') error(E_VARIABLE); break;
        case K_TEST: if (sp == stack + STACK - 1) error(E_DEEP); sp++; c = test(c); break;
        default:
            if (sp == stack + STACK - 1) error(E_DEEP);
            sp++; sp->len = sp->dec = 0;
            switch (k) {
            case K_NUM: sp->t = 'N'; sp->dec = *c++; sp->len = *c++; GET(sp->u.l, c); c += sizeof sp->u.l; break;
            case K_DBL: sp->t = 'F'; sp->dec = *c++; sp->len = *c++; memcpy(&sp->u.d, c, sizeof sp->u.d); c += sizeof sp->u.d; break;
            case K_STR: k = *c++; result((char *)c, k); c += k; break;
            case K_TRUE: case K_FALSE: logical(k == K_TRUE); break;
            case K_FIELD:
                {
                    struct area *a = aliased(SYMBOL(c));
                    c += 2; k = fieldno(a, SYMBOL(c)); c += 2;
                    if (k < 0) { sp--; error(E_VARIABLE); }
                    getfield(a, k, sp);
                    break;
                }
            case K_NAME:
                v = SYMBOL(c)->v;
                if (here && !(v && v->local) && (k = fieldno(here, SYMBOL(c))) >= 0) { c += 2; getfield(here, k, sp); break; }
            case K_VAR:
                v = SYMBOL(c)->v; c += 2;
                if (!v || v->v.t == 'U') { sp--; error(E_VARIABLE); }
                *sp = v->v;
                break;
            case K_REF: v = known(SYMBOL(c)); c += 2; sp->t = 'R'; sp->u.v = v; break;
            }
        }
    }
}

struct value *eval(int type)
{
    struct value *v = run(expression());

    if (type == 'C') aschars(v);
    if (type && (type == 'N' ? !NUMERIC(v) : v->t != type)) error(type == 'N' ? E_NOTNUMERIC : type == 'C' ? E_NOTCHARACTER : type == 'L' ? E_NOTLOGICAL : E_TYPE);
    return v;
}

/* ---------------------------------------------------------------- functions */
char *fname[] = {
#define F(n, a) #n,
#include "funcs.h"
#undef F
    0
};
char *fargs[] = {
#define F(n, a) a,
#include "funcs.h"
#undef F
    0
};

int findfunction(char *n, int whole)               /* whole: not one that is written with fewer letters */
{
    int k, l = strlen(n);

    if (!strcmp(n, "IIF") || !strcmp(n, "IF")) return F_IIF;
    for (k = 0; k < FUNCS; k++) if (*fname[k] == *n && !strcmp(fname[k], n)) return k;
    if (l >= 4 && !whole) for (k = 0; k < FUNCS; k++) if (*fname[k] == *n && !strncmp(fname[k], n, l)) return k;
    return F_NONE;
}

static char *months[] = { "January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December" };
static char *days[] = { "Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday" };

/* does it have an error? TYPE's answer */
static void type(struct value *a)
{
    jmp_buf here, *old = home;
    char line[LONGEST + 1], *was = p, t = 0, *t0 = top;
    struct value *s = sp;
    int at = mark(-1), f = failed, was1 = current, l = lent;
    char *b = badat;

    memcpy(line, a->u.s, a->len); line[a->len] = 0;
    failed = E_NONE;
    home = &here;
    if (!setjmp(here)) {
        p = line;
        at = expression();
        if (*p) wrong(E_SYNTAX, p);
        t = run(at)->t;
        if (t == 'F') t = 'N';
    }
    home = old; p = was; sp = s;
    if (current != was1) select1(was1);
    lent = l; mark(at); top = t0;
    if (failed == E_UNWIND) error(E_UNWIND);
    t = t ? t : failed == E_VARIABLE ? 'U' : 0;
    failed = f; badat = b;
    s->u.s = room(2); *s->u.s = t; s->t = 'C'; s->len = 1;
    if (!t) { memcpy(s->u.s, "UE", 2); s->len = 2; }
}

/* the area with that name: an alias, a letter from A to J, or FIELD for the current one */
struct area *aliased(struct sym *s)
{
    int k;

    for (k = 0; k < AREAS; k++) if (areas[k] && areas[k]->alias == s) return areas[k];
    k = *s->name - 'A';
    if (!s->name[1] && k < AREAS && areas[k]) return areas[k];
    if (!strcmp(s->name, "FIELD")) return needed();
    error(E_ALIAS);
    return 0;
}

static int number2(struct value *v, int otherwise) { return v ? integer(v) : otherwise; }

/* its n arguments are on the stack: function f puts one value there for them */
void call(int f, int n)
{
    struct value *a, *b, *c;
    char *s, *t, *form;
    int k, m, j, l, ymd[3];
    i32 d;

    if (!n) { if (sp == stack + STACK - 1) error(E_DEEP); sp[1].t = 0; }
    a = n ? sp - n + 1 : sp + 1; b = n > 1 ? a + 1 : 0; c = n > 2 ? a + 2 : 0;
    if (n && memofunction(f, a, n)) { sp = a; return; }
    for (k = 0, form = fargs[f]; k < n; k++) {
        j = toupper(form[k]);
        if (j == 'C') aschars(a + k);
        if (a[k].t == 'R' || (a[k].t == 'A' && f != F_LEN && f != F_EMPTY && (f < F_ACOPY || f > F_ASORT))) error(E_ARGUMENT);
        if (j != 'X' && (j == 'N' ? !NUMERIC(a + k) : a[k].t != j)) error(E_ARGUMENT);
    }
    sp = a; s = a->u.s; l = a->len;
    if (here && f >= F_ALIAS && f <= F_SELECT) { GATE; if (here->stale) resolve(here); }
    switch (f) {
    case F_ABS: if (a->t == 'N' ? a->u.l < 0 : a->u.d < 0.0) negate(a); break;
    case F_INT: truncate1(a); break;
    case F_ROUND: round1(a, integer(b)); break;
    case F_MOD: modulo(a, b); break;
    case F_EXP: function1(a, 1); break;
    case F_LOG: function1(a, 2); break;
    case F_SQRT: function1(a, 3); break;
    case F_MAX: case F_MIN:
        if (a->t == 'C' || a->t == 'L') error(E_ARGUMENT);
        k = order(a, b);
        if (f == F_MAX ? k < 0 : k > 0) *a = *b;
        break;
    case F_ASC: whole(a, l ? (i32)(*s & 255) : 0L); break;
    case F_LEN: if (a->t == 'A') l = a->u.a->rows; else if (a->t != 'C') error(E_ARGUMENT); whole(a, (i32)l); break;
    case F_CHR: k = integer(a); t = room(1); *t = k; result(t, 1); break;
    case F_VAL:
        readnumber(s, l, a);            /* as wide, and with as many decimals, as there are characters for */
        for (k = 0; k < l && s[k] != '.'; k++) ;
        k = l > k ? l - k - 1 : 0;
        if (k > a->dec) rescale(a, k > 15 ? 15 : k);
        m = k + 2 - !k + (a->t == 'N' && a->u.l < 0);
        if (a->t == 'N') a->len = l && l < m ? m : l - (k ? k + 1 : 0) > 10 ? 0 : l;
        break;
    case F_STR: case F_STRZERO:
        k = b ? integer(b) : a->len ? a->len : width(a); m = c ? integer(c) : b ? 0 : a->dec;
        if (k < 1 || k > 120 || m < 0) error(E_ARGUMENT);
        if (m > 15) m = 15;
        t = room(k + 1); writenumber(a, k, m, t);
        if (f == F_STRZERO) {
            for (j = 0; j < k && t[j] == ' '; j++) t[j] = '0';
            if (j < k && t[j] == '-') { t[j] = '0'; *t = '-'; }
        }
        result(t, k);
        break;
    case F_UPPER: case F_LOWER:
        t = room(l);
        for (k = 0; k < l; k++) t[k] = f == F_UPPER ? toupper(s[k] & 255) : tolower(s[k] & 255);
        a->u.s = t;
        break;
    case F_ISALPHA: logical(l && isalpha(*s & 255)); break;
    case F_ISDIGIT: logical(l && isdigit(*s & 255)); break;
    case F_ISUPPER: logical(l && isupper(*s & 255)); break;
    case F_ISLOWER: logical(l && islower(*s & 255)); break;
    case F_ALLTRIM: case F_LTRIM: while (l && *s == ' ') { s++; l--; } if (f == F_LTRIM) { result(s, l); break; }
    case F_TRIM: case F_RTRIM: while (l && s[l - 1] == ' ') l--; result(s, l); break;
    case F_LEFT: k = integer(b); a->len = k < 0 ? 0 : k < l ? k : l; break;
    case F_RIGHT: k = integer(b); if (k < 0) k = 0; if (k < l) result(s + l - k, k); break;
    case F_SUBSTR:
        k = integer(b);
        if (k < 0) { k += l; if (k < 0) k = 0; } else if (k) k--;
        if (k > l) k = l;
        m = number2(c, l); if (m < 0) m = 0;
        result(s + k, m < l - k ? m : l - k);
        break;
    case F_AT: k = find(s, l, b->u.s, b->len, 0); whole(a, k + 1L); break;
    case F_RAT:
        for (m = -1, k = -1; (k = find(s, l, b->u.s, b->len, k + 1)) >= 0; ) m = k;
        whole(a, m + 1L);
        break;
    case F_SPACE: case F_REPLICATE:
        k = integer(f == F_SPACE ? a : b);
        if (k < 0) k = 0;
        if (f == F_SPACE) { s = " "; l = 1; }
        if (l && k > LONGEST / l) error(E_LONG);
        t = room(l * k);
        for (m = 0; m < k; m++) memcpy(t + m * l, s, l);
        result(t, l * k);
        break;
    case F_STUFF:
        k = integer(b); m = integer(c); b = a + 3;
        if (k > 0) k--; else k = 0;
        if (k > l) k = l;
        if (m < 0) m = 0;
        if (m > l - k) m = l - k;
        if (l - m + b->len > LONGEST) error(E_LONG);
        t = room(l - m + b->len);
        memcpy(t, s, k); memcpy(t + k, b->u.s, b->len); memcpy(t + k + b->len, s + k + m, l - k - m);
        result(t, l - m + b->len);
        break;
    case F_STRTRAN:                     /* (in, what, by what, from which one on, how many) */
        m = n > 3 ? integer(a + 3) : 1; n = n > 4 ? integer(a + 4) : 32000;
        t = room(LONGEST);              /* (as much as it can be; what is not used goes back) */
        for (j = 0; l; ) {
            if (n > 0 && b->len && b->len <= l && !memcmp(s, b->u.s, b->len) && --m < 1) {
                k = c ? c->len : 0;
                if (j + k > LONGEST) error(E_LONG);
                if (k) memcpy(t + j, c->u.s, k);
                j += k; s += b->len; l -= b->len; n--;
            } else {
                k = m >= 1 && b->len && b->len <= l && !memcmp(s, b->u.s, b->len) ? b->len : 1;
                if (j + k > LONGEST) error(E_LONG);
                memcpy(t + j, s, k); j += k; s += k; l -= k;
            }
        }
        top = t + j;
        result(t, j);
        break;
    case F_PADL: case F_PADR: case F_PADC:
        k = integer(b); if (k < 0) k = 0;
        if (k > LONGEST) error(E_LONG);
        m = c && c->len ? *c->u.s : ' ';
        if (a->t != 'C') {
            t = room(140); l = text(a, t); s = t;
            while (l && *s == ' ') { s++; l--; }
            top = s + l;
        }
        if (l >= k) { result(s, k); break; }
        t = room(k); memset(t, m, k);
        memcpy(t + (f == F_PADL ? k - l : f == F_PADR ? 0 : (k - l) / 2), s, l);
        result(t, k);
        break;
    case F_EMPTY:
        if (a->t == 'C') { while (l && (s[l - 1] == ' ' || (s[l - 1] >= 9 && s[l - 1] <= 13))) l--; logical(!l); }
        else if (a->t == 'A') logical(0);
        else logical(a->t == 'F' ? a->u.d == 0.0 : a->u.l == 0);
        break;
    case F_TYPE: type(a); break;
    case F_DATE: a->t = 'D'; a->dec = a->len = 0; a->u.l = today(); break;
    case F_CTOD: d = readdate(s, l); a->t = 'D'; a->len = 0; a->u.l = d; break;
    case F_DTOC: t = room(12); d = a->u.l; result(t, writedate(d, t)); break;
    case F_DTOS:
        t = room(20); dayof(a->u.l, ymd);
        if (a->u.l) sprintf(t, "%04d%02d%02d", ymd[0], ymd[1], ymd[2]); else memset(t, ' ', 8);
        result(t, 8);
        break;
    case F_DAY: dayof(a->u.l, ymd); whole(a, (i32)ymd[2]); a->len = 3; break;
    case F_MONTH: dayof(a->u.l, ymd); whole(a, (i32)ymd[1]); a->len = 3; break;
    case F_YEAR: dayof(a->u.l, ymd); whole(a, (i32)ymd[0]); a->len = 5; break;
    case F_DOW: whole(a, a->u.l ? (a->u.l + 1) % 7 + 1 : 0L); a->len = 3; break;
    case F_CDOW: t = a->u.l ? days[(int)((a->u.l + 1) % 7)] : ""; result(t, strlen(t)); break;
    case F_CMONTH: dayof(a->u.l, ymd); t = a->u.l ? months[ymd[1] - 1] : ""; result(t, strlen(t)); break;
    case F_SECONDS: whole(a, seconds()); break;
    case F_TIME:
        d = seconds(); t = room(16);
        sprintf(t, "%02d:%02d:%02d", (int)(d / 3600), (int)(d % 3600 / 60), (int)(d % 60));
        result(t, 8);
        break;
    case F_OS: result("NitrOS-9", 8); break;
    case F_BOF: logical(here && here->bof); break;
    case F_EOF: logical(here && here->eof); break;
    case F_FOUND: logical(here && here->found); break;
    case F_DELETED: if (here) load(here); logical(here && *here->buf == '*'); break;
    case F_RECNO: whole(a, here ? here->rec : 0L); break;
    case F_LASTREC: case F_RECCOUNT: whole(a, here ? here->count : 0L); break;
    case F_RECSIZE: whole(a, here ? (i32)here->length : 0L); break;
    case F_FCOUNT: whole(a, here ? (i32)here->fields : 0L); break;
    case F_LUPDATE: a->t = 'D'; a->len = a->dec = 0; a->u.l = here ? here->updated : 0L; break;
    case F_DBF: s = here ? here->name : ""; result(s, strlen(s)); break;
    case F_FIELD: k = integer(a); s = here && k > 0 && k <= here->fields ? here->f[k - 1].name->name : ""; result(s, strlen(s)); break;
    case F_ALIAS: k = n ? integer(a) - 1 : current; s = k >= 0 && k < AREAS && areas[k] ? areas[k]->alias->name : ""; result(s, strlen(s)); break;
    case F_SELECT:
        m = current;
        if (n && a->t == 'C') {
            for (t = room(l + 1), k = 0; k < l; k++) t[k] = toupper(s[k] & 255);
            t[l] = 0;
            for (m = 0; m < AREAS && !(areas[m] && !strcmp(areas[m]->alias->name, t)); m++) ;
            if (m == AREAS) m = -1;
        }
        whole(a, m + 1L);
        break;
    case F_INDEXORD: whole(a, here ? (i32)here->order : 0L); break;
    case F_INDEXKEY: case F_NDX:
        k = integer(a);
        if (!k && f == F_INDEXKEY && here) k = here->order;
        s = here && k > 0 && k <= here->nix ? f == F_NDX ? here->ix[k - 1]->name : here->ix[k - 1]->key->text : "";
        result(s, strlen(s));
        break;
    case F_DBFILTER: s = here && here->filter ? here->filter->text : ""; result(s, strlen(s)); break;
    case F_DBRELATION: case F_DBRSELECT:
        {
            struct relation *r = here ? here->relations : 0;
            for (k = integer(a); r && --k > 0; ) r = r->next;
            if (f == F_DBRSELECT) whole(a, r ? r->child->no + 1L : 0L);
            else { s = r ? r->key->text : ""; result(s, strlen(s)); }
        }
        break;
    case F_FILE:
        t = room(l + 1); memcpy(t, s, l); t[l] = 0;
        logical(exists(t));
        break;
    default:
        if (!sharefunction(f, a, n) && !arrayfunction(f, a, n) && !progfunction(f, a, n)) screenfunction(f, a, n);
        break;
    case F_VERSION: result("xBase 0.3", 9); break;
    }
}
