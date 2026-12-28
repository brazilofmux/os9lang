/* Memory in blocks with their size before them. The free ones are in a list, by address, and
 * neighbours become one */
#include <stdlib.h>
#include <string.h>

struct block { unsigned size; struct block *next; };    /* the size with these two bytes */

char *_sbrk(int n);
static struct block *list;
unsigned _stackroom = 0;    /* so much is left for the stack, beside what _sbrk leaves (not in any header: xBase wants it) */

void *malloc(size_t n)
{
    struct block *b, **p;

    if (n > 65000u || !n) return 0;
    n = (n + 3) & ~1;
    if (n < sizeof(struct block)) n = sizeof(struct block);
    for (p = &list; (b = *p) != 0; p = &b->next)
        if (b->size >= n) {
            if (b->size - n >= sizeof(struct block)) {  /* the end of it */
                b->size -= n;
                b = (struct block *)((char *)b + b->size);
                b->size = n;
            } else *p = b->next;
            return (char *)b + 2;
        }
    if (_stackroom && (unsigned)((char *)&b - _sbrk(0)) < n + _stackroom) return 0;
    b = (struct block *)_sbrk(n);
    if (b == (struct block *)-1) return 0;
    b->size = n;
    return (char *)b + 2;
}

void free(void *p)
{
    struct block *b, *l = 0, *n;

    if (!p) return;
    b = (struct block *)((char *)p - 2);
    for (n = list; n && n < b; n = n->next) l = n;
    b->next = n;
    if (n && (char *)b + b->size == (char *)n) { b->size += n->size; b->next = n->next; }
    if (!l) list = b;
    else if ((char *)l + l->size == (char *)b) { l->size += b->size; l->next = b->next; }
    else l->next = b;
}

void *calloc(size_t n, size_t size)
{
    void *p;

    if (size && n > 65535u / size) return 0;
    p = malloc(n * size);
    if (p) memset(p, 0, n * size);
    return p;
}

void *realloc(void *p, size_t n)
{
    void *q;
    unsigned old;

    if (!p) return malloc(n);
    if (!n) { free(p); return 0; }
    old = ((struct block *)((char *)p - 2))->size - 2;
    if (n <= old) return p;
    q = malloc(n);
    if (!q) return 0;
    memcpy(q, p, old);
    free(p);
    return q;
}
