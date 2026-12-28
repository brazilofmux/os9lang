* What programs do most with sets and text, each assembled by itself, as F_name, to a native function (../../tools/rt.sh; what
* one looks like is in ../../../c/lib/far.asm). Arguments from 6,u, the last one pushed first
        org     0
        fdb     2               the frame, as c2n has it
        fcb     $F8             nat
        fcb     $20,$12         the second beginning, for native code in this page
        fcb     $9E,$3D,$35,$20,$34,$70,$33,$E4,$30,$7E,$9C,$05,$24,$02,$9D,$FC,$1F,$14
        ifdef   M6809
W9      equ     $26             as ../../../c/engine/m6809.asm has them
T9      equ     $28
T8      equ     $09
P9      equ     $02
        endc
NVEC    equ     $F0             (NVEC+3 calls; the end: NVEC+6 without a result, NVEC+9 with one, in D)

* X: element's byte (its number is at 8,u, below 256); B: its bit
BIT     macro
        ldb     9,u
        lsrb
        lsrb
        lsrb
        ldx     6,u
        abx
        ldb     9,u
        andb    #7
        leay    bits,pcr
        ldb     b,y
        endm

        ifdef   F_in            in(set, e): is it there?
        lda     8,u
        bne     in0
        BIT
        clra
        andb    ,x
        beq     in1
        ldb     #1
in1     jmp     <NVEC+9
in0     clrd
        jmp     <NVEC+9
bits    fcb     1,2,4,8,16,32,64,128
        endc

        ifdef   F_sadd          sadd(set, e)
        lda     8,u
        bne     bad
        BIT
        orb     ,x
        stb     ,x
        jmp     <NVEC+6
bad     jsr     <NVEC+3         p7_seterr
        fcb     0,0,0,0,$F8
        jmp     <NVEC+6
bits    fcb     1,2,4,8,16,32,64,128
        endc

        ifdef   F_sdel          sdel(set, e)
        lda     8,u
        bne     bad
        BIT
        comb
        andb    ,x
        stb     ,x
        jmp     <NVEC+6
bad     jsr     <NVEC+3         p7_seterr
        fcb     0,0,0,0,$F8
        jmp     <NVEC+6
bits    fcb     1,2,4,8,16,32,64,128
        endc

        ifdef   F_sadr          sadr(set, hi, lo, e): and e must be one of lo to hi, which are below 256
        ldd     12,u
        cmpd    10,u
        blt     bad
        cmpd    8,u
        bgt     bad
        ldx     6,u
        lsrb
        lsrb
        lsrb
        abx
        ldb     13,u
        andb    #7
        leay    bits,pcr
        ldb     b,y
        orb     ,x
        stb     ,x
        jmp     <NVEC+6
bad     jsr     <NVEC+3         p7_seterr
        fcb     0,0,0,0,$F8
        jmp     <NVEC+6
bits    fcb     1,2,4,8,16,32,64,128
        endc

        ifdef   F_szero         szero(set)
        ldx     6,u
        leay    zero,pcr
        ldw     #32
        tfm     y,x+
        jmp     <NVEC+6
zero    fcb     0
        endc

        ifdef   F_sunn          sunn(to, y, x)
OP      macro
        ifdef   M6809
        ora     ,y+
        orb     ,y+
        else
        ord     w,y
        endc
        endm
        endc
        ifdef   F_sint
OP      macro
        ifdef   M6809
        anda    ,y+
        andb    ,y+
        else
        andd    w,y
        endc
        endm
        endc
        ifdef   F_sdif          x but not y
OP      macro
        ifdef   M6809
        ldd     ,y++
        coma
        comb
        anda    ,x+
        andb    ,x+
        else
        ldd     w,y
        comd
        andd    w,x
        endc
        endm
        endc
        ifdef   BINARY
        ldy     8,u
        ldx     10,u
        ifdef   M6809
        lda     #16
        pshs    a,u
        ldu     6,u
