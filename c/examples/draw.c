/* A picture and something that moves over it: any key ends it */
#include <graph.h>
#include <stdlib.h>
#include <stdio.h>

#define SIZE 21

static void sky(void)
{
    int k, x, h;

    for (k = 0; k < 60; k++) gdot(rand() % 320, rand() % 120, 7 + rand() % 2 * 8);
    gdisk(260, 35, 18, 15, 14);
    for (x = 0; x < 320; x += 20) {
        h = 20 + rand() % 60;
        gfill(x, 170 - h, x + 17, 170, 1);
        for (k = 175 - h; k < 165; k += 8) if (rand() % 3) gfill(x + 3 + rand() % 2 * 7, k, x + 6, k + 3, 14);
    }
    gfill(0, 171, 319, 199, 2);
}

int main(void)
{
    void *ball, *under;
    int x = 40, y = 40, dx = 3, dy = 0;

    if (gopen(320, 16) < 0) { fputs("There is no window left\n", stderr); return 1; }
    ball = malloc(gsize(SIZE, SIZE)); under = malloc(gsize(SIZE, SIZE));
    gdisk(10, 10, 10, 8, 12); gdisk(7, 7, 3, 2, 15);    /* drawn once, then it is an image */
    gget(0, 0, SIZE, SIZE, ball);
    gclear(0);
    sky();
    gmove(9, 23); gcolor(15, 2); printf("Any key ends the picture");
    while (gkey() < 0) {
        gget(x, y, SIZE, SIZE, under);
        gput(x, y, ball, GOVER);                /* what is 0 in it is not drawn */
        gwait(2);
        gput(x, y, under, GSET);
        x += dx; y += dy; dy++;
        if (x < 0 || x > 320 - SIZE) { dx = -dx; x += dx; }
        if (y > 160) { y = 160; dy = -dy + 1; if (dy > -8) dy = -18; }
        if (y < 0) { y = 0; dy = 0; }
    }
    return 0;
}
