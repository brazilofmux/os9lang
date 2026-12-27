* int text(int n, char *to): copies text n of texts.h, and gives its two numbers. A native function, as machine.asm
CC      equ     1
        include defs.asm
        org     0
        fdb     2
        fcb     $F8
        pshs    u
        ldd     6,u
        lsld
        leax    texts,pcr
        ldd     d,x
        leax    d,x
        ldy     8,u
        ldd     ,x++
        pshs    d
copy    lda     ,x+
        sta     ,y+
        bne     copy
        puls    d
        puls    u
        jmp     <NVEC+9
        include texts.inc
