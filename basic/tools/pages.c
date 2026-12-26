/* pages SIZES CAP PAGES SEED SECONDS TRACE...: which routines share a page of code, so that
   there are the fewest page changes, with two windows that are replaced in turn as in
   engine/code.asm. SIZES has lines: number, size, page now. Simulated annealing. */
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
static int n, size[512], page[512], best[512], load[32], pages, cap, len[64], traces;
static unsigned short *trace[64];

static long changes(void)
{
    long m = 0;
    for (int k = 0; k < traces; k++) {
        int a = 0, b = 1, v = 0;
        for (int i = 0; i < len[k]; i++) {
            int p = page[trace[k][i]];
            if (p != a && p != b) { if (v) b = p; else a = p; v ^= 1; m++; }
        }
    }
    return m;
}

int main(int c, char **v)
{
    int id, s, p;
    if (c < 7 || c - 6 > 64) return 2;
    FILE *f = fopen(v[1], "r");
    if (!f) return 2;
    cap = atoi(v[2]); pages = atoi(v[3]); srandom(atoi(v[4]));
    while (fscanf(f, "%d %d %d", &id, &s, &p) == 3) {
        if (id < 1 || id > 511) return 2;
        size[id] = s; page[id] = p < pages ? p : 0; if (id > n) n = id;
    }
    fclose(f);
    for (int i = 6; i < c; i++) {
        if (!(f = fopen(v[i], "rb"))) return 2;
        fseek(f, 0, SEEK_END); long l = ftell(f); rewind(f);
        unsigned char *b = malloc(l + 1); unsigned short *t = trace[traces] = malloc(l + 2); int o = 0;
        l = fread(b, 1, l, f) / 2; fclose(f);
        for (long j = 0; j < l; j++) { int e = b[2 * j] * 256 + b[2 * j + 1]; if (size[e] && (!o || e != t[o - 1])) t[o++] = e; }
        free(b);
        len[traces++] = o;
    }
    for (int i = 1; i <= n; i++) load[page[i]] += size[i];
    long now = changes(), least = now, start = now; double T0 = now * 0.01, T = T0;
    struct timespec z, y; clock_gettime(CLOCK_MONOTONIC, &z); memcpy(best, page, sizeof page);
    for (long it = 0;; it++) {
        if (it % 50 == 0) {
            clock_gettime(CLOCK_MONOTONIC, &y);
            double e = ((y.tv_sec - z.tv_sec) + (y.tv_nsec - z.tv_nsec) * 1e-9) / atof(v[5]);
            if (e > 1) break;
            T = T0 * pow(0.002, e);
        }
        int i = 1 + random() % n, a = page[i], q, j = 0;     /* move i, or swap it with j */
        if (!size[i]) continue;
        if (random() & 1) { q = random() % pages; if (q == a || load[q] + size[i] > cap) continue; }
        else {
            j = 1 + random() % n; q = page[j];
            if (!size[j] || q == a || load[q] + size[i] - size[j] > cap || load[a] + size[j] - size[i] > cap) continue;
        }
        page[i] = q; if (j) page[j] = a;
        long w = changes();
        if (w <= now || random() / 2147483648.0 < exp((now - w) / T)) {
            now = w; load[a] -= size[i]; load[q] += size[i];
            if (j) { load[q] -= size[j]; load[a] += size[j]; }
            if (w < least && load[0] <= cap) { least = w; memcpy(best, page, sizeof page); }
        } else { page[i] = a; if (j) page[j] = q; }
    }
    printf("%ld %ld\n", least, start);
    for (int i = 1; i <= n; i++) if (size[i]) printf("%d %d\n", i, best[i]);
    return 0;
}
