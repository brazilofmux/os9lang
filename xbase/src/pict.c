/* PICTURE and FUNCTION: how a value is shown, and what may be typed in its places */
#include "xb.h"
#include "screen.h"

/* "@! 999" is functions and a template; FUNCTION has the first part alone */
static void functions(struct pict *q, char *s, char *e)
{
    for (; s < e; s++) switch (toupper(*s & 255)) {
    case '!': q->bang = 1; break;
    case '(': q->paren = 1; break;
    case ')': q->close = 1; break;
    case 'A': q->alpha = 1; break;
    case 'B': q->left = 1; break;
    case 'C': q->credit = 1; break;
    case 'D': q->date = 1; break;
    case 'E': q->swap = 1; break;
    case 'K': q->first = 1; break;
    case 'R': q->only = 1; break;
    case 'S': for (q->wide = 0; s + 1 < e && isdigit(s[1] & 255); s++) q->wide = q->wide * 10 + s[1] - '0'; break;
    case 'X': q->debit = 1; break;
    case 'Z': q->clear = 1; break;
    }
}

void picture(struct pict *q, char *f, int nf, char *s, int n)
{
    char *e = s + n, *b;

    memset(q, 0, sizeof *q);
    if (nf) functions(q, *f == '@' ? f + 1 : f, f + nf);
    if (n && *s == '@') {
        for (b = s; b < e && *b != ' '; b++) ;
        functions(q, s + 1, b);
        s = b < e ? b + 1 : e;
    }
    q->t = s; q->n = e - s;
}

#define DIGIT(c) ((c) == '9' || (c) == '#' || (c) == '$' || (c) == '*')
#define PLACE(c) ((c) == '9' || (c) == '#' || (c) == '!' || (c) == 'A' || (c) == 'N' || (c) == 'X' || (c) == 'L' || (c) == 'Y')

/* a number in w places. One below 1 needs no 0 before its point */
static void inplaces(struct value *v, int w, int dec, char *to)
{
    char buf[140];

    writenumber(v, w, dec, to);
    if (*to != '*' || !dec || w > dec + 2) return;
    writenumber(v, w + 1, dec, buf);
    if (*buf == '0') memcpy(to, buf + 1, w + 1);
    else if (*buf == '-' && buf[1] == '0') { memcpy(to, buf + 1, w + 1); *to = '-'; }
}

static int numeral(struct pict *q, struct value *v, char *to)
{
    char buf[140], c, *o = to;
    struct value a;
    int w = 0, dec = 0, point = 0, j, k, minus, bad, lead = 1;

    if (q->n) {
        for (k = 0; k < q->n; k++) {
            c = q->t[k];
            if (DIGIT(c)) { w++; if (point) dec++; } else if (c == '.' && !point) { point = 1; w++; }
        }
        if (!w || w > 130) { memcpy(to, q->t, q->n < 130 ? q->n : 130); return q->n < 130 ? q->n : 130; }
        inplaces(v, w, dec, buf);
    } else { w = text(v, buf); for (k = 0; buf[k] && buf[k] != '.'; k++) ; if (buf[k]) dec = w - k - 1; }
    bad = *buf == '*';
    for (k = 0; buf[k] == ' '; k++) ;
    minus = !bad && buf[k] == '-';
    if (bad && q->debit && real(v) < 0.0) minus = 1;     /* its sign needs no place */
    if (minus && (q->paren || q->close || q->debit)) { a = *v; negate(&a); if (q->n) inplaces(&a, w, dec, buf); else writenumber(&a, w, dec, buf); bad = *buf == '*'; }
    if (q->n) for (j = k = 0, point = 0; k < q->n; k++) {
        c = q->t[k];
        if (DIGIT(c)) {
            if (buf[j] == ' ') { *o++ = c == '*' || c == '$' ? c : ' '; j++; } else { if (isdigit(buf[j] & 255) || bad) lead = 0; *o++ = buf[j++]; }
        } else if (c == '.' && !point) { *o++ = bad ? '.' : buf[j]; j++; point = 1; lead = 0; }
        else if (c == ',' && lead) { *o = k && q->t[k - 1] == '*' && o[-1] == '*' ? '*' : k && o[-1] == '-' ? '-' : ' '; if (*o == '-') o[-1] = ' '; o++; }
        else *o++ = c;
    } else { memcpy(to, buf, w); o = to + w; }
    if (minus && (q->paren || q->close)) {
        k = 0;
        if (q->close && !q->paren) { while (to[k + 1] == ' ') k++; }
        to[k] = '('; *o++ = ')';
    }
    if (q->swap) for (k = 0; k < o - to; k++) if (to[k] == '.') to[k] = ','; else if (to[k] == ',') to[k] = '.';
    w = o - to;
    if (q->clear && real(v) == 0.0) memset(to, ' ', w);
    if (q->left) { for (k = 0; k < w && to[k] == ' '; k++) ; memmove(to, to + k, w - k); memset(to + w - k, ' ', k); }
    if (q->credit && real(v) > 0.0) { memcpy(to + w, " CR", 3); w += 3; }
    if (q->debit && minus) { memcpy(to + w, " DB", 3); w += 3; }
    return w;
}

