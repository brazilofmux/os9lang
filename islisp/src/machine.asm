* int lm(int what, ...): the machine, and the cells for C: a native function, as c/lib/gfx.asm is one.
*   D  the value      S  the stack      U  the frame      Y  the next code
*   E  the page of the table of codes; W is a place in it
* A frame, from U: the caller's block of code (and a byte), its base, Y, its U; then the arguments, the last one lowest.
* Below U are the local variables. A function: its constants, after a word that says where its code is; the code.
* A cell is seen through a window for a moment, with interrupts masked: only the MMU's register changes, the system does not
* know, and after another process had its turn it has set the register as it was. So each time it is set anew.
* From C that is the window for code, from the machine another one, which has a page of the C program
CC      equ     1
        include defs.asm
MMU     equ     $FFA8
        include vm.inc
* scratch
        org     SRET
DWIN    rmb     2               the window for cells: its first byte (the second is 0)
DREG    rmb     2               its register
DOWN    rmb     1               and the block that belongs there
SSAVE   rmb     2
TT      rmb     2
TU      rmb     2
TX      rmb     2
TPC     rmb     2
TM      rmb     1
MARKS   rmb     2               markall: the struct's
MWAIT   rmb     2
MEND    rmb     2
MKIND   rmb     2
MSTR    rmb     2               and where it is
MNOW    rmb     2               the end of those that wait
MV      rmb     2               the cell
MT      rmb     1               its kind, 0: a pair
MX      rmb     2
MN      rmb     2
CB      rmb     16              what is in it
MDEP    rmb     1               vectors in vectors
        ifgt    .-DRES
        error   too much scratch
        endc
T_CODE  equ     1
T_CLO   equ     2
T_PRIM  equ     3
T_MACRO equ     6
T_INST  equ     8
K_SYM   equ     2
K_OBJ   equ     3
T_STR   equ     4
T_LONG  equ     10
T_VEC   equ     12
T_ARRAY equ     13
T_CLASS equ     9
T_GENER equ     14
T_SLOT  equ     15
KINDSAT equ     224             in the page of the table: the kind of each block,
FREEOBJ equ     246             some free objects
FREEFLO equ     248             and floats
UNBOUND equ     16
R_STOP  equ     0
R_CALL  equ     1
R_CALLF equ     13
R_ARITH equ     2
R_PAIR  equ     3
R_CONS  equ     4
R_BOX   equ     5
R_UNBND equ     6
R_STACK equ     7
R_BREAK equ     8
R_CLO   equ     9
R_PRIM  equ     10
R_EXIT  equ     11
R_GOON  equ     12
M_BIND  equ     3
MARK    equ     10              a mark's size
* the cell of D at X, and interrupts masked: its first word can be had at once
FAR     macro
        ldx     <GANY
        ldf     a,x
        lsld
        anda    #$1F
        ora     <DWIN
        tfr     d,x
        orcc    #$50
        stf     [DREG]
        endm
ON      macro
        andcc   #$AF
        endm
* the constant that the next byte says
CONST   macro
        ldb     ,y+
        ldx     <GBASE
        abx
        ldd     ,x
        endm
LEAVE   macro
        ldf     #\1
        lbra    leave
        endm

        org     0
        fdb     2               the frame, as c2n has it
        fcb     $F8             nat
        pshs    u
        ldb     7,u
        beq     run
        leax    whats,pcr
        decb
        lslb
        ldd     b,x
        jmp     d,x
whats   fdb     l_getv-whats,l_putv-whats,l_getb-whats,l_putb-whats,l_init-whats
        fdb     l_sweep-whats,l_mark-whats,l_assq-whats,l_count-whats,l_find-whats,l_two-whats,l_newf-whats,l_spot-whats,l_slot-whats
* ------------------------------------------------------------------ cells for C: 8,u and on are the arguments
back    ldf     <GMAPD
        stf     [GCREG]
        andcc   #$AF
        puls    u
        jmp     <NVEC+9
* X: place 10,u of block 8,u; F: the block
place   ldd     10,u
        ora     <GCWIN
        tfr     d,x
        ldf     9,u
        rts
l_getv  bsr     place
        orcc    #$50
        stf     [GCREG]
        ldd     ,x
        bra     back
l_putv  bsr     place
        ldd     12,u
        orcc    #$50
        stf     [GCREG]
        std     ,x
        bra     back
* 14,u bytes, to 12,u; not too many with interrupts masked
l_getb  bsr     place
        ldy     12,u
gb1     bsr     some
        beq     gbdone
        lda     9,u
        orcc    #$50
        sta     [GCREG]
        tfm     x+,y+
        bsr     away
        bra     gb1
l_putb  bsr     place
        ldy     12,u
pb1     bsr     some
        beq     gbdone
        lda     9,u
        orcc    #$50
        sta     [GCREG]
        tfm     y+,x+
        bsr     away
        bra     pb1
gbdone  puls    u
        jmp     <NVEC+9
away    lda     <GMAPD
        sta     [GCREG]
        andcc   #$AF
        rts
* W: how many now, of 14,u
some    ldw     14,u
        cmpw    #128
        bls     so1
        ldw     #128
so1     ldd     14,u
        subr    w,d
        std     14,u
        tstw
        rts
* ------------------------------------------------------------------ the beginning: a window of crun's becomes ours. 0: it cannot be
l_init  ldw     <FOFF
        beq     in9
        ldb     <NWIN
        cmpb    #3
        blo     in9
        decb
        stb     <NWIN
        lda     #3
        mul
        ldx     #WINS
        abx                     the last one,
        ldy     #WINS-3
in1     leay    3,y             or that which does not have this function
        lda     ,y
        cmpa    <PAGE
        beq     in1
        ldd     1,y
        std     <GCWIN
        lda     ,y
        ldu     #PMAP
        cmpa    #$FF
        beq     in2
        clr     a,u
in2     adda    <CODE+1
        sta     <GMAPD
        lda     ,x
        sta     ,y
        ldd     1,x
        std     1,y
        lda     <GCWIN
        lsra
        lsra
        lsra
        lsra
        lsra
        ldx     #MMU
        leax    a,x
        stx     <GCREG
        lsla
        ldx     <GCWIN
        leax    a,x
        addr    w,x
        stx     <GCDESC
        ldd     #1
        bra     in8
in9     clrd
in8     puls    u
        jmp     <NVEC+9
