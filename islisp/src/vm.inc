* struct vm in lisp.h
        org     PICT+1
GACC    rmb     2
GSP     rmb     2
GU      rmb     2
GPC     rmb     2
GBASE   rmb     2
GBLK    rmb     1
GN      rmb     1
GNBLK   rmb     1
GPLACE  rmb     2
GMORE   rmb     2
GANY    rmb     2
GPAIRS  rmb     2
GLIMIT  rmb     2
GFREE   rmb     2
GCWIN   rmb     2
GCREG   rmb     2
GCDESC  rmb     2
GMAPD   rmb     1
GMODE   rmb     1
GSTOP   rmb     1
GTPG    rmb     1
GMARKS  rmb     2
        ifgt    .-NVEC
        error   the direct page is full
        endc
