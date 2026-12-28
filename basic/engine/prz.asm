* part of brun.asm, or of funcs.asm for a 6809
* a comma: on to the next zone, or the next line if that is not whole
r_prz   ldx     #0
pz1     leax    ZONE,x
        cmpx    <POS
        bls     pz1
        ldd     <WID
        beq     pz2
        subr    x,d             what is left from there
        blo     pz3
        cmpd    #ZONE
        blo     pz3
pz2     lda     #32
        lbsr     putc
        ldd     <POS
        incd
        std     <POS
        cmpr    x,d
        bne     pz2
        lbra    rtend
pz3     lbsr     newline
        lbra    rtend
