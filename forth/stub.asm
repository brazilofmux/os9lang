* What starts any saved Forth module: the image's length, the code that copies
* the image from the module to its fixed address, and then the image itself.
* Position independent; assembled into boot.asm and into the kernel for SAVE.
stublen fdb     IMGLEN
stubgo  cmpu    #0              only Level 2 puts the data at 0
        bne     stub1
        pshs    d,x
        leax    stubend,pcr
        ldy     #IMAGE
        ldw     stublen,pcr
        tfm     x+,y+
        puls    d,x
        jmp     IMAGE
stub1   ldb     #$CF            E$MemFul: it cannot run here
        swi2
        fcb     $06
stubend equ     *
