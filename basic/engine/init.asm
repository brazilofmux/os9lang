* part of brun.asm, or of funcs.asm for a 6809
r_init  leax    -6,u
        stx     -2,u
        stx     -4,u
        stu     MAINU
        ldx     #OUTBUF
        stx     <OUTA
        inc     <OUTP
        clrd
        std     <SEED+1
        lda     #5
        sta     <SEED
        ldx     #WORK
        lda     #1
        clrb                    SS.Opt
        SYS     I$GetStt
        bcs     in9
        tst     WORK            0: a terminal
        bne     in8
        inc     <TTY
        lda     #1
        ldb     #$26            SS.ScSiz: X columns
        SYS     I$GetStt
        bcs     in8
        cmpx    #1
        bhi     in9
in8     ldx     #80
in9     stx     <WID
        ldd     #TEMPS
        std     <TSP
        std     -6,u
        ldd     <HTOP
        std     <SBOT
        std     <SPTR
        ldd     <STOP           what is between that and the stack is for strings
        subd    ,s              and, from the top, arrays
        std     <ARRB
        std     <ATOP
        cmpd    <SBOT
        ifdef   AUX
        bhs     in10
        ldb     #14
        lbra    rterr
in10    equ     *
        else
        lblo    nospace
        endc
        addd    #256            an expression and an interrupt have room under S
        std     <HLIM
        ifdef   AUX
        leas    2,s
        lbra    rtend
        else
        lbra    drop2
        endc
