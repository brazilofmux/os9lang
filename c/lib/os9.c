/* What programs often want of NitrOS-9 */
#include <os9.h>

int _terminal(int path)
{
    struct registers r;
    char s[32];

    r.rg_a = path; r.rg_b = SS_OPT; r.rg_x = (unsigned)s;
    return _os9(I_GETSTT, &r) >= 0 && !s[0];
}

int _ready(int path)
{
    struct registers r;

    r.rg_a = path; r.rg_b = SS_READY;
    return _os9(I_GETSTT, &r) >= 0;
}

void _sleep(int ticks) { struct registers r; r.rg_x = ticks; _os9(F_SLEEP, &r); }
void _now(unsigned char *t) { struct registers r; r.rg_x = (unsigned)t; _os9(F_TIME, &r); }

void _catch(char *flag)
{
    static char code[4] = { 0x7c, 0, 0, 0x3b };         /* inc flag; rti */
    struct registers r;

    *(char **)(code + 1) = flag;
    r.rg_x = (unsigned)code; r.rg_u = 0;
    _os9(F_ICPT, &r);
}
