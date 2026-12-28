/* Sound. The program waits while it sounds */
#ifndef _SOUND_H
#define _SOUND_H
void sound(int hertz, int ms);          /* 20 to 10000; 0: silence */
/* Notes, as BASIC's PLAY has them: C to B with # or + or -, and a length; O4 octave (0 to 6), < and >, L4 length, T120
 * tempo, P4 a pause, N1 to N84 notes by number, dots, MN ML MS. -1 if there is a mistake: then nothing plays */
int play(const char *notes);
#endif
