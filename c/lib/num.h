/* crunlib's routines: engine/crunlib.asm says what they do. 0, or 1: too large, 2: no such value */
int _num(int what, void *p, void *q, int a, int b);
enum { N_SQRT, N_SIN, N_COS, N_TAN, N_ATAN, N_EXP, N_LOG, N_FLOOR, N_FIX, N_LOG10,
    N_POW, N_FMOD, N_ATAN2, N_SCALE, N_SPLIT, N_DIGITS, N_COPY, N_REAL };