int formatted(struct pict *q, struct value *v, char *to)
{
    char c, d;
    int k, i, n = 0, b;

    switch (v->t) {
    case 'N': case 'F': n = numeral(q, v, to); break;
    case 'D':
        b = set.date; if (q->swap) set.date = 2;        /* BRITISH */
        n = text(v, to); set.date = b;
        break;
    case 'L':
        c = 0; d = v->u.l != 0;
        for (k = 0; k < q->n; k++) {
            b = toupper(q->t[k] & 255);
            if (PLACE(b)) { if (!c) { to[n++] = b == 'Y' ? (d ? 'Y' : 'N') : d ? 'T' : 'F'; c = 1; if (!q->only) break; } }
            else if (q->only) to[n++] = q->t[k];
        }
        if (!c) to[n++] = d ? 'T' : 'F';
        if (q->clear && !d) memset(to, ' ', n);
        break;
    case 'C':
        if (!q->n) { memcpy(to, v->u.s, n = v->len); }
        else for (k = i = 0; k < q->n && n < LONGEST; k++) {
            c = q->t[k]; b = toupper(c & 255);
            if (i >= v->len && !q->only) break;
            if (!PLACE(b)) { to[n++] = c; if (!q->only) i++; continue; }
            d = i < v->len ? v->u.s[i] : ' '; i++;
            to[n++] = b == '!' ? toupper(d & 255) : b == 'Y' ? (strchr("YyTt", d) ? 'Y' : 'N') : d;
        }
        if (q->bang) for (k = 0; k < n; k++) to[k] = toupper(to[k] & 255);
        if (q->left) { for (k = 0; k < n && to[k] == ' '; k++) ; memmove(to, to + k, n - k); memset(to + n - k, ' ', k); }
        if (q->clear) memset(to, ' ', n);
        if (q->wide && n > q->wide) n = q->wide;
        break;
    }
    return n;
}

/* the places of what formatted() makes: 9 a digit, # one or a sign or a blank, A a letter, N one or a digit, L T F Y N, ! and X anything, D a date's */
int maskof(struct pict *q, struct value *v, char *to)
{
    char buf[LONGEST + 8], c;
    int n, k, wide = q->wide, b = q->clear;

    q->wide = 0; q->clear = 0;
    n = formatted(q, v, buf);
    q->wide = wide; q->clear = b;
    for (k = 0; k < n; k++) switch (v->t) {
    case 'D': to[k] = isdigit(buf[k] & 255) || buf[k] == ' ' ? 'D' : 0; break;
    case 'N': case 'F': to[k] = q->n ? (k < q->n && DIGIT(q->t[k]) ? q->t[k] == '9' ? '9' : '#' : 0) : buf[k] != '.' && buf[k] != ',' ? '#' : 0; break;
    case 'L': c = k < q->n ? toupper(q->t[k] & 255) : 'L'; to[k] = c == 'Y' ? 'Y' : !PLACE(c) ? 0 : 'L'; break;
    default:
        c = k < q->n ? toupper(q->t[k] & 255) : 'X';
        to[k] = !q->n ? 'X' : PLACE(c) ? c : 0;
        if (q->alpha && to[k] == 'X') to[k] = 'A';
        if (q->bang && to[k] == 'X') to[k] = '!';
    }
    return n;
}
