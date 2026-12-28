* What starts any saved Forth module: it copies the image, piece by piece, from
* the module to its fixed address. After it: each piece's length, address and
* bytes, and a length of 0. Position independent; assembled into boot.asm and
* into the kernel for SAVE.
stubgo  cmpu    #0              only Level 2 puts the data at 0
        bne     stub3
        pshs    d,x
        ifdef M6809
        leax    stubend,pcr
stub1   ldu     ,x++
        beq     stub2
        ldy     ,x++
stub1a  lda     ,x+
        sta     ,y+
        leau    -1,u
        cmpu    #0
        bne     stub1a
        else
        ldb     #1
        fdb     $104F           clrd. On a 6809 it is clra
        tstb
        bne     stub4
        leax    stubend,pcr
stub1   ldw     ,x++
        beq     stub2
        ldy     ,x++
        tfm     x+,y+
        endc
        bra     stub1
stub2   puls    d,x
        jmp     IMAGE
stub3   ldb     #$CF            E$MemFul: it cannot run here
        swi2
        fcb     $06
        ifdef M6809
        else
stub4   leax    stub5,pcr
        ldy     #13
        lda     #2
        swi2
        fcb     $8C             I$WritLn
        ldb     #1
        swi2
        fcb     $06
stub5   fcc     "needs a 6309"
        fcb     13
        endc
stubend equ     *
