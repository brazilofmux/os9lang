/* cobol -fd club.dbf: the FD and the record of a table that is there, for COPY */
#include "cob.h"

static char *upper(char *s) { char *p; for (p = s; *p; p++) *p = *p == '_' ? '-' : toupper(*p & 255); return s; }

int describetable(char *name)
{
    char h[32], base[32], s[16], t[80], pic[24], *p, *q;
    FILE *f;
    int k, n, dec, left;

    strcpy(t, name);
    p = strrchr(t, '/'); q = strrchr(p ? p : t, '.');
    if (!q) strcat(t, ".dbf");
    f = fopen(t, "rb");
    if (!f) { fprintf(stderr, "cobol: cannot open %s\n", t); return 1; }
    if (fread(h, 1, 32, f) != 32 || (h[0] & 0x7f) != 3) { fprintf(stderr, "cobol: %s is no table of xBase\n", t); return 1; }
    left = ((h[8] & 255) + (h[9] & 255) * 256 - 33) / 32;
    p = p ? p + 1 : t;
    if (q) *q = 0; else *strrchr(p, '.') = 0;
    strncpy(base, p, 24); base[24] = 0; upper(base);
    printf("      *> %s, by cobol -fd. Its SELECT: ORGANIZATION INDEXED and RECORD KEY,\n      *> or ORGANIZATION RELATIVE\n", strrchr(name, '/') ? strrchr(name, '/') + 1 : name);
    printf("       FD  %s%s.\n       01  %s-RECORD.\n", base, reserved(base) ? "-FILE" : "", base);
    for (k = 0; k < left && fread(h, 1, 32, f) == 32 && *h != 0x0d; k++) {
        memcpy(s, h, 10); s[10] = 0; upper(s);
        n = h[16] & 255; dec = h[17] & 255;
        switch (h[11]) {
        case 'N': case 'F':
            if (dec > 0 && n > dec + 1 && n <= 19) sprintf(pic, dec == 1 ? "S9(%d)V9" : dec == 2 ? "S9(%d)V99" : "S9(%d)V9(%d)", n - dec - 1, dec);
            else if (!dec && n <= 19) sprintf(pic, "S9(%d)", n > 18 ? 18 : n);
            else { fprintf(stderr, "cobol: %s: this number is too long\n", s); return 1; }
            break;
        case 'D': strcpy(pic, "9(8)"); break;
        case 'M': case 'L': case 'C': sprintf(pic, "X(%d)", n); break;
        default: fprintf(stderr, "cobol: %s: a field of a kind that is not known\n", s); return 1;
        }
        if (reserved(s)) { memmove(s + 2, s, 11); s[0] = 'F'; s[1] = '-'; }
        printf("           05  %-17s PIC %s.%s\n", s, pic, h[11] == 'D' ? "    *> YYYYMMDD" : h[11] == 'L' ? "    *> T or F" : h[11] == 'M' ? "    *> a memo's place" : "");
    }
    fclose(f);
    return 0;
}
