* What crun has besides for a 6809, in the direct page, where only prun and brun have variables: so what comes after PICT is free for a
* program, as on a 6309 (../../islisp/src/lisp.h). engine/to9.py knows the names W9 to J
        org     OUTF
W9      rmb     2               what is W on a 6309
T9      rmb     2               scratch, for a moment
J       rmb     5               jmp [TAB+instruction]: NEXT puts it there
LDED    rmb     1               which pages of crunlib are there: a bit for each
        ifgt    .-NEG
        error   NEG is needed, and so is NUM: long.asm divides there
        endc
T8      equ     FREEL
P9      equ     RBASE
LIBV9   equ     $0901           what each of them begins with: a 6309's crunlib will not do
LPAGES  equ     3
        ifne    W9-$26
        error   ../../pascal/lib/rt/ops.asm has another W9
        endc