* ------------------------------------------------------------------ cells: to have and to free
* the array 8,u with the numbers at 10,u, 12,u of them, each below the one before: where the element is to 14,u: its block, its place. 0: C
* must look: it is no array in one piece, or they are not right
l_spot  ldd     8,u
        lbsr    cell1
        ldd     ,x
        cmpd    #T_ARRAY*256
        bne     sp9
        ldd     6,x
        lbsr    cell1
        ldq     ,x              its dimensions, its elements
        std     <MX
        stw     <MN
        clrd
        std     <MV
sp1     ldd     <MX
        beq     sp5
        tst     13,u
        beq     sp9
        dec     13,u
        lbsr    cell1
        ldd     ,x
        ldx     2,x
        stx     <MX
        std     <TT
        bitb    #1
        beq     sp9
        ldy     10,u
        ldd     ,y
        leay    -2,y
        sty     10,u
        bitb    #1
        beq     sp9
        cmpd    <TT             (one below 0 is a large one)
        bhs     sp9
        lsrd
        std     <TU
        ldd     <TT
        lsrd
        muld    <MV
        addw    <TU
        stw     <MV
        bra     sp1
sp5     tst     13,u
        bne     sp9
        ldd     <MN
        lbsr    cell1
        ldf     2,x
        ldd     4,x
        addd    <MV
        addd    <MV
        ldx     14,u
        std     2,x
        clr     ,x
        stf     1,x
        ldd     #1
        lbra    l_back
sp9     clrd
        lbra    l_back
* the floats 8,u and 10,u to the double at 12,u and the one after it
l_two   ldy     12,u
        ldd     8,u
        lbsr    cell1
        ldw     #8
        tfm     x+,y+
        ldd     10,u
        lbsr    cell1
        ldw     #8
        tfm     x+,y+
        lbra    l_back
* a cell with the double at 8,u; 0 if none is at hand
l_newf  lda     <GTPG
        ldb     #FREEFLO
        tfr     d,x
        ldd     ,x
        beq     in8
        std     <TT
        tfr     x,y
        lbsr    cell1
        ldd     2,x
        std     ,y
        ldy     8,u
        ldw     #8
        tfm     y+,x+
        ldd     <TT
        lbra    l_back
* the pair in the list 10,u that begins with 8,u, or nil. (No other pairs are in it, and it ends with nil)
l_assq  ldd     10,u
as1     std     <MX
        beq     as9
        bsr     cell1
        ldd     ,x              the pair,
        ldx     2,x             the rest
        stx     <MX
        std     <MV
        bsr     cell1
        ldd     ,x
        cmpd    8,u
        beq     as8
        ldd     <MX
        bra     as1
as8     ldd     <MV
as9     equ     *
l_back  ldf     <GMAPD
        stf     [GCREG]
        andcc   #$AF
        puls    u
        jmp     <NVEC+9
* the cell of D at X, interrupts masked
cell1   andcc   #$AF            (between two)
        ldx     <GANY
        ldf     a,x
        lsld
        anda    #$1F
        ora     <GCWIN
        tfr     d,x
        orcc    #$50
        stf     [GCREG]
        rts
* the pair with the value of slot 10,u of the instance 8,u, or nil. See objects.c
l_slot  ldd     8,u
        bsr     cell1
        ldd     6,x
        bsr     cell1
        ldq     ,x              its class, the values
        stw     <MN
        bitb    #1
        bne     sl9
        bsr     cell1
        ldd     6,x
        bsr     cell1
        ldd     ,x              the slots
sl1     std     <MX
        beq     sl9
        bsr     cell1
        ldq     ,x
        stw     <MX
        bsr     cell1
        ldd     ,x
        cmpd    10,u
        beq     sl8
        ldd     <MN
        bsr     cell1
        ldd     2,x
        std     <MN
        ldd     <MX
        bra     sl1
sl8     ldd     <MN
        bra     l_back
sl9     clrd
        bra     l_back
* how many pairs the list 8,u has
l_count ldy     #0
        ldd     8,u
ln1     bitb    #1
        bne     ln9
        ldx     <GPAIRS
        tst     a,x
        beq     ln9
        leay    1,y
        bsr     cell1
        ldd     2,x
        bra     ln1
ln9     tfr     y,d
        bra     l_back
* the symbol with the name at 12,u, 14,u long, and hash 10,u, in the chain from 8,u, or nil
l_find  ldd     14,u
        lsld
        incd
        std     <MN             (its length is a small integer)
        ldd     8,u
fi1     std     <MV
        beq     l_back
        bsr     cell1
        lda     11,x
        cmpa    11,u
        beq     fi3
        ldd     14,x
        bra     fi1
fi2     ldd     <MV
        bsr     cell1
        ldd     14,x
        bra     fi1
fi3     ldd     ,x              its name: a string
        bsr     cell1
        ldd     6,x
        cmpd    <MN
        bne     fi2
        ldf     2,x
        ldd     4,x
        ora     <GCWIN
        tfr     d,x
        stf     [GCREG]
        ldy     12,u
        ldb     15,u
        beq     fi5
fi4     lda     ,x+
        cmpa    ,y+
        bne     fi2
        decb
        bne     fi4
fi5     ldd     <MV
        bra     l_back
* struct sweep: 0 v, 2 end, 4 chain, 6 marks, 8 want, 10 step, 12 pairs
l_sweep ldy     8,u
        ldd     ,y
sw1     cmpd    2,y
        bhs     sw8
        std     <TT
        lsrd
        lsrd
        lsrd
        lsrd
        addd    6,y
        tfr     d,x
        lda     ,x
        cmpa    #$FF
        beq     sw6
        ldb     <TT+1
        lsrb
        andb    #7
        leax    bits,pcr
        bita    b,x
        bne     sw5
        ldd     <TT
        ldx     <GANY
        ldf     a,x
        lsld
        anda    #$1F
        ora     <GCWIN
        tfr     d,x
        ldd     4,y
        orcc    #$50
        stf     [GCREG]
        std     2,x
        tst     13,y
        bne     sw3
        clrd
        std     ,x
sw3     ldf     <GMAPD
        stf     [GCREG]
        andcc   #$AF
        ldd     <TT
        std     4,y
        ldd     8,y
        decd
        std     8,y
        beq     sw7
sw5     ldd     <TT
        addd    10,y
        bcs     sw8
        bra     sw1
sw6     ldd     <TT             these eight are all in use
        orb     #15
        addd    #1
        bcs     sw8
        bra     sw1
