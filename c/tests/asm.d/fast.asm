* what stands here is for all functions
N       equ     3
load    macro
        ldd     ARG+\1,u
        endm

        func    a_sub           int a_sub(int a, int b)
        load    0
        subd    ARG+2,u
        result

        func    a_char          int a_char(int a, char c, uchar u): a + c + u
        ldb     ARG+3,u
        sex
        addd    ARG,u
        addb    ARG+5,u
        adca    #0
        result

        func    a_high          int a_high(long l, int n): the long's upper half + n
        load    0
        addd    ARG+4,u
        result

        func    a_one
        ldd     #1
        result

        func    a_blend         void a_blend(uchar *to, uchar *from, int n)
        pshs    u
        ldx     ARG,u
        ldy     ARG+4,u
        ldu     ARG+2,u
loop    lda     ,x
        adda    ,u+
        sta     ,x+
        leay    -1,y
        bne     loop
        puls    u
        return

        func    a_bump          void a_bump(int *p): leaves something on the stack, which is allowed
        ldx     ARG,u
        pshs    d,x
        ldd     ,x
        addd    #1
loop    std     ,x
        return

        func    a_pick          int a_pick(int n): a table of its own
        ldb     ARG+1,u
        lslb
        leax    table,pcr
        abx
        ldd     ,x
        lbsr    add
        result
table   fdb     10,20,30
add     addd    #N
        rts

        func    a_times         int a_times(int a, int b), with the direct page
x       equ     TMP
y       equ     TMP+2
        load    0
        std     <x
        load    2
        std     <y
        lda     <x+1
        ldb     <y+1
        mul
        tfr     d,x
        lda     <x
        ldb     <y+1
        mul
        pshs    b
        lda     <x+1
        ldb     <y
        mul
        addb    ,s+
        tfr     b,a
        clrb
        leax    d,x
        tfr     x,d
        result

        func    a_find          char *a_find(char *s, int c)
        ldx     ARG,u
loop    lda     ,x+
        beq     no
        cmpa    ARG+3,u
        bne     loop
        leax    -1,x
        tfr     x,d
        result
no      ldd     #0
        result

        func    a_last          uchar a_last(char *s)
        ldx     ARG,u
loop    lda     ,x+
        bne     loop
        ldb     -2,x
        clra
        result

        func    a_big           another instruction for each processor
        ldx     ARG,u
        ifdef   M6809
        ldd     ,x
        addd    #1000
        std     ,x
        else
        ldw     ,x
        addw    #1000
        stw     ,x
        endc
        return
