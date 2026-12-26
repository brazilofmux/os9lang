* crun's own part of the direct page, after what is shared
        include ../../engine/defs.asm
PGW     rmb     2               the current page's number, and its address's first byte: what a
*                               call keeps to come back
NEG2    rmb     2               (the signs of a and b)
STDIN   rmb     2               these FILEs
STDOUT  rmb     2
ERRP    rmb     2               where errno is
        ifgt    .-$100
        error   the direct page is full
        endc