sw7     ldd     <TT
        addd    10,y
sw8     std     ,y
        puls    u
        jmp     <NVEC+9
bits    fcb     1,2,4,8,16,32,64,128
* markall: struct marker (0 marks, 2 waiting, 4 end, 6 kind, 8 lost), from, to, step
l_mark  ldx     8,u
        stx     <MSTR
        ldd     ,x
        std     <MARKS
        ldq     2,x
        stq     <MWAIT
        ldd     6,x
        std     <MKIND
        clr     <MDEP
        ldy     10,u
mk1     cmpy    12,u
        bhs     mk9
        ldd     ,y
        bitb    #1
        bne     mk2
        ldx     <MWAIT
        stx     <MNOW
        pshs    y
        bsr     mv1
        puls    y
mk2     ldd     14,u
        leay    d,y
        bra     mk1
mk9     lda     <GMAPD
        sta     [GCREG]
        puls    u
        jmp     <NVEC+9
* mark D, then those that wait
mv1     bitb    #1
        bne     mnext
        ldx     <GANY
        tst     a,x
        beq     mnext
        std     <MV
        clr     <MT
        ldx     <GPAIRS
        tst     a,x
        bne     mbit
        lsra
        lsra
        lsra
        lsra
        ldx     <MKIND
        lda     a,x
        sta     <MT
        cmpa    #K_SYM          (it may be a place within one)
        bne     mv2
        andb    #$F8
        bra     mv3
mv2     andb    #$FC
mv3     stb     <MV+1
mbit    ldd     <MV
        lsrd
        lsrd
        lsrd
        lsrd
        addd    <MARKS
        tfr     d,x
        ldb     <MV+1
        lsrb
        andb    #7
        leay    bits,pcr
        lda     b,y
        bita    ,x
        bne     mnext
        ora     ,x
        sta     ,x
        ldd     <MV
        ldx     <GANY
        ldf     a,x
        lsld
        anda    #$1F
        ora     <GCWIN
        tfr     d,x
        lda     <MT
        bne     mother
        orcc    #$50
        stf     [GCREG]
        ldd     ,x
        ldx     2,x
        andcc   #$AF
        exg     d,x             the list's rest waits: so a long one needs no room
        pshs    x
        lsr     1,s
        bcs     mnum
        lsl     1,s
        bsr     mpush
        puls    d
        bra     mv1
mnum    leas    2,s             but if there is nothing in between, it goes on at once
        bra     mv1
mnext   ldx     <MNOW
        cmpx    <MWAIT
        beq     mdone
        ldd     ,--x
        stx     <MNOW
        bra     mv1
mdone   rts
mpush   bitb    #1
        bne     mdone
        ldx     <GANY
        tst     a,x
        beq     mdone
        ldx     <MNOW
        cmpx    <MEND
        bhs     mlost
        std     ,x++
        stx     <MNOW
        rts
mlost   ldx     <MSTR
        ldb     #1
        stb     9,x
        rts
mother  ldy     #CB
        cmpa    #K_SYM
        beq     msym
        cmpa    #K_OBJ
        bne     mnext
        orcc    #$50
        stf     [GCREG]
        ldw     #8
        tfm     x+,y+
        andcc   #$AF
        lda     <CB
        cmpa    #T_CLO
        beq     mmore
        cmpa    #T_MACRO
        beq     mmore
        cmpa    #T_INST
        beq     mmore
        cmpa    #T_ARRAY
        beq     mmore
        cmpa    #T_CLASS
        beq     mmore
        cmpa    #T_GENER
        bhs     mmore           (T_SLOT, too)
        cmpa    #T_VEC
        lbeq    mvec
        cmpa    #T_CODE
        lbne    mnext
        ldd     <CB+4           its constants
        ora     <GCWIN
        std     <MX
        tfr     d,x
        leax    -4,x
        bsr     mget
        cmpd    <MV             is it? It could have been free, and only some word looks like it
        lbne    mnext
        ldx     <MX
        bsr     mget
        std     <MN
mc1     ldd     <MN
        subd    #2
        std     <MN
        beq     mmore
        addd    <MX
        tfr     d,x
        bsr     mget
        bsr     mpush
        bra     mc1
mmore   ldd     <CB+6
        lbra    mv1
mget    lda     <CB+2
        orcc    #$50
        sta     [GCREG]
        ldd     ,x
        andcc   #$AF
        rts
* a vector: its elements one after another, and all that they refer to; below some others they wait instead, since the stack is small
mvec    ldd     <CB+4
        ora     <GCWIN
        tfr     d,x
        leax    -4,x
        bsr     mget
        cmpd    <MV
        lbne    mnext           (as below, for code)
        leax    4,x
        ldd     <CB+6
        lsrd                    so many
        lbeq    mnext
        tfr     d,y
        lda     <MDEP
        cmpa    #8
        bhs     mv8
        inc     <MDEP
        ldd     <MWAIT
        pshs    d
        ldd     <MNOW
        std     <MWAIT
        ldb     <CB+2
        pshs    b
mv5     lda     ,s
        orcc    #$50
        sta     [GCREG]
        ldd     ,x++
        andcc   #$AF
        bitb    #1
        bne     mv6
        pshs    x,y
        lbsr    mv1
        puls    x,y
mv6     leay    -1,y
        bne     mv5
        puls    b
        puls    d
        std     <MWAIT
        dec     <MDEP
        lbra    mnext
mv8     lbsr    mget
        leax    2,x
        pshs    x
        bitb    #1
        bne     mv9
        std     <MX
        anda    #$F8            (a character)
        andb    #7
        cmpd    #2
        beq     mv9
        ldd     <MX             only those that are not marked: if some are lost, there will be less of them the next time
        lsrd
        lsrd
        lsrd
        lsrd
        addd    <MARKS
        tfr     d,x
        ldb     <MX+1
        lsrb
        andb    #7
        pshs    y
        leay    bits,pcr
        lda     b,y
        puls    y
        bita    ,x
        bne     mv9
        ldd     <MX
        lbsr    mpush
mv9     puls    x
        leay    -1,y
        bne     mv8
        lbra    mnext
msym    orcc    #$50
        stf     [GCREG]
        ldw     #16
        tfm     x+,y+
        andcc   #$AF
        ldd     <CB+2
        bsr     mpush
        ldd     <CB+4
        bsr     mpush
        ldd     <CB+6
        bsr     mpush
        ldd     <CB+14
        bsr     mpush
        ldd     <CB
        lbra    mv1
