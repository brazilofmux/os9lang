* the native routines: their arguments are on the stack, the first one on top. One with a result
* leaves by rtres with it in D, the others by rtend; the byte after rt's says how much goes
o_rt    pshs    d
        ldb     ,y+
        clra
        sty     <IPSAV
        lsld
        leax    rttab,pcr
        ldd     d,x
        jmp     d,x
rtres   ldy     <IPSAV
        lde     #TAB/256
        ldf     ,y+
        leas    f,s
        NEXT
rtend   ldy     <IPSAV
        lde     #TAB/256
        ldf     ,y+
        leas    f,s
        puls    d
        NEXT
* int putchar(int c): out when a line ends, or 256 wait
r_putchar ldd   ,s
        ldx     #OUTBUF
        ldw     <OUTN
        stb     w,x
        incw
        stw     <OUTN
        cmpw    #256
        beq     pt1
        cmpb    #13
        bne     pt2
pt1     bsr     flush
pt2     clra
        bra     rtres
flush   pshs    d,x,y
        ldy     <OUTN
        beq     fl9
        ldx     #0
        stx     <OUTN
        ldx     #OUTBUF
        lda     #1
        SYS     I$WritLn        (a line feed after the line's end)
fl9     puls    d,x,y,pc
* int getchar(void): standard input, a line at a time
r_getchar ldd   <INL
        bne     gc1
        bsr     flush
        ldx     #INBUF
        stx     <INP
        ldy     #256
        clra
        SYS     I$ReadLn
        bcs     gc8
        sty     <INL
        ldd     <INL
gc1     decd
        std     <INL
        ldx     <INP
        ldb     ,x+
        stx     <INP
        clra
        lbra    rtres
gc8     ldd     #-1
        lbra    rtres
r_exit  puls    d
        lbra    quit
