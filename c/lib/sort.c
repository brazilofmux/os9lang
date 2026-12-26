#include <stdlib.h>

static void swap(char *a, char *b, size_t size)
{
    char c;

    do { c = *a; *a++ = *b; *b++ = c; } while (--size);
}

/* a heap, which needs no room and is never slow */
static void down(char *base, size_t k, size_t n, size_t size, int (*compare)(const void *, const void *))
{
    size_t c;

    while ((c = 2 * k + 1) < n) {
        if (c + 1 < n && compare(base + c * size, base + (c + 1) * size) < 0) c++;
        if (compare(base + k * size, base + c * size) >= 0) return;
        swap(base + k * size, base + c * size, size);
        k = c;
    }
}

void qsort(void *base, size_t n, size_t size, int (*compare)(const void *, const void *))
{
    size_t k;

    if (n < 2) return;
    for (k = n / 2; k; ) down(base, --k, n, size, compare);
    for (k = n - 1; k; k--) {
        swap(base, (char *)base + k * size, size);
        down(base, 0, k, size, compare);
    }
}

void *bsearch(const void *key, const void *base, size_t n, size_t size, int (*compare)(const void *, const void *))
{
    const char *p;
    int c;

    while (n) {
        p = (const char *)base + n / 2 * size;
        c = compare(key, p);
        if (c == 0) return (void *)p;
        if (c > 0) { base = p + size; n -= n / 2 + 1; }
        else n /= 2;
    }
    return 0;
}