* ------------------------------------------------------------------ in and out
run     ldx     #WINS           a window for cells: not ours
        lda     ,x
        cmpa    <PAGE
        bne     ru1
        leax    3,x
        lda     ,x
ru1     adda    <CODE+1
        sta     <DOWN
        ldd     1,x
        std     <DWIN
        lsra
        lsra
        lsra
        lsra
        lsra
        ldx     #MMU
        leax    a,x
        stx     <DREG
        sts     <SSAVE
        leay    ops,pcr         is the table right? It has addresses, and we can be in another window
        lda     <GTPG
        clrb
        tfr     d,x
        cmpy    254,x
        beq     ru3
        ldd     254,x
        sty     254,x
        sty     <TT
        tsta
        beq     ru2a
        suba    <TT             it is right for another window: only the upper bytes change
        nega
        sta     <TT
        ldb     #(opsend-ops)/2+3
        lsrb
        lsrb
ru2b    lda     ,x
        adda    <TT
        sta     ,x
        lda     2,x
        adda    <TT
        sta     2,x
        lda     4,x
        adda    <TT
        sta     4,x
        lda     6,x
        adda    <TT
        sta     6,x
        leax    8,x
        decb
        bne     ru2b
        bra     ru3
ru2a    sty     <TT
        lde     #(opsend-ops)/2
ru2     ldd     ,y++
        addd    <TT
        std     ,x++
        dece
        bne     ru2
ru3     lda     <GBLK
        beq     ru4
        cmpa    <GMAPD
        beq     ru4
        lbsr    mapcode
ru4     lde     <GTPG
        ifdef   M6809
        lda     <GTPG           NEXT goes by way of our table now, until leave
        sta     <J+2
        endc
        lds     <GSP
        ldu     <GU
        ldb     <GMODE
        beq     ru5
        clr     <GMODE
        ldy     <GPC
        decb
        lbeq    enter
        ldd     <GACC
        lbra    o_jnil
ru5     ldy     <GPC
        ldd     <GACC
        NEXT
leave   std     <GACC
        ifdef   M6809
        lda     #TAB/256
        sta     <J+2
        endc
        sts     <GSP
        stu     <GU
        sty     <GPC
        lda     <DOWN
        sta     [DREG]
        lds     <SSAVE
        clra
        tfr     f,b
        puls    u
        jmp     <NVEC+9
* block A into the window for code; A and Y, U stay
mapcode sta     <GMAPD
        tfr     a,b
        clra
        ldx     <GCREG
        ldf     <FBLK
        orcc    #$50
        stf     ,x
        std     [GCDESC]
        stb     ,x
        andcc   #$AF
        tfr     b,a
        rts
* ------------------------------------------------------------------ the codes
        include ops.inc
o_locp  pshs    d
o_loc   ldb     ,y+
        ldd     b,u
        NEXT
o_conp  pshs    d
o_con   CONST
        NEXT
o_numbp pshs    d
o_numb  ldd     ,y++
        NEXT
o_nilcp pshs    d
o_nilc  clrd
        NEXT
o_lboxp pshs    d
o_lbox  ldb     ,y+
        ldd     b,u
        FAR
        ldd     ,x
        ON
        NEXT
o_glop  pshs    d
o_glo   CONST
        FAR
        ldd     2,x
        ON
        cmpd    #UNBOUND
        beq     nothere
        NEXT
nothere ON
        ldb     -1,y
        ldx     <GBASE
        abx
        ldd     ,x
        LEAVE   R_UNBND
o_push  pshs    d
        NEXT
o_setloc ldf    ,y+
        std     f,u
        NEXT
o_setbox std    <TT
        ldf     ,y+
        ldd     f,u
        FAR
        ldd     <TT
        std     ,x
        ON
        NEXT
o_setglo std    <TT
        CONST
        FAR
        ldd     2,x             only one that is there
        cmpd    #UNBOUND
        beq     nothere
        ldd     <TT
        std     2,x
        ON
        NEXT
o_mkbox std     <TT
        ldd     <GFREE
        beq     mb9
        std     <TU
        FAR
        ldd     2,x
        std     <GFREE
        ldd     <TT
        std     ,x
        clrd
        std     2,x
        ON
        ldd     <TU
        NEXT
mb9     ldd     <TT
        LEAVE   R_BOX
o_cons  std     <TT
        ldd     <GFREE
        beq     co9
        std     <TU
        FAR
        ldd     2,x
        std     <GFREE
        puls    d
        std     ,x
        ldd     <TT
        std     2,x
        ON
        ldd     <TU
        NEXT
co9     ldd     <TT
        LEAVE   R_CONS
o_pop   puls    d
        NEXT
o_drop  ldf     ,y+
        leas    f,s
        NEXT
o_loop  tst     <GSTOP
        bne     broken
hop     ldd     ,y              (where the value is not needed any more)
        leay    d,y
        NEXT
o_jump  equ     *
        ifdef   M6809
        tfr     d,x
        ldd     ,y
        leay    d,y
        tfr     x,d
        NEXT
        else
        ldw     ,y
        leay    w,y
        lde     <GTPG
        NEXT
        endc
broken  leay    -1,y
        LEAVE   R_BREAK
o_jnil  tstd
        beq     hop
        leay    2,y
        NEXT
o_jtrue tstd
        bne     o_jump
        leay    2,y
        NEXT
o_jnpair bitb   #1
        bne     hop
        ldx     <GPAIRS
        tst     a,x
        beq     hop
        leay    2,y
        NEXT
o_jneq  cmpd    ,s++
        bne     hop
        leay    2,y
        NEXT
* a jump if it is not so: with \1 it is; \2 is a label
COMPARE macro
        std     <TT
        andb    1,s
        lsrb
        lbcc    slowtt
        puls    d
        cmpd    <TT
        \1      \2
        ldd     ,y
        leay    d,y
        NEXT
\2    leay    2,y
        NEXT
        endm
o_jnlt  COMPARE blt,cm1
o_jngt  COMPARE bgt,cm2
o_jnle  COMPARE ble,cm3
o_jnge  COMPARE bge,cm4
o_jnne  COMPARE beq,cm5
o_addk  bitb    #1
        beq     ak8
        addd    ,y++
        bvs     ak9
        NEXT
ak9     subd    -2,y
        bra     ak7
