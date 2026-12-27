* the end of crunlib's file, behind the page that programs use: what says where a run-time error was. crun reads it
* onto the stack and calls it. It comes back with S as it was
CC      equ     1
MAXERR  equ     25              the last of errors.txt
E.IDX   equ     10              these are not in crun: E.RNG, of an index
E.VAL   equ     11              and of a value, where the lines say so
MAXOWN  equ     32              from here on the errors are below
        include defs.asm
        org     0
        fcb     'E,FVER         (crun looks whether it is there, and its own)
        include errline.asm
        include inexec.asm
        include digits.asm
* the errors of Pascal's runtime, by number: ../../pascal/lib/rt/rt.h
m_own   equ     *
        fcc     "dispose of nil"
        fcb     13
        fcc     "set element out of range"
        fcb     13
        fcc     "ln of a number not greater than zero"
        fcb     13
        fcc     "sqrt of a negative number"
        fcb     13
        fcc     "round of a number too large"
        fcb     13
        fcc     "file not open for writing"
        fcb     13
        fcc     "file not open for reading"
        fcb     13
        fcc     "read past the end of a file"
        fcb     13
        fcc     "cannot open the file"
        fcb     13
        fcc     "a digit was expected"
        fcb     13
        fcc     "integer too large"
        fcb     13
        fcc     "trunc of a number too large"
        fcb     13
        fcc     "put with the file buffer undefined"
        fcb     13
        fcc     "field width less than 1"
        fcb     13
        fcc     "fraction digits less than 1"
        fcb     13
        fcc     "reset of a file never written"
        fcb     13
        fcc     "no case constant matches the selector"
        fcb     13
        fcc     "mod by a divisor that is not positive"
        fcb     13
        fcc     "real overflow"
        fcb     13
        fcc     "real too large"
        fcb     13
        ifgt    .-ERRSIZE
        error   ERRSIZE in defs.asm is too small
        endc
