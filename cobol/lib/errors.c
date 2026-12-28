/* xBase's files for tables and for sorting are used here, too: where their errors go, and what must be done before the first of them */
#include "table.h"
#include <setjmp.h>
#include <errno.h>
typedef unsigned char byte;
typedef long i32;
#include "disk.h"
enum {
#define E(n, s, k) E_##n,
#include "errors.h"
#undef E
    ERRORS };

jmp_buf cb_home;
int cb_failed;
static uchar ready = 0;

void error(int e) { cb_failed = e; longjmp(cb_home, 1); }

/* the file status for one of them */
int cb_statusof(int e)
{
    switch (e) {
    case E_INUSE: return 61;
    case E_NOFILE: case E_CREATE: return cb_error(30);
    case E_NOTDBF: case E_NDX: return 39;
    case E_READONLY: return 37;
    }
    return e == E_WRITE ? cb_error(30) : 30;
}

/* 1: this is the first time */
void cb_disk(void) { if (!ready) { ready = 1; initdisk(); } }