bi1     equ     *
        ifndef  F_sdif
        ldd     ,x++
        endc
        OP
        std     ,u++
        dec     ,s
        bne     bi1
        puls    a,u
        else
        ldw     #30
        pshs    u
        ldu     6,u
bi1     equ     *
        ifndef  F_sdif
        ldd     w,x
        endc
        OP
        std     w,u
        decw
        decw
        bpl     bi1
        puls    u
        endc
        jmp     <NVEC+6
        endc

        ifdef   F_schk          schk(hi, lo, set): there is nothing in it but lo to hi
        ldx     10,u
        ldw     #16
sc1     ldd     ,x++
        bne     sc3
sc2     decw
        bne     sc1
        jmp     <NVEC+6
sc3     tsta
        beq     sc4
        leax    -1,x
        bsr     byte
        leax    1,x
        ldb     -1,x
        beq     sc2
sc4     tfr     b,a
        bsr     byte
        bra     sc2
* A, before X: has it anything else?
byte    pshs    a
        tfr     x,d
        subd    10,u
        decb                    its number
        lslb
        lslb
        lslb
        clra
        tfr     d,y
        cmpd    8,u
        blt     by2
        addd    #7
        cmpd    6,u
        bgt     by2
        puls    a,pc
by2     lsr     ,s              bit by bit
        bcc     by3
        cmpy    8,u
        blt     bad
        cmpy    6,u
        bgt     bad
by3     leay    1,y
        tst     ,s
        bne     by2
        puls    a,pc
bad     jsr     <NVEC+3         p7_seterr
        fcb     0,0,0,0,$F8
        jmp     <NVEC+6
        endc

* a file, as rt.h has it
F.P     equ     0
F.N     equ     2
F.BUF   equ     4
F.SIZE  equ     6
F.FLAG  equ     8
MODE    equ     10
STATE   equ     11
SIZE    equ     12
EOLN    equ     14
LAST    equ     15
PFLAG   equ     17
ELT     equ     22
FLINE   equ     4
FOUT    equ     $20
FTEXT   equ     8

