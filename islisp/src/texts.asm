* int text1(int n, char *to), text2: copies text n of texts.h, and gives its two numbers. A native function, as machine.asm. One has the texts of
* errors, classes and slots, the other (SECOND) the rest: a page has no room for all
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
        ifdef   SECOND
        include texts2.inc
        else
        include texts1.inc
        endc
