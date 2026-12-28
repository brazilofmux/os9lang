/* A number into an edited field. The rules are those of the standard: ZERO SUPPRESSION, FLOATING and SIMPLE INSERTION */
#include "cb.h"

/* d: as many digits as the picture has places for: 9, Z, *, and + - $ but for the first of them, if there are two or more */
void cb_edit(char *to, struct field *f, char *d, int neg)
{
    char *p, *q, *first = 0, *last = 0, *mark = to, *stop = 0;
    int c, zero = 1, all = 1, fl = 0, stars = 0, sig = 0, started = 0, k;

    for (k = 0; k < f->digits; k++) if (d[k] != '0') { zero = 0; break; }
    if (zero) neg = 0;
    if (zero && f->flags & BLANKZERO) { memset(to, ' ', f->size); return; }
    for (p = f->pic; (c = *p) != 0; p++) {              /* which one floats, and from where to where */
        if (c == 'C' || c == 'D') { p++; continue; }
        if (c == '9') all = 0;
        else if (c == '*') { stars = 1; started = 1; }
        else if (c == 'Z') started = 1;
        else if (c == '+' || c == '-' || c == '$') {
            for (q = p + 1; *q && *q != c; q++) ;
            if (*q && !fl) { fl = c; first = p; }
            if (c == fl) last = p;
        }
    }
    if (fl) {
        started = 1;
        for (stop = last; stop[1] && strchr(",B0/", stop[1]); stop++) ;
    }
    if (zero && all && started) {
        if (!stars) { memset(to, ' ', f->size); return; }
        for (p = f->pic; (c = *p) != 0; p++) *to++ = c == '.' ? '.' : '*';
        return;
    }
    started = 0;
    for (p = f->pic; (c = *p) != 0; p++) {
        if (fl && p >= first && p <= stop) {            /* in the floating string */
            if (c == fl) {
                if (p == first) { *to = ' '; mark = to++; }
                else {
                    k = *d++;
                    if (!sig && k == '0') *to = ' ', mark = to++;
                    else {
                        if (!sig) { sig = 1; *mark = fl == '$' ? '$' : neg ? '-' : fl == '+' ? '+' : ' '; }
                        *to++ = k;
                    }
                }
            } else if (c == '.') {
                if (!sig) { sig = 1; *mark = fl == '$' ? '$' : neg ? '-' : fl == '+' ? '+' : ' '; }
                *to++ = '.';
            } else if (sig) *to++ = c == 'B' ? ' ' : c;
            else { *to = ' '; mark = to++; }
            if (p == stop && !sig) { sig = 1; *mark = fl == '$' ? '$' : neg ? '-' : fl == '+' ? '+' : ' '; }
            continue;
        }
        switch (c) {
        case 'Z': case '*':
            started = 1;
            k = *d++;
            if (!sig && k == '0') *to++ = c == '*' ? '*' : ' ';
            else { sig = 1; *to++ = k; }
            break;
        case '9': sig = 1; *to++ = *d++; break;
        case '.': sig = 1; *to++ = '.'; break;
        case 'B': case '0': case '/': case ',':
            if (started && !sig) *to++ = stars ? '*' : ' ';
            else *to++ = c == 'B' ? ' ' : c;
            break;
        case '+': *to++ = neg ? '-' : '+'; break;
        case '-': *to++ = neg ? '-' : ' '; break;
        case 'C': case 'D':
            p++;
            *to++ = neg ? c : ' ';
            *to++ = neg ? *p : ' ';
            break;
        default: *to++ = c;
        }
    }
}
