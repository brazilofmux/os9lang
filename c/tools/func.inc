* What a function in assembler for C begins and ends with: tools/asm.py reads this before each function. The manual's
* chapter 19 describes it, lib/far.asm is such a function without it.
ARG     equ     6               the first argument is at ARG,u; the next at ARG+2,u
TMP     equ     $47             direct page for the function's own use, as long as it runs:
TMPEND  equ     $B2             up to here (defs.asm's SRET and DRES)
c_func  macro
        fdb     2               the frame, as c2n has it
        fcb     $F8             nat
        fcb     $20,$12         the second beginning, for native code in the same page
        fcb     $9E,$3D,$35,$20,$34,$70,$33,$E4,$30,$7E,$9C,$05,$24,$02,$9D,$FC,$1F,$14
        endm
return  macro                   back, without a result
        jmp     <$F6
        endm
result  macro                   back, with D
        jmp     <$F9
        endm
