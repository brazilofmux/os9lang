/* Beethoven's Ode to Joy, and what a siren is */
#include <sound.h>

int main(void)
{
    static char *lines[] = {
        "T132 O3 L4 MN E E F G  G F E D  C C D E  E. D8 D2",
        "E E F G  G F E D  C C D E  D. C8 C2",
        "D D E C  D E8 F8 E C  D E8 F8 E D  C D < G2 >",
        "E E F G  G F E D  C C D E  D. C8 C2"
    };
    int k;

    for (k = 0; k < 4; k++) play(lines[k]);
    for (k = 400; k < 1200; k += 40) sound(k, 20);
    for (; k > 400; k -= 40) sound(k, 20);
    return 0;
}
