* tests single.asm: from standard input records of 9 bytes, an operation 0 to 3
* and two SINGLEs; to standard output 5 for each: a SINGLE, and 1 if it failed.
* A record with 9: times the operations, for VCC's sampler.
        nam     stest
SYS     macro
        swi2
        fcb     \1
        endm
        mod     size,name,$11,$81,start,data
        org     0
PHASE   rmb     2
SRET    rmb     2
SEXP    rmb     2
SEXB    rmb     2
SDIF    rmb     1
SIP     rmb     2
STMP    rmb     4
STMP2   rmb     6
SCNT    rmb     1
SLOST   rmb     1
SBITS   rmb     1
SLOW    rmb     2
SVH     rmb     2
SVL     rmb     2
SVB     rmb     4
SQ1     rmb     2
SQ2     rmb     2
COUNT   rmb     2
        rmb     $100-.
MAGIC   rmb     4
REC     rmb     9
OUT     rmb     5
        rmb     400
data    equ     .
name    fcs     /stest/
start   ldq     #$12345678
        stq     MAGIC
        clrd
        std     <PHASE
loop    ldx     #REC
        ldy     #9
        clra
        SYS     $89
        lbcs    quit
        lda     REC
        cmpa    #9
        lbeq    time
        bita    #$10
        bne     wide
        ldx     #REC+1
        lbsr    sload
        ldx     #REC+5
        lbsr    sload
        ldb     REC
        beq     o0
        decb
        beq     o1
        decb
        beq     o2
        lbsr    sdiv
        bra     o3
o0      lbsr    sadd
        bra     o4
o1      lbsr    ssub
        bra     o4
o2      lbsr    smul
o4      andcc   #$FE
o3      rolb
        ldx     #OUT
        stb     4,x
        lbsr    sstore
        ldb     OUT+4
        rolb
        andb    #3
        stb     OUT+4
        ldx     #OUT
        ldy     #5
        lda     #1
        SYS     $8A
        bcc     loop
* operations on all 32 bits of the mantissas. The first byte: bits 0 and 1 the
* operation, 2 and 3 the signs, 5 to 7 how much smaller b is, in steps of 5. Out
* come the 6 bytes of the result.
wide    ldq     REC+1
        pshsw
        pshs    d
        ldd     #SBIAS
        tim     #4;REC
        beq     w1
        ora     #$80
w1      pshs    d
        ldq     REC+5
        pshsw
        pshs    d
        ldb     REC
        lsrb
        lsrb
        lsrb
        lsrb
        lsrb
        lda     #5
        mul
        negd
        addd    #SBIAS
        tim     #8;REC
        beq     w2
        ora     #$80
w2      pshs    d
        ldb     REC
        andb    #3
        beq     w3
        decb
        beq     w4
        decb
        beq     w5
        lbsr    sdiv
        bra     w6
w3      lbsr    sadd
        bra     w6
w4      lbsr    ssub
        bra     w6
w5      lbsr    smul
w6      leax    ,s
        ldy     #6
        lda     #1
        SYS     $8A
        leas    6,s
        lbcc    loop
quit    clrb
        SYS     $06
* phases for the sampler, 4000 times each: 1 the loop, 2 a load and a store,
* 3 and up the four operations with two loads and a store
time    inc     <PHASE+1
        ldd     #4000
        std     <COUNT
t1      ldd     <COUNT
        decd
        std     <COUNT
        bne     t1
        inc     <PHASE+1
        ldd     #4000
        std     <COUNT
t2      ldx     #REC+1
        lbsr    sload
        ldx     #OUT
        lbsr    sstore
        ldd     <COUNT
        decd
        std     <COUNT
        bne     t2
        leay    sadd,pcr
        bsr     timed
        leay    ssub,pcr
        bsr     timed
        leay    smul,pcr
        bsr     timed
        leay    sdiv,pcr
        bsr     timed
        clr     <PHASE+1
        lbra    loop
timed   inc     <PHASE+1
        ldd     #4000
        std     <COUNT
t3      ldx     #REC+1
        lbsr    sload
        ldx     #REC+5
        lbsr    sload
        jsr     ,y
        ldx     #OUT
        lbsr    sstore
        ldd     <COUNT
        decd
        std     <COUNT
        bne     t3
        rts
        include single.asm
        emod
size    equ     *
        end
