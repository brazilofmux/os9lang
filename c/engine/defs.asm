* crun's own part of the direct page, after what is shared
        include ../../engine/defs.asm
PGW     rmb     2               the current page's number, and its address's first byte: what a
*                               call keeps to come back
NEG2    rmb     2               (the signs of a and b)
OUTN    rmb     2               how much waits in OUTBUF
INP     rmb     2               standard input: the next in INBUF
INL     rmb     2               how many are left
        ifgt    .-$100
        error   the direct page is full
        endc
