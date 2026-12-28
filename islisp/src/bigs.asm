* unsigned big(int op, unsigned *r, unsigned *a, int n, unsigned d, unsigned c): rows of digits of 16 bits, the lowest first. c goes
* from one to the next, and what is left is the result. A native function, as machine.asm
*   0  r = r + a * d + c      1  r = r - (a * d + c)      2  r = r * d + c      3  r = r / d, from the top; d < 32768
CC      equ     1
        include defs.asm
        org     0
        fdb     2
        fcb     $F8
        pshs    u
        ldx     8,u
        ldy     10,u
        ldb     7,u
        beq     add
        decb
        beq     sub
        decb
        beq     mul
        ldd     12,u
        lsld
        leax    d,x
div     leax    -2,x
        ldb     ,x
        bsr     div8
        stf     ,x
        ldb     1,x
        bsr     div8
        stf     1,x
        ldd     12,u
        decd
        std     12,u
        bne     div
        bra     done
* the rest at 16,u and byte B, by d: F, and a new rest
div8    ldf     17,u
        tfr     f,e
        tfr     b,f
        clra
        ldb     16,u
        divq    14,u
        std     16,u
        rts
add     bsr     prod
        addw    ,x
        adcd    #0
        stw     ,x++
        std     16,u
        bsr     next
        bne     add
        bra     done
sub     bsr     prod
        pshs    d
        ldd     ,x
        subr    w,d
        std     ,x++
        puls    d
        adcd    #0
        std     16,u
        bsr     next
        bne     sub
        bra     done
mul     tfr     x,y
        bsr     prod
        stw     ,x++
        std     16,u
        bsr     next
        bne     mul
done    ldd     16,u
        puls    u
        jmp     <NVEC+9
* Q: the digit at Y times d, and c. MULD has signs
prod    equ     *
        ifdef   M6809
        ldd     14,u
        std     <T8
        ldd     ,y
        lbsr    mulu9           (it has none)
        else
        ldd     ,y
        muld    14,u
        tst     ,y
        bpl     pr1
        addd    14,u
pr1     tst     14,u
        bpl     pr2
        addd    ,y
        endc
pr2     addw    16,u
        adcd    #0
        leay    2,y
        rts
next    ldd     12,u
        decd
        std     12,u
        rts