ak8     leay    2,y
ak7     pshs    d
        ldd     -2,y
        incd
        std     <TT
        ldb     #OP_ADD
        bra     slowop
o_add   std     <TT
        andb    1,s
        lsrb
        bcc     slowtt
        ldd     <TT
        decd
        addd    ,s
        bvs     slowtt
        leas    2,s
        NEXT
o_sub   std     <TT
        andb    1,s
        lsrb
        bcc     slowtt
        ldd     ,s
        subd    <TT
        bvs     slowtt          (even, so the one more cannot be too much)
        incd
        leas    2,s
        NEXT
slowtt  ldb     -1,y
        lsrb                    (the code / 2)
slowop  stb     <GMODE
        cmpb    #OP_JNLT
        blo     toc
        cmpb    #OP_SUB
        bls     long
toc     ldd     <TT
        LEAVE   R_ARITH
* with 31 bits and a sign we do it here, if a free object is at hand
long    ldd     ,s
        bsr     toq
        bcs     toc
        stq     <CB
        ldd     <TT
        bsr     toq
        bcs     toc
        stq     <MWAIT
        ldb     <GMODE
        cmpb    #OP_ADD
        beq     lgadd
        cmpb    #OP_SUB
        beq     lgsub
        ldw     <CB+2           which is less: 1, 2: they are the same, 4
        subw    <MWAIT+2
        ldd     <CB
        sbcd    <MWAIT
        blt     lg1
        ifdef   M6809
        std     <T9             (for the flags)
        endc
        bne     lg4
        tstw
        bne     lg4
        ldb     #2
        bra     lg5
lg1     ldb     #1
        bra     lg5
lg4     ldb     #4
lg5     lda     <GMODE
        leax    lgmask-OP_JNLT,pcr
        lde     <GTPG
        leas    2,s
        bitb    a,x
        beq     lg6
        leay    2,y
        NEXT
lg6     ldd     ,y
        leay    d,y
        NEXT
lgmask  fcb     1,4,3,6,2       JNLT JNGT JNLE JNGE JNNE
lgadd   ldq     <CB
        addw    <MWAIT+2
        adcd    <MWAIT
        bvs     toc
        bra     lgres
lgsub   ldq     <CB
        subw    <MWAIT+2
        sbcd    <MWAIT
        bvs     toc
lgres   stq     <CB             the result
        addw    #$4000
        adcd    #0
        bne     lgbig
        tstw
        bmi     lgbig
        ldd     <CB+2
        lsld
        incd
lgend   leas    2,s
        lde     <GTPG
        NEXT
lgbig   ldd     <CB             - 2 to the 31 is not one of these
        cmpd    #$8000
        bne     lg7
        ldd     <CB+2
        beq     toc
lg7     lda     <GTPG
        ldb     #FREEOBJ
        tfr     d,x
        ldd     ,x
        beq     toc
        std     <TT             (b is not needed any more)
        pshs    x
        FAR
        ldw     2,x
        ldd     #T_LONG*256
        std     ,x
        clrd
        std     2,x
        ldd     <CB
        std     4,x
        ldd     <CB+2
        std     6,x
        ON
        puls    x
        stw     ,x
        ldd     <TT
        bra     lgend
* the integer D as Q; C: it is something else
toq     bitb    #1
        beq     tq1
        asrd
        tfr     d,w
        sexw
        andcc   #$FE
        rts
tq1     std     <TX
        lsra
        lsra
        lsra
        lsra
        adda    #KINDSAT
        tfr     a,b
        lda     <GTPG
        tfr     d,x
        ldb     ,x
        cmpb    #K_OBJ
        bne     tq9
        ldd     <TX
        FAR
        lda     ,x
        cmpa    #T_LONG
        bne     tq8
        ldq     4,x
        ON
        andcc   #$FE
        rts
tq8     ON
tq9     orcc    #1
        rts
o_mul   std     <TT
        andb    1,s
        lsrb
        bcc     slowtt
        ldd     ,s
        asrd
        std     <TU
        ldd     <TT
        decd
        muld    <TU
        tfr     w,x             is it the same with 16 bits?
        tste
        bpl     mu1
        incd
mu1     tstd
        bne     mu9
        tfr     x,d
        incd
        leas    2,s
        lde     <GTPG
        NEXT
mu9     ldb     #OP_MUL
        stb     <GMODE
        ldd     <TT
        asrd
        muld    <TU
        bra     lgres
* / and what is left, down and not to 0: W and D
divide  ldd     <TT
        asrd
        beq     dv9
        std     <TU
        ifdef   M6809
        bpl     dv2             without signs first
        negd
dv2     std     <T8
        ldd     2,s
        asrd
        bpl     dv3
        negd
dv3     std     <W9
        clrd
        lbsr    divq9
        tst     2,s             is the quotient below 0?
        bmi     dv4
        tst     <TU
        bpl     dv1
        bra     dv5
dv4     tst     <TU
        bmi     dv6
dv5     cmpd    #0              then one more, and what is left is from the other side
        beq     dv7
        std     <T9
        ldd     <T8
        subd    <T9
        ldx     <W9
        leax    1,x
        stx     <W9
dv7     pshs    d
        ldd     <W9
        negd
        std     <W9
        puls    d
dv6     tst     <TU             it has the sign of what we divide by
        bpl     dv1
        negd
        bra     dv1
        else
        ldd     2,s
        asrd
        tfr     d,w
        sexw
        divq    <TU
        tstd
        beq     dv1
        eora    <TU
        bpl     dv0
        eora    <TU
        addd    <TU
        decw
        bra     dv1
dv0     eora    <TU
        endc
dv1     andcc   #$FB
        rts
dv9     orcc    #4
        rts
o_div   std     <TT
        andb    1,s
        lsrb
        lbcc    slowtt
        bsr     divide
        lbeq    slowtt
        cmpw    #16384
        lbeq    slowtt
        tfr     w,d
        bra     di1
o_mod   std     <TT
        andb    1,s
        lsrb
        lbcc    slowtt
        bsr     divide
        lbeq    slowtt
di1     lsld
        incd
        leas    2,s
        lde     <GTPG
        NEXT
* elt and aref of a string or a vector in one piece; else C does it
o_elt   ldx     #PR_ELT
        bra     vr1
o_aref  ldx     #PR_AREF
vr1     stx     <TU
        bsr     where
        bcs     vr8
        beq     vr2
        ldd     ,x
        ON
        leas    2,s
        NEXT
