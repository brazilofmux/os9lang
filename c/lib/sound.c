/* Sound: see sound.h. Half a wave is a loop in gfx.asm of LOOP cycles, some times and a fraction. How many cycles a second are
 * ours, for interrupts take some, is measured once against the system's clock */
#include <sound.h>
#include <ctype.h>
#include "gfx.h"

int _spare(void);

#define LOUD 0xbc               /* the bits that change; bit 1 is the serial port's */
#ifdef M6809
#define LOOP 8
#define OVER 1216               /* what half a wave takes beside its loops: 38 cycles / 8 * 256 */
#define TURN (40 * 5 + 38)      /* the cycles of a turn in calib */
#else
#define LOOP 5
#define OVER 1690               /* 33 cycles / 5 * 256 */
#define TURN (40 * 5 + 37)
#endif

static unsigned long speed = 0; /* cycles a second * 1024 / LOOP */
#ifdef OS9
#define PIA ((unsigned char *)0xff00)
static char pia[3];
#endif

/* C to B of octave 6, * 8 */
static unsigned notes[] = { 33488, 35479, 37589, 39824, 42192, 44701, 47359, 50175, 53159, 56320, 59669, 63217 };
static unsigned long halves[12];                /* half a wave of each in octave 0, as tone wants it: dividing takes long */

/* the DAC is the speaker's. 0: that cannot be */
static int begin(void)
{
    int n;
    unsigned long q;

#ifdef OS9
    if (!_spare()) return 0;
    pia[0] = PIA[1]; pia[1] = PIA[3]; pia[2] = PIA[0x23];
    PIA[1] = pia[0] & 0xf7; PIA[3] = pia[1] & 0xf7; PIA[0x23] = pia[2] | 8;
#endif
    if (!speed) {
        _g.op = G_CALIB;
        n = _gfx(&_g);          /* turns in 8 ticks, 60 or 50 a second */
        speed = (unsigned long)n * (n < (29860L + 35832L) * 4 / TURN ? TURN * (11985L / LOOP) / 100 : TURN * (9985L / LOOP) / 100) << 6;
        for (n = 0; n < 12; n++) { q = speed / notes[n]; halves[n] = (q << 6) + ((speed - q * notes[n] << 6) / notes[n]); }
    }
    return 1;
}

static void end(void)
{
#ifdef OS9
    PIA[1] = pia[0]; PIA[3] = pia[1]; PIA[0x23] = pia[2];
#endif
}

/* n halves of a wave, each so many cycles / 5 * 256 */
static void tone(unsigned long n, unsigned long loops, int loud)
{
    if (loops < OVER + 256) return;
    _g.op = G_TONE;
    _g.ln = n; _g.lh = loops - OVER; _g.c = loud;
    _gfx(&_g);
}

/* so many 1024ths of a second */
static void silence(unsigned long time)
{
    tone(time, speed >> 12, 0);
}

void sound(int hertz, int ms)
{
    if (ms <= 0 || (hertz && (hertz < 20 || hertz > 10000)) || !begin()) return;
    if (hertz) tone((long)hertz * ms / 500, (speed >> 3) / hertz, LOUD);
    else silence((long)ms * 128 / 125);
    end();
}

static char steps[] = { 9, 11, 0, 2, 4, 5, 7 };         /* A to G */
static struct state { int tempo, length, octave, part; } now = { 120, 4, 4, 7 };        /* part: eighths that sound */
static const char *at;

static int next(void)
{
    while (*at == ' ' || *at == ';') at++;
    return toupper(*at);
}

/* a number, or none if there is none; -2: too large */
static int number(int none)
{
    int n = 0;

    if (!isdigit(next())) return none;
    while (isdigit(*at)) { n = n * 10 + *at++ - '0'; if (n > 999) return -2; }
    return n;
}

/* note n of octave o, or a pause (-1), 1 / length long and its dots */
static void note(int n, int o, int length, int dry)
{
    static int for_tempo = 0, for_length;
    static unsigned long whole;
    unsigned long time, more, sounds;

    if (now.tempo != for_tempo || length != for_length) {
        for_tempo = now.tempo; for_length = length;
        whole = 245760L / ((long)for_tempo * length);
    }
    time = more = whole;
    while (next() == '.') { at++; more >>= 1; time += more; }
    if (dry) return;
    time -= 2;                                  /* what this and the string's reading take, about (1 / 64 of tempo 255 is 15) */
    if (n < 0) { silence(time); return; }
    sounds = time * now.part >> 3;
    tone(notes[n] * sounds >> 18 - o, halves[n] >> o, LOUD);
    if (sounds < time) silence(time - sounds);
}

/* the string; dry: is it right? */
static int through(int dry)
{
    int c, n, o;

    while ((c = next()) != 0) {
        at++;
        switch (c) {
        case 'A': case 'B': case 'C': case 'D': case 'E': case 'F': case 'G':
            n = steps[c - 'A']; o = now.octave;
            c = next();
            if (c == '#' || c == '+') { at++; n++; }
            else if (c == '-') { at++; n--; }
            if (n < 0) { n = 11; o--; }
            if (n > 11) { n = 0; o++; }
            if (o < 0 || o > 6) return -1;
            c = number(now.length);
            if (c < 1 || c > 64) return -1;
            note(n, o, c, dry);
            break;
        case 'P': case 'R':
            c = number(now.length);
            if (c < 1 || c > 64) return -1;
            note(-1, 0, c, dry);
            break;
        case 'N':
            n = number(-1);
            if (n < 0 || n > 84) return -1;
            if (n) note((n - 1) % 12, (n - 1) / 12, now.length, dry);
            else note(-1, 0, now.length, dry);
            break;
        case 'O':
            now.octave = number(-1);
            if (now.octave < 0 || now.octave > 6) return -1;
            break;
        case '<': if (now.octave) now.octave--; break;
        case '>': if (now.octave < 6) now.octave++; break;
        case 'L':
            now.length = number(-1);
            if (now.length < 1 || now.length > 64) return -1;
            break;
        case 'T':
            now.tempo = number(-1);
            if (now.tempo < 32 || now.tempo > 255) return -1;
            break;
        case 'M':
            c = next(); at++;
            if (c == 'N') now.part = 7;
            else if (c == 'L') now.part = 8;
            else if (c == 'S') now.part = 6;
            else if (c != 'F' && c != 'B') return -1;
            break;
        default: return -1;
        }
    }
    return 0;
}

int play(const char *s)
{
    struct state old;

    old = now;
    at = s;
    if (through(1) < 0) { now = old; return -1; }
    now = old;
    if (!begin()) return -1;
    at = s;
    through(0);
    end();
    return 0;
}
