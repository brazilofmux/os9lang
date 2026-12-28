* SINGLE in the engine: the instructions, and PRINT. A SINGLE on the stack is as
* single.asm has it, its first word in D
o_ldsg  pshs    d
        ldx     ,y++
        lbsr    sload
        puls    d
        NEXTE
o_stsg  pshs    d
        ldx     ,y++
        lbsr    sstore
        lbcs    ovf
        puls    d
        NEXTE
o_cons  pshs    d               the 4 bytes that follow
        tfr     y,x
        leay    4,y
        lbsr    sload
        puls    d
        NEXTE
o_fadd  pshs    d
        lbsr    sadd
        puls    d
        NEXTE
o_fsub  pshs    d
        lbsr    ssub
        puls    d
        NEXTE
o_fmul  pshs    d
        lbsr    smul
        puls    d
        NEXTE
o_fdiv  tstd
        beq     fdz
        pshs    d
        lbsr    sdiv
        puls    d
        NEXTE
fdz     ldd     4,s             0 / 0 is an overflow, as in QBasic
        lbeq    ovf
        lbra    badzero
o_fneg  tstd
        beq     fn1
        eora    #$80
fn1     NEXT
o_i2f   lbsr    i2fs
        puls    d
        NEXTE
o_i2f2  std     <STMP2          the integer under a SINGLE
        ldq     ,s
        stq     <FR
        ldd     4,s
        leas    6,s
        lbsr    i2fs
        ldq     <FR
        pshsw
        pshs    d
        ldd     <STMP2
        NEXTE
o_f2i   pshs    d
        lbsr    f2int
        NEXTE
o_fcmp  pshs    d
        lbsr     fcmp
        NEXTE
o_ldsi  tfr     d,x             a SINGLE by its address
        lbsr    sload
        puls    d
        NEXTE
o_stsi  pshs    d
        ldx     6,s
        lbsr    sstore
        lbcs    ovf
        leas    2,s
        puls    d
        NEXTE
o_ldsl  pshs    d               a variable in the frame
        ldf     ,y+
        leax    f,u
        lbsr    sload
        puls    d
        NEXTE
o_stsl  pshs    d
        ldf     ,y+
        leax    f,u
        lbsr    sstore
        lbcs    ovf
        puls    d
        NEXTE
* stst: a SINGLE to the address above it
r_stst  puls    x
        lbsr    sstore
        lbcs    ovf
        lbra    rtend
* fpst(step, limit, variable), by their addresses: is it past the limit?
r_fpst  tfr     s,y
        ldx     ,y
        lbsr    sload
        bra     fnx1
* fnxt, the same: on by a step first
r_fnxt  tfr     s,y
        ldx     ,y
        lbsr    sload
        ldx     4,y
        lbsr    sload
        lbsr    sadd
        lbsr    dup6
        ldx     ,y
        lbsr    sstore
        lbcs    ovf
fnx1    lbsr    past
        leas    6,s
        lbra    rtres
o_ftst  leas    4,s             not 0 unless the number is
        NEXT
* integer D pushed as a SINGLE
i2fs    puls    x
        stx     <SRET
        clrw
        tstd
        beq     i2f0
        ldx     #SBIAS+15
        tsta
        bpl     i2f1
        negd
        ldx     #SBIAS+15+$8000
i2f1    tsta
        bne     i2f2
        tfr     b,a
        clrb
        leax    -8,x
i2f2    tsta
        bmi     i2f4
i2f3    leax    -1,x
        lsld
        bpl     i2f3
i2f4    pshsw
        pshs    d
        pshs    x
        jmp     [SRET]
i2f0    pshsw
        pshs    d
        pshs    d
        jmp     [SRET]
* a SINGLE popped: the nearest integer in D, a half to even
f2int   ldd     2,s
        beq     f2i8
        sta     <NEG
        anda    #$7F
        tfr     d,w
        ldd     #SBIAS+15
        subr    w,d
        lbmi    ovf
        cmpd    #17
        bhs     f2i0
        sty     <SIP
        leay    2,s
        lbsr    sshiftj          D the whole part, W the rest
        ldy     <SIP
        tstd
        bmi     f2i5
        cmpw    #$8000
        blo     f2i3
        bhi     f2i2
        bitb    #1
        beq     f2i3