vr2     ldb     ,x
        ON
        lda     #8              the character
        mul
        orb     #2
        leas    2,s
        NEXT
vr8     lda     #2
vr9     sta     <GN
        ldd     <TT
        pshs    d
        ldx     <TU
        lbra    prim
o_setelt ldx     #PR_SETELT
        bra     vs1
o_setaref ldx     #PR_SETAREF
vs1     stx     <TU
        bsr     where
        bcs     vs8
        beq     vs2
        ldd     2,s
        std     ,x
        ON
        leas    4,s
        NEXT
vs2     ldd     2,s
        anda    #$F8
        andb    #7
        cmpd    #2
        bne     vs7
        ldd     2,s
        lsrd
        lsrd
        lsrd
        stb     ,x
        ON
        ldd     2,s
        leas    4,s
        NEXT
vs7     ON
vs8     lda     #3
        bra     vr9
* X: where element D of the string or vector at 2,s is, interrupts are masked, and its block is there; Z: a string. C: neither
where   std     <TT
        bitb    #1
        beq     wh9
        tsta
        bmi     wh9
        ldd     2,s
        bitb    #1
        bne     wh9
        std     <TX
        lsra
        lsra
        lsra
        lsra
        adda    #KINDSAT
        tfr     a,b
        lda     <GTPG
        tfr     d,x
        ldb     ,x
        cmpb    #K_OBJ
        bne     wh9
        ldd     <TX
        FAR
        lda     ,x
        sta     <MT
        ldf     2,x
        ldd     4,x
        std     <MN
        ldd     6,x
        ON
        cmpd    <TT
        bls     wh9
        ldb     <MT
        cmpb    #T_VEC
        beq     wh2
        cmpb    #T_STR
        bne     wh9
        ldd     <TT
        lsrd
        addd    <MN
        ora     <DWIN
        tfr     d,x
        orcc    #$54            Z, too
        andcc   #$FE
        stf     [DREG]
        orcc    #4
        rts
wh2     ldd     <TT
        decd
        addd    <MN
        ora     <DWIN
        tfr     d,x
        orcc    #$50
        stf     [DREG]
        andcc   #$FA
        rts
wh9     orcc    #1
        rts
CARCDR  macro
        bitb    #1
        bne     notpair
        ldx     <GPAIRS
        ldf     a,x
        beq     notpair
        lsld
        anda    #$1F
        ora     <DWIN
        tfr     d,x
        orcc    #$50
        stf     [DREG]
        ldd     \1,x
        ON
        NEXT
        endm
o_car   CARCDR  0
o_cdr   CARCDR  2
notpair LEAVE   R_PAIR
SETCXR  macro
        bitb    #1
        bne     notpair
        ldx     <GPAIRS
        ldf     a,x
        beq     notpair
        lsld
        anda    #$1F
        ora     <DWIN
        tfr     d,x
        puls    d
        orcc    #$50
        stf     [DREG]
        std     \1,x
        ON
        NEXT
        endm
o_setcar SETCXR 0
o_setcdr SETCXR 2
* call the function of a symbol. All that it takes to know is in the symbol
o_call  pshs    d
        CONST
        FAR
        ldd     8,x             what it is, how many arguments
        ldw     10,x            the block of its code
        ldx     12,x            and the place there
        ON
        cmpa    #T_CODE
        bne     callc
        cmpb    ,y+
        bne     callc1
        ste     <GNBLK
        stx     <GPLACE
        ldx     #0
        lde     <GTPG
        bra     entx
callc   ldb     ,y+
        cmpa    #T_PRIM
        bne     callc1
        stb     <GN
prim    stx     <GPLACE         one that is written in C: which
        cmpx    #PR_LAST
        bhi     prim9
        tfr     x,d             a few are done here, if there is nothing unusual about the arguments
        leax    prtab,pcr
        abx
        ifdef   M6809
        abx
        ldd     ,x
        beq     prim9
        leax    prims,pcr
        jmp     d,x
        else
        ldb     ,x
        beq     prim9
        lde     <GTPG           (o_call had W for something else)
        leax    prims,pcr
        abx
        jmp     ,x
        endc
prim9   LEAVE   R_PRIM
callc1  ldb     -1,y
        stb     <GN
        cmpa    #T_GENER
        beq     callg
        ldb     -2,y
callc2  ldx     <GBASE
        abx
        ldd     ,x
        LEAVE   R_CALL
callg   ldb     -2,y
        ldx     <GBASE
        abx
        ldd     ,x
        FAR
        ldd     4,x             the symbol's function
        ON
* Generic function D with the GN arguments on the stack. If its cache has the methods for their classes, and the first one does not ask for the
* next, it is called at once, or done, if it is a slot's. All else is done by C, from the beginning (objects.c says how all this is kept)
gener   std     <TT
        sty     <MN
        FAR
        ldd     ,x
        ldx     6,x
        ON
        cmpb    <GN             (more than 127, if it takes a rest)
        lbne    ge9
        tfr     x,d
        FAR
        ldd     ,x
        ON
ge1     cmpd    #0
        lbeq    ge9
        FAR
        ldd     ,x
        ldx     2,x
        ON
        stx     <TU             the other entries
        FAR
        ldd     ,x
        ldx     2,x
        ON
        std     <MV             the methods
        stx     <MX             the classes that these are for
        ldb     <GN
        lslb
        leay    b,s
ge2     ldd     <MX
        beq     ge5
        FAR
        ldd     ,x
        ldx     2,x
        ON
        std     <CB
        stx     <MX
        ldd     ,--y            an argument: what is its class?
        bitb    #1
        bne     geint
        ldx     <GPAIRS
        tst     a,x
        bne     gecons
        std     <CB+2
        lsra
        lsra
        lsra
        lsra
        adda    #KINDSAT
        tfr     a,b
        lda     <GTPG
        tfr     d,x
        ldb     ,x
        cmpb    #K_OBJ
        lbne    ge9
        ldd     <CB+2
        FAR
        lda     ,x
        ldx     6,x
        ON
        cmpa    #T_INST
        lbne    ge9
        tfr     x,d
        FAR
        ldd     ,x
        ON
ge3     cmpd    <CB
        beq     ge2
        ldd     <TU
        lbra    ge1
geint   ldd     #CL_INT
        bra     ge3
gecons  ldd     #CL_CONS
        bra     ge3