* the slow way, in C: a function with the same arguments, n words of them
SLOW    macro
        ldw     #2*\1
        leay    6,u
        subr    w,s
        tfr     s,x
        tfm     y+,x+
        puls    d
        jsr     <NVEC+3
        fcb     0,0,0,2*\1,$F8 (c3 puts the function's place here; how much the arguments take; nat)
        endm

        ifdef   F_wrc           wrc(f, w, c)
        ldx     6,u
        ldd     8,u
        cmpd    #1
        bne     slow
        lda     MODE,x
        cmpa    #2
        bne     slow
        ldb     11,u
        endc
        ifdef   F_out           out(f, c)
        ldx     6,u
        ldb     9,u
        endc
        ifdef   F_wln           wln(f)
        ldx     6,u
        lda     MODE,x
        cmpa    #2
        bne     slow
        ldb     #13
        endc
        ifdef   F_put           put(f)
        ldx     6,u
        lda     MODE,x
        cmpa    #2
        bne     slow
        tst     LAST,x          (does f^ have a value)
        beq     slow
        lda     PFLAG,x
        bita    #FTEXT
        bne     pt1
        ldd     SIZE,x
        cmpd    #1
        bne     slow
pt1     ldb     ELT+1,x
        endc
        ifdef   ONE
        lda     F.FLAG,x
        bita    #FOUT           (then something is in the buffer, and it can take more)
        beq     slow
        bita    #FLINE
        beq     ou1
        cmpb    #13
        beq     slow
ou1     ldw     F.N,x
        incw
        cmpw    F.SIZE,x
        bhs     slow
        stw     F.N,x
        addw    F.BUF,x
        stb     -1,w
        ifdef   F_put
        clr     LAST,x
        endc
        jmp     <NVEC+6
        endc
        ifdef   F_wrc
slow    SLOW    3
        jmp     <NVEC+6
        endc
        ifdef   F_wln
slow    SLOW    1
        jmp     <NVEC+6
        endc
        ifdef   F_put
slow    SLOW    1
        jmp     <NVEC+6
        endc
        ifdef   F_out
slow    SLOW    2
        jmp     <NVEC+6
        endc

        ifdef   F_outs          outs(f, s, n)
        ldx     6,u
        lda     F.FLAG,x
        anda    #FOUT+FLINE
        cmpa    #FOUT
        bne     slow
        ldd     F.N,x
        ldw     F.BUF,x
        addr    d,w
        addd    10,u
        cmpd    F.SIZE,x
        bhs     slow
        std     F.N,x
        tfr     w,x
        ldy     8,u
        ldw     10,u
        tfm     y+,x+
        jmp     <NVEC+6
slow    SLOW    3
        jmp     <NVEC+6
        endc

        ifdef   F_wrs           wrs(f, n, s, w): as many as it is wide, mostly
        ldx     6,u
        lda     MODE,x
        cmpa    #2
        bne     slow
        lda     F.FLAG,x
        anda    #FOUT+FLINE
        cmpa    #FOUT
        bne     slow
        ldd     12,u
        ble     slow
        cmpd    8,u
        bne     slow
        addd    F.N,x
        cmpd    F.SIZE,x
        bhs     slow
        ldw     F.N,x
        std     F.N,x
        addw    F.BUF,x
        tfr     w,x
        ldy     10,u
        ldw     8,u
        tfm     y+,x+
        jmp     <NVEC+6
slow    SLOW    4
        jmp     <NVEC+6
        endc

DIGITS  macro                   W, below 32769, in digits before X; on a 6809 five bytes there are written
        ifdef   M6809
        leax    -5,x
        ldd     #$2F2F          (one less than '0)
        std     ,x
        std     2,x
        tfr     w,d
di1     inc     ,x
        subd    #10000
        bcc     di1
        addd    #10000
di2     inc     1,x
        subd    #1000
        bcc     di2
        addd    #1000
di3     inc     2,x
        subd    #100
        bcc     di3
        addd    #100
di4     inc     3,x
        subd    #10
        bcc     di4
        addb    #10+'0
        stb     4,x
        ldd     #$3004          and without the zeros in front
di5     cmpa    ,x
        bne     di6
        leax    1,x
        decb
        bne     di5
di6     equ     *
        else
di1     clrd
        divq    #10
        addb    #'0
        stb     ,-x
        tstw
        bne     di1
        endc
        endm

        ifdef   F_dec           dec(p, v): v's digits before p; where they begin
        ldx     6,u
        ldw     8,u
        DIGITS
        tfr     x,d
        jmp     <NVEC+9
        endc

        ifdef   F_wri           wri(f, w, v)
        ldx     6,u
        lda     MODE,x
        cmpa    #2
        bne     slow
        lda     F.FLAG,x
        anda    #FOUT+FLINE
        cmpa    #FOUT
        bne     slow
        ldd     8,u
        ble     slow
        cmpd    #100
        bhi     slow
        leas    -6,s
        leax    6,s
        ldw     10,u
        bpl     wi1
        clrd
        subr    w,d
        tfr     d,w
wi1     DIGITS
        tst     10,u
        bpl     wi2
        lda     #'-
        sta     ,-x
wi2     leay    6,s
        tfr     y,d
        subr    x,d             so many characters
        tfr     d,w
        cmpd    8,u
        bhs     wi3
        ldd     8,u
wi3     pshs    d               and with the blanks
        tfr     x,y
        ldx     6,u
        addd    F.N,x
        cmpd    F.SIZE,x
        bhs     slow
        pshs    d
        ldd     F.N,x
        addd    F.BUF,x
        puls    x
        exg     d,x
        std     [6,u]           (F.P; not in use now)
        ldd     ,s
        subr    w,d
        beq     wi5
        lda     #32
wi4     sta     ,x+
        decb
        bne     wi4
wi5     tfm     y+,x+
        ldx     6,u
        ldd     F.P,x
        std     F.N,x
        jmp     <NVEC+6
slow    SLOW    3
        jmp     <NVEC+6
        endc

* the next byte of a file of bytes, not text, into B, A is 0; to \1 if that is not simple
GETBYTE macro
        ldd     SIZE,x
        decd
        bne     \1
        ldd     F.N,x
        beq     \1
        decd
        std     F.N,x
        ldy     F.P,x
        clra
        ldb     ,y+
        sty     F.P,x
        endm

* f^ there, unless it is the end; to more if that is not simple
GETONE  macro
        ldx     6,u
        lda     MODE,x
        deca
        bne     more
        lda     STATE,x
        bne     fi9
        lda     PFLAG,x
        bita    #FTEXT
        ifdef   BYTES
        beq     fi5
        else
        beq     more
        endc
        ldd     F.N,x
        beq     more
        decd
        std     F.N,x
        ldy     F.P,x
        clra
        ldb     ,y+
        sty     F.P,x
        cmpb    #13
        beq     fi2
        std     ELT,x
        clrd
        bra     fi3
fi2     ldb     #32
        std     ELT,x
        ldd     #$101
fi3     std     EOLN,x          (and LAST)
        lda     #1
        sta     STATE,x
        ifdef   BYTES
        bra     fi9
fi5     GETBYTE more
        std     ELT,x
        inc     STATE,x
        endc
fi9     equ     *
        endm

        ifdef   F_fill          fill(f)
        GETONE
        jmp     <NVEC+6
more    SLOW    1
        jmp     <NVEC+6
        endc

        ifdef   F_fbuf          fbuf(f): f^'s place
        GETONE
fb1     leax    ELT,x
        tfr     x,d
        jmp     <NVEC+9
more    lda     MODE,x
        cmpa    #2
        bne     slow
        lda     #1              it is being given a value
        sta     LAST,x
        bra     fb1
slow    SLOW    1
        jmp     <NVEC+9
        endc

        ifdef   F_get           get(f)
        ldx     6,u
        ldd     MODE,x          (and STATE)
        cmpd    #$101
        bne     slow
        clr     STATE,x
        jmp     <NVEC+6
slow    SLOW    1
        jmp     <NVEC+6
        endc

        ifdef   F_eoln          eoln(f)
        GETONE
        ldb     STATE,x
        decb
        bne     more
        clra
        ldb     EOLN,x
        jmp     <NVEC+9
more    SLOW    1
        jmp     <NVEC+9
        endc

        ifdef   F_peek          peek(f): the next character in this line, or 0
        GETONE
        ldb     STATE,x
        decb
        bne     more
        ldb     EOLN,x
        bne     pe1
        ldd     ELT,x
        jmp     <NVEC+9
pe1     clrd
        jmp     <NVEC+9
more    SLOW    1
        jmp     <NVEC+9
        endc

        ifdef   F_eof           eof(f)
        GETONE
        ldb     STATE,x
        clra
        decb                    (2 is the end)
        jmp     <NVEC+9
more    SLOW    1
        jmp     <NVEC+9
        endc

        ifdef   F_rdc           rdc(f): f^, and on
        ldx     6,u
        lda     MODE,x
        deca
        bne     slow
        lda     STATE,x
        beq     rd1
        deca
        bne     slow
        sta     STATE,x
        ldd     ELT,x
        jmp     <NVEC+9
rd1     lda     PFLAG,x
        bita    #FTEXT
        beq     rd3
        ldd     F.N,x
        beq     slow
        decd
        std     F.N,x
        ldy     F.P,x
        clra
        ldb     ,y+
        sty     F.P,x
        cmpb    #13
        beq     rd2
        clr     EOLN,x
        clr     LAST,x
        jmp     <NVEC+9
rd2     ldd     #$101
        std     EOLN,x
        ldd     #32
        jmp     <NVEC+9
rd3     GETBYTE slow
        jmp     <NVEC+9
slow    SLOW    1
        jmp     <NVEC+9
        endc