f2i2    incd
        bpl     f2i3
        tst     <NEG            32768 is one too many, -32768 is not
        lbpl    ovf
        bra     f2i8
f2i3    tst     <NEG
        bpl     f2i8
        negd
        bra     f2i8
f2i5    cmpd    #$8000
        lbne    ovf
        tst     <NEG
        lbpl    ovf
        cmpw    #$8000
        lbhi    ovf
        bra     f2i8
f2i0    clrd
f2i8    puls    x
        leas    6,s
        jmp     ,x
* two SINGLEs popped: D is -1, 0 or 1 as the first is below, equal or above
fcmp    puls    x
        lda     6,s
        eora    ,s
        bmi     fc3
        ldd     6,s             one sign: sizes
        cmpd    ,s
        bne     fc1
        ldd     8,s
        cmpd    2,s
        bne     fc1
        ldd     10,s
        cmpd    4,s
        bne     fc1
        clrd
        bra     fc9
fc1     blo     fc2
        tst     ,s
        bmi     fcless
        bra     fcmore
fc2     tst     ,s
        bmi     fcmore
fcless  ldd     #-1
        bra     fc9
fc3     tst     6,s             signs differ
        bmi     fcless
fcmore  ldd     #1
fc9     leas    12,s
        jmp     ,x
* NEXT with SINGLEs: the variable, its limit, the step, the loop's start. The sum
* is held to the limit before it is rounded into the variable
o_nxtf  pshs    d
        ldx     ,y
        lbsr    sload
        ldx     4,y
        lbsr    sload
        lbsr    sadd
        bsr     dup6
        ldx     ,y
        lbsr    sstore
        lbcs    ovf
        bsr     past
        lde     #TAB/256
        tstd
        beq     nxf1
        leay    8,y
        puls    d
        NEXT
nxf1    leay    6,y
        ldd     ,y
        leay    d,y
        puls    d
        NEXT
* is the variable past its limit? The same three
o_pastf pshs    d
        ldx     ,y
        lbsr    sload
        bsr     past
        leay    6,y
        NEXTE
past    puls    d               a SINGLE is on the stack
        std     <FRET
        ldx     2,y
        lbsr    sload
        lbsr     fcmp
        tst     [4,y]           the step's sign
        bpl     pa1
        negd
pa1     tstd
        bgt     pa2
        clrd
        jmp     [FRET]
pa2     ldd     #TRUE
        jmp     [FRET]
dup6    puls    x
        ldq     2,s
        pshsw
        pshs    d
        ldd     4,s
        pshs    d
        jmp     ,x

* ------------------------------------------------- PRINT of a SINGLE
rtovf   ldb     #E.OVF
        lbra    rterr
        ifdef   M6809
r_prf   lbsr    fmtf
        else
r_prf   bsr     fmtf
        endc
        lbsr    putstr
        lbra    rtend
        ifndef  NODIV
        include fmtf.asm
        endc
fpush   ldx     #FTMP
        lbra    sload
* TAB(n): to column n, on the next line if that is behind us
r_tab   ldd     ,s
        ble     tb1
        decd
        bsr     modw
        bra     tb2
tb1     clrd
tb2     cmpd    <POS
        bhs     tb3
        lbsr    newline
tb3     subd    <POS
tb4     tstd                    D blanks
        beq     tb9
        tfr     d,x
tb5     lda     #32
        lbsr    putcol
        leax    -1,x
        bne     tb5
tb9     lbra    drop2
r_spc   ldd     ,s
        ble     tb9
        bsr     modw
        bra     tb4
* D mod the line's length; a file's is 255
modw    ldw     <WID
        bne     mw2
        ldw     #255
mw2     cmpr    w,d
        blo     mw1
        subr    w,d
        bra     mw2
mw1     rts