ge5     ldd     <MV
        FAR
        ldd     ,x              the first method
        ON
        FAR
        ldd     ,x
        ldx     2,x
        ON
        std     <MV             its function; nil: there are some before and after
        beq     ge9
        tfr     x,d
        FAR
        ldd     ,x
        ON
        cmpd    #0
        bne     ge9
        ldy     <MN
        ldd     <MV
        FAR
        ldd     ,x
        ldw     2,x
        ste     <GNBLK
        ldw     4,x
        ldx     6,x
        ON
        stw     <GPLACE
        lde     <GTPG
        cmpa    #T_SLOT
        beq     geslot
        cmpb    <GN
        bne     ge9
        cmpa    #T_CODE
        lbeq    cf1
        cmpa    #T_CLO
        lbeq    cfclo
ge9     lde     <GTPG
        ldy     <MN
        ldd     <TT
        LEAVE   R_CALL
* slot X of the instance at ,s. B: 0 gets it, 1 sets it to what is at 2,s
geslot  cmpb    #1
        bhi     ge9
        stb     <CB
        stx     <MX
        ldd     ,s
        FAR
        ldd     6,x
        ON
        FAR
        ldd     ,x
        ldx     2,x
        ON
        stx     <CB+2           the values
        FAR
        ldd     6,x
        ON
        FAR
        ldd     ,x              the slots
        ON
gs1     cmpd    #0
        beq     ge9
        FAR
        ldd     ,x
        ldx     2,x
        ON
        stx     <CB+4
        FAR
        ldd     ,x
        ON
        cmpd    <MX
        beq     gs2
        ldd     <CB+2
        FAR
        ldd     2,x
        ON
        std     <CB+2
        ldd     <CB+4
        bra     gs1
gs2     ldd     <CB+2
        FAR
        tst     <CB
        bne     gs3
        ldd     ,x
        ON
        cmpd    #UNBOUND
        beq     ge9
        leas    2,s
        NEXT
gs3     ldd     2,s
        std     ,x
        ON
        leas    4,s
        NEXT
o_call0 CONST
        FAR
        ldd     8,x
        ldw     10,x
        ldx     12,x
        ON
        cmpd    #T_CODE*256
        bne     callc0
        ste     <GNBLK
        stx     <GPLACE
        ldx     #0
        lde     <GTPG
        bra     entx
callc0  clr     <GN
        cmpa    #T_PRIM
        beq     prim
        ldb     -1,y
        bra     callc2
* a call at the end of a function: the new frame, with its arguments, takes the place of ours, and it returns to where we would.
* If the function is not plain code with as many arguments, it is an ordinary call, and a RET follows
o_tcall pshs    d
        ldf     ,y+             bytes of our own arguments
        stf     <TM
        CONST
        FAR
        ldd     8,x
        ldw     10,x
        ldx     12,x
        ON
        cmpa    #T_CODE
        bne     tc9
        cmpb    ,y
        bne     tc9
        ste     <GNBLK
        stx     <GPLACE
        ldx     #0
tail    tst     <GSTOP          (a loop, maybe)
        bne     tbreak
        stx     <TX
        lslb
        clra
        tfr     d,w             so many bytes
        leax    d,s
        leax    -1,x            from their last one
        ldb     <TM
        addb    #7
        clra
        leay    d,u             to the last one of ours
        ldd     ,u              our frame: that of who called us
        sta     <GBLK
        ldd     2,u
        std     <GBASE
        ldd     4,u
        std     <TPC
        ldu     6,u
        tfm     x-,y-
        leas    1,y
        ldy     <TPC
        ldx     <TX
        lde     <GTPG
        bra     entx
tbreak  LEAVE   R_BREAK
tc9     puls    d
        lde     <GTPG
        leay    -1,y
        bra     o_call
o_tcall0 ldf    ,y+
        stf     <TM
        CONST
        FAR
        ldd     8,x
        ldw     10,x
        ldx     12,x
        ON
        cmpd    #T_CODE*256
        bne     tc8
        ste     <GNBLK
        stx     <GPLACE
        ldx     #0
        clrb
        bra     tail
tc8     lde     <GTPG
        leay    -1,y
        bra     o_call0
o_tcallf pshs   d
        ldf     ,y+
        stf     <TM
        ldb     ,y
        stb     <GN
        lslb
        ldd     b,s
        bitb    #1
        bne     tc7
        ldx     <GPAIRS
        tst     a,x
        bne     tc7
        FAR
        ldd     ,x
        ldw     2,x
        ste     <GNBLK
        ldw     4,x
        ldx     6,x
        ON
        stw     <GPLACE
        cmpb    <GN
        bne     tc7
        cmpa    #T_CLO
        beq     tcf1
        ldx     #0
        cmpa    #T_CODE
        beq     tail
tc7     puls    d
        lde     <GTPG
        bra     o_callf
tcf1    tfr     x,d
        FAR
        ldx     2,x
        ON
        ldb     <GN
        bra     tail
* marks: see lisp.h
o_mark  std     <TT
        ldb     ,y+
        stb     <TM
        ldd     ,y
        leax    d,y
        tfr     x,d
        subd    <GBASE
        leay    2,y
        pshs    d,u
        ldd     ,s++            (U is to be below)
        ldx     ,s
        std     ,s
        pshs    x
        ldd     <TT
        pshs    d
        ldb     <TM
        clra
mark1   pshs    d
        ldd     <GMARKS
        pshs    d
        sts     <GMARKS
        NEXT
o_unmark ldx    ,s
        stx     <GMARKS
        leas    MARK,s
        NEXT
o_bind  std     <TT
        CONST
        pshs    d
        pshs    u
        FAR
        ldw     2,x
        ldd     <TT
        std     2,x
        ON
        pshsw
        lde     <GTPG
        ldd     #M_BIND
        bra     mark1
o_unbind std    <TT
        ldd     8,s
        FAR
        ldd     4,s
        std     2,x
        ON
        ldx     ,s
        stx     <GMARKS
        leas    MARK,s
        ldd     <TT
        NEXT
o_exit  ldf     ,y+
        stf     <GN
        LEAVE   R_EXIT
o_goon  puls    x
        puls    d
        cmpx    #0
        bne     go1
        NEXT
go1     stx     <GPLACE
        LEAVE   R_GOON
