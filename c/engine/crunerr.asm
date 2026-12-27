* the end of crunlib's file, behind the page that programs use: what says where a run-time error was. crun reads it over the
* program's data, when that has come to its end, and calls it. It comes back with S as it was
CC      equ     1
MAXERR  equ     25              the last of errors.txt
        include defs.asm
        org     0
        fcb     'E,FVER         (crun looks whether it is there, and its own)
        include errline.asm
        include inexec.asm
        include digits.asm
        ifgt    .-ERRSIZE
        error   ERRSIZE in defs.asm is too small
        endc
