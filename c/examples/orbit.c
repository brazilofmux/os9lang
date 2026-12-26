/* The planets: how long a year is, by Kepler's third law, and how fast they move */
#include <stdio.h>
#include <math.h>

struct planet { char *name; double distance; } planets[] = {     /* from the sun; the earth is 1 */
    { "Mercury", 0.387 }, { "Venus", 0.723 }, { "Earth", 1 }, { "Mars", 1.524 },
    { "Jupiter", 5.203 }, { "Saturn", 9.537 }, { "Uranus", 19.19 }, { "Neptune", 30.07 }
};

int main(void)
{
    struct planet *p;
    double years, kms;

    printf("%-10s%10s%12s%14s\n", "", "distance", "years", "km a second");
    for (p = planets; p < planets + sizeof planets / sizeof *planets; p++) {
        years = pow(p->distance, 1.5);
        kms = 29.78 / sqrt(p->distance);
        printf("%-10s%10.3f%12.3f%14.2f\n", p->name, p->distance, years, kms);
    }
    return 0;
}