* call the function that is on the stack, before its arguments
o_callf pshs    d
        ldb     ,y+
        stb     <GN
        lslb
        ldd     b,s
        std     <TT
        bitb    #1
        bne     cf9
        ldx     <GPAIRS         (a pair could look like a function)
        tst     a,x
        bne     cf9
        FAR
        ldd     ,x
        ldw     2,x
        ste     <GNBLK
        ldw     4,x
        ldx     6,x
        ON
        stw     <GPLACE
        lde     <GTPG
        cmpa    #T_GENER
        beq     cfgen
        cmpb    <GN
        bne     cf9
        cmpa    #T_CODE
        beq     cf1
        cmpa    #T_CLO
        bne     cf9
cfclo   tfr     x,d             a closure: the pair of its code and its values
        FAR
        ldx     2,x
        ON
        bra     entx
cf1     ldx     #0
        bra     entx
cfgen   ldd     <TT
        lbra    gener
cf9     ldd     <TT
        LEAVE   R_CALLF
* ------------------------------------------------------------------ functions written in C that are done here: GN arguments are on the stack.
* prim9 if C is to do it, or to say what is wrong. prtab, from tools/build.sh, says where each begins: a byte from prims, 0: not here
prims   equ     *-1
* two characters: Z and C are as after the first less the second
pchars  ldb     <GN
        cmpb    #2
        bne     pcno
        ldd     2,s
        anda    #$F8
        andb    #7
        cmpd    #2
        bne     pcno
        ldd     4,s
        anda    #$F8
        andb    #7
        cmpd    #2
        bne     pcno
        ldd     4,s
        cmpd    2,s
        rts
pcno    leas    2,s
        bra     prim9
pr_ceq  bsr     pchars
        beq     prt
prnil   clrd
prdone  ldf     <GN             D is the value
        addr    f,f
        leas    f,s
        NEXT
pr_cne  bsr     pchars
        beq     prnil
prt     ldd     #8
        bra     prdone
pr_clt  bsr     pchars
        blo     prt
        bra     prnil
pr_cgt  bsr     pchars
        bhi     prt
        bra     prnil
pr_cle  bsr     pchars
        bls     prt
        bra     prnil
pr_cge  bsr     pchars
        bhs     prt
        bra     prnil
pr_chr  bsr     pone
        anda    #$F8
        andb    #7
        cmpd    #2
        beq     prt
        bra     prnil
pr_list bsr     pone
        beq     prt
        ldx     <GPAIRS
        bitb    #1
        bne     prnil
        tst     a,x
        bne     prt
        bra     prnil
pr_num  bsr     pone            a small integer
        bitb    #1
        bne     prt
        bra     prim9
pr_sym  bsr     pone
        bitb    #7
        bne     prnil
        bsr     pkind
        cmpb    #K_SYM
        beq     prt
        bra     prnil
pr_str  bsr     pone
        bsr     pobj
        cmpa    #T_STR
        beq     prt
        bra     prnil
pr_eql  bra     eql1
pr_len  bsr     pone
        ldx     #1              a small integer, so far 0
        stx     <MN
pl1     cmpd    #0
        beq     pl3
        bitb    #1
        bne     pr9b
        ldx     <GPAIRS
        tst     a,x
        beq     pl4
        FAR
        ldd     2,x
        ON
        ldx     <MN
        leax    2,x
        stx     <MN
        cmpx    #$7FFF          (a circle, perhaps)
        bne     pl1
pr9b    lbra    prim9
pl3     ldd     <MN
        bra     prdone
pl4     ldx     <MN
        cmpx    #1
        bne     pr9b            the end is something else
        bsr     pobj
        cmpa    #T_STR
        beq     pl5
        cmpa    #T_VEC
        bne     pr9b
pl5     tfr     x,d
        lbra    prdone
eql1    ldb     <GN
        cmpb    #2
        bne     pr9b
        ldd     ,s
        cmpd    2,s
        lbeq    prt
        bitb    #1
        bne     pe9
        bsr     pkind           (numbers that are cells: C compares them)
        cmpb    #K_OBJ
        bhs     pr9b
pe9     lbra    prnil
* the only argument
pone    ldb     <GN
        decb
        bne     pono
        ldd     2,s
        rts
pono    leas    2,s
        bra     pr9b
* B: the kind of cell D (with a small integer: anything); TX: D
pkind   std     <TX
        lsra
        lsra
        lsra
        lsra
        adda    #KINDSAT
        tfr     a,b
        lda     <GTPG
        tfr     d,x
        ldb     ,x
        rts
* A: the type of the object D, 0 if it is none; X its last word
pobj    bitb    #1
        bne     po9
        bsr     pkind
        cmpb    #K_OBJ
        bne     po9
        ldd     <TX
        FAR
        lda     ,x
        ldx     6,x
        ON
        rts
po9     clra
        rts
PRIM    macro
        ifdef   M6809
        fdb     \1-prims
        else
        fcb     \1-prims
        endc
        endm
NOPRIM  macro
        ifdef   M6809
        fdb     0
        else
        fcb     0
        endc
        endm
        include prtab.inc
        ifndef  M6809
        ifgt    pr_len-prims-255
        error   prtab has bytes
        endc
        endc
* the new frame
enter   ldx     <GMORE
entx    cmps    <GLIMIT
        blo     full
        pshs    x,y,u           (X is in the place of the base)
        ldd     <GBASE
        std     ,s
        ldd     <GBLK
        pshs    d
        tfr     s,u
        lda     <GNBLK
        sta     <GBLK
        cmpa    <GMAPD
        beq     en1
        pshs    x
        lbsr    mapcode
        puls    x
en1     tfr     x,y             its values, if it is a closure
        ldd     <GPLACE
        ora     <GCWIN
        std     <GBASE
        cmpy    #0
        beq     en3
en2     tfr     y,d
        FAR
        ldd     ,x
        ldy     2,x
        ON
        pshs    d
        cmpy    #0
        bne     en2
en3     ldx     <GBASE
        ldd     ,x
        leay    d,x
        NEXT
full    stx     <GMORE
        LEAVE   R_STACK
o_mkclo ldf     ,y+
        stf     <GN
        LEAVE   R_CLO
o_ret   ldf     ,y+
        tfr     u,s
        std     <TT
        puls    d
        sta     <GBLK
        cmpa    <GMAPD
        bne     re2
re1     puls    x,y,u
        stx     <GBASE
        leas    f,s
        ldd     <TT
        NEXT
re2     tsta
        beq     re3
        pshsw
        lbsr    mapcode
        pulsw
        bra     re1
re3     puls    x,y,u
        stx     <GBASE
        leas    f,s
        ldd     <TT
        LEAVE   R_STOP
