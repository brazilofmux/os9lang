* What starts any saved Forth module: it copies the image, piece by piece, from
* the module to its fixed address. After it: each piece's length, address and
* bytes, and a length of 0. Position independent; assembled into boot.asm and
* into the kernel for SAVE.
stubgo  cmpu    #0              only Level 2 puts the data at 0
        bne     stub3
        pshs    d,x
        leax    stubend,pcr
stub1   ldw     ,x++
        beq     stub2
        ldy     ,x++
        tfm     x+,y+
        bra     stub1
stub2   puls    d,x
        jmp     IMAGE
stub3   ldb     #$CF            E$MemFul: it cannot run here
        swi2
        fcb     $06
stubend equ     *
