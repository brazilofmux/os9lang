* val fetch(val v, int w): word w of cell v; with STORE, int store(val v, int w, val x); with CONS, val cons(val a, val d). Native functions, which c3 puts into
* every page (src/pages): so a call from native code is only an lbsr, to the second beginning, and there is no frame.
* How a cell is seen: see machine.asm
CC      equ     1
        include defs.asm
        include vm.inc
        org     0
        fdb     2               the frame, as c2n has it
        fcb     $F8             nat
        bra     far             (P-code calls this)
        ifne    *-5
        error   the second beginning is not where it must be
        endc
near    puls    y               after the call: how much the arguments take, and nat or other P-code
        ifdef   CONS
        ldd     <GFREE
        beq     none
        std     <SRET           (scratch, as machine.asm's)
        ldx     <GANY
        ldf     a,x
        lsld
        anda    #$1F
        ora     <GCWIN
        tfr     d,x
        ldd     ,s
        orcc    #$50
        stf     [GCREG]
        ldw     2,x             the next that is free
        std     ,x
        ldd     2,s
        std     2,x
        lda     <GMAPD
        sta     [GCREG]
        andcc   #$AF
        stw     <GFREE
        ldd     <SRET
back    leas    4,s
        else
        ldd     ,s
        ldx     <GANY
        ldf     a,x             its block
        lsld
        anda    #$1F
        addd    2,s
        addd    2,s
        ora     <GCWIN
        tfr     d,x
        ifdef   STORE
        ldd     4,s
        orcc    #$50
        stf     [GCREG]
        std     ,x
        else
        orcc    #$50
        stf     [GCREG]
        ldd     ,x
        endc
        ldf     <GMAPD
        stf     [GCREG]
        andcc   #$AF
        ifdef   STORE
        leas    6,s
        else
        leas    4,s
        endc
        endc
        ldf     1,y
        cmpf    #$F8
        bne     other
        jmp     2,y             9: out ABU (native code goes on there)
other   leay    1,y
        NEXTE
far     equ     *
        ifdef   STORE
        ldx     10,u
        pshs    x
        endc
        ldx     8,u
        ldd     6,u
        pshs    d,x
        bsr     near
        fcb     0,$F8           (as after a call)
        jmp     <NVEC+9
        ifdef   CONS
none    ldx     2,s             C looks for one, or collects
        ldd     ,s
        ldw     <PGW            (then this page can be in another window)
        pshs    y
        pshsw
        pshs    x
        jsr     <NVEC+3
        fcb     0,0,0           cons1: see c/tools/asmobj.py
        fcb     4,$F8
        tfr     d,w
        puls    d,y
        negb
        addb    <PGW+1
        tfr     b,a
        clrb
        leay    d,y
        tfr     w,d
        bra     back
        endc
