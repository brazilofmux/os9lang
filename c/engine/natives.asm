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
* a FILE, as in lib/stdio.h
F.P     equ     0               the next character to read
F.N     equ     2               how many are left; or how many wait to be written
F.BUF   equ     4
F.SIZE  equ     6
F.FLAG  equ     8
F.PATH  equ     9
FREAD   equ     1               it may be read, written
FWRITE  equ     2
FLINE   equ     4               a terminal: a line at a time
FEOF    equ     8
FERR    equ     $10
FOUT    equ     $20             the buffer has what is to be written; what was read
FIN     equ     $40
FSTR    equ     $80             a string: there is no path
r__exit puls    d
        lbra    quit
* int _files(FILE *stdin, int *errno): stdout comes after stdin
r__files ldx    ,s
        stx     <STDIN
        leax    10,x
        stx     <STDOUT
        ldx     2,s
        stx     <ERRP
rt0     clrd
        bra     rtres
* _fail(int n)
r__fail ldb     1,s
        lbra    rterr
* char *_params(void)
r__params ldd   #PARMS
        bra     rtres
* error B of OS-9: errno, and -1
rterrno clra
        ldx     <ERRP
        beq     rm1
        std     ,x
rm1     ldd     #-1
        bra     rtres
* int _os9(int code, struct registers *r)
r__os9  ldx     2,s
        lda     1,s
        ldb     #$39
        std     <T1
        ldd     #$103F
        std     <T0
        pshs    u
        ldd     1,x
        ldy     6,x
        ldu     8,x
        ldx     4,x
        jsr     <T0
        pshs    cc,d,x,y,u
        ldx     13,s
        leau    ,s
        ldb     #3
os1     lda     ,u+
        sta     ,x+
        decb
        bne     os1
        leax    1,x
        ldb     #6
os2     lda     ,u+
        sta     ,x+
        decb
        bne     os2
        puls    cc,d,x,y,u
        puls    u
        bcs     rterrno
        bra     rt0
* char *_sbrk(int n): more memory, -1 if there is none
r__sbrk ldd     <HTOP
        addd    ,s
        bcs     rm1
        tfr     d,x
        addd    #768            256 of them stay under the stack
        bcs     rm1
        cmpr    s,d
        bhs     rm1
        subd    #512
        std     <HLIM
        ldd     <HTOP
        stx     <HTOP
        lbra    rtres
* int setjmp(jmp_buf b): the page, where it goes on, U, S
r_setjmp ldx    ,s
        lda     <PAGE
        sta     ,x
        ldd     <IPSAV
        subd    <WBASE
        std     1,x
        stu     3,x
        sts     5,x
        lbra    rt0
* void longjmp(jmp_buf b, int v)
r_longjmp puls  x,y
        cmpy    #0
        bne     lj1
        leay    1,y
lj1     ldu     3,x
        lds     5,x
        lda     ,x
        ldx     1,x
        lbsr    setpage
        tfr     y,d
        ldy     <WBASE
        exg     d,x
        leay    d,y
        tfr     x,d
        sty     <IPSAV
        lbra    rtres
* ---------------------------------------------------------------- characters
* int putchar(int c)
r_putchar ldd   ,s
        ldx     <STDOUT
        bra     fp1
* int fputc(int c, FILE *f)
r_fputc ldd     ,s
        ldx     2,s
fp1     bsr     put
        bcs     fp9
        ldb     1,s
        clra
        lbra    rtres
fp9     ldd     #-1
        lbra    rtres
* B to file X: carry if that fails; X, Y and U stay
put     lda     F.FLAG,x
        bita    #FOUT
        beq     pu5
pu1     ldw     F.N,x
        addw    F.BUF,x
        stb     ,w
        ldw     F.N,x
        incw
        stw     F.N,x
        cmpw    F.SIZE,x
        beq     pu3
        cmpb    #13
        bne     pu2
        bita    #FLINE
        bne     flushx
pu2     clrb
        rts
pu3     tsta                    a string that is full: the rest is lost
        bpl     flushx
        decw
        stw     F.N,x
        clrb
        rts
pu5     bita    #FWRITE         the first one to be written
        beq     pu9
        anda    #$FF-FIN-FEOF
        ora     #FOUT
        sta     F.FLAG,x
        clrw
        stw     F.N,x
        bra     pu1
pu9     ora     #FERR
        sta     F.FLAG,x
        comb
        rts
* what waits in file X is written: carry if that fails
flushx  lda     F.FLAG,x
        bmi     fx8             a string
        bita    #FOUT
        beq     fx8
        pshs    b,x,y,u
        tfr     x,u
        ldy     F.N,u
        beq     fx7
        clrd
        std     F.N,u
        ldx     F.BUF,u
fx1     pshs    x,y
        lda     F.PATH,u
        ldb     F.FLAG,u
        bitb    #FLINE
        beq     fx2
        SYS     I$WritLn        (a line feed after the line's end)
        bra     fx3
fx2     SYS     I$Write
fx3     bcs     fx9
        tfr     y,w             how many went out
        puls    x,y
        addr    w,x
        subr    w,y
        cmpy    #0
        bne     fx1
fx7     puls    b,x,y,u
fx8     clra                    (no carry)
        rts
fx9     leas    4,s
        lda     F.FLAG,u
        ora     #FERR
        sta     F.FLAG,u
        clra
        ldx     <ERRP
        std     ,x
        puls    b,x,y,u
        coma
        rts
* int _flush(FILE *f)
r__flush ldx    ,s
        bsr     flushx
        lbcs    fp9
        lbra    rt0
* what standard output has waiting, when the program ends
flush   ldx     <STDOUT
        bne     flushx
        rts
* int getchar(void)
r_getchar ldx   <STDIN
        bra     fg1
* int fgetc(FILE *f)
r_fgetc ldx     ,s
fg1     bsr     getc
        lbcs    fp9
        lbra    rtres
* the next character of file X: D, or carry; X, Y and U stay
getc    ldd     F.N,x
        beq     gc3
        lda     F.FLAG,x
        bita    #FIN
        beq     gc3
        ldd     F.N,x
gc2     decd
        std     F.N,x
        ldw     F.P,x
        ldb     ,w
        incw
        stw     F.P,x
        clra
        rts
gc3     bsr     fill
        bcc     gc2
        rts
* more of file X: how much is in D, or carry
fill    lda     F.FLAG,x
        bmi     fi8             a string
        bita    #FREAD
        lbeq    pu9
        bita    #FOUT
        beq     fi1
        lbsr    flushx
        bcs     fi9
fi1     pshs    x
        ldx     <STDOUT         (a question may wait there)
        lda     F.FLAG,x
        bita    #FLINE
        beq     fi2
        lbsr    flushx
fi2     puls    x
        lda     F.FLAG,x
        anda    #$FF-FOUT-FEOF
        ora     #FIN
        sta     F.FLAG,x
        pshs    x,y,u
        tfr     x,u
        ldx     F.BUF,u         the first byte is for ungetc
        leax    1,x
        stx     F.P,u
        ldy     F.SIZE,u
        leay    -1,y
        lda     F.PATH,u
        ldb     F.FLAG,u
        bitb    #FLINE
        beq     fi3
        SYS     I$ReadLn
        bra     fi4
fi3     SYS     I$Read
fi4     bcs     fi5
        tfr     y,d
        puls    x,y,u
        std     F.N,x
        beq     fi8
        andcc   #$FE
        rts
fi5     puls    x,y,u
        cmpb    #211            the end of the file
        beq     fi8
        clra
        ldw     <ERRP
        std     ,w
        lda     #FERR
        bra     fi7
fi8     lda     #FEOF
fi7     ora     F.FLAG,x
        sta     F.FLAG,x
        clrd
        std     F.N,x
        coma
fi9     rts
* int _put(char *s, int n, FILE *f): how many were written
r__put  ldx     4,s
        ldy     ,s
        ldd     2,s
        beq     rtd
wr1     pshs    d
        ldb     ,y+
        lbsr    put
        puls    d
        bcs     wr2
        decd
        bne     wr1
wr2     subd    2,s
        negd
rtd     lbra    rtres
* int _get(char *s, int n, FILE *f, int stop): how many were read. stop: not beyond a line's end
r__get  ldx     4,s
        ldy     ,s
        ldd     2,s
        beq     rtd
rd1     pshs    d
        lbsr    getc
        bcs     rd3
        stb     ,y+
        cmpb    #13
        bne     rd2
        tst     2+7,s
        beq     rd2
        puls    d
        decd
        bra     wr2
rd2     puls    d
        decd
        bne     rd1
        bra     wr2
rd3     puls    d
        bra     wr2
* ---------------------------------------------------------------- memory and strings
r_memmove ldx   ,s
        cmpx    2,s
        bls     r_memcpy
        ldw     4,s             from the end
        ldy     2,s
        addr    w,x
        addr    w,y
        leax    -1,x
        leay    -1,y
        tfm     y-,x-
        bra     rts1
r_memcpy ldx    ,s
        ldy     2,s
        ldw     4,s
        tfm     y+,x+
rts1    ldd     ,s
        lbra    rtres
r_memset ldx    ,s
        ldw     4,s
        leay    3,s
        tfm     y,x+
        bra     rts1
r_strlen ldx    ,s
        bsr     strend
        tfr     x,d
        subd    ,s
        lbra    rtres
strend  tst     ,x+
        bne     strend
        leax    -1,x
        rts
r_strcat ldx    ,s
        bsr     strend
        bra     sc0
r_strcpy ldx    ,s
sc0     ldy     2,s
sc1     lda     ,y+
        sta     ,x+
        bne     sc1
        bra     rts1
r_strcmp clrw                   (65,536 at most)
        bra     sx0
r_strncmp ldw   4,s
        beq     cmeq
sx0     ldx     ,s
        ldy     2,s
sx1     lda     ,x+
        cmpa    ,y+
        bne     cmne
        tsta
        beq     cmeq
        decw
        bne     sx1
cmeq    clrd
        lbra    rtres
cmne    bhi     cm1             (as unsigned characters)
        ldd     #-1
        lbra    rtres
cm1     ldd     #1
        lbra    rtres
r_memcmp ldx    ,s
        ldy     2,s
        ldw     4,s
        beq     cmeq
mc1     lda     ,x+
        cmpa    ,y+
        bne     cmne
        decw
        bne     mc1
        bra     cmeq
r_memchr ldx    ,s
        ldb     3,s
        ldw     4,s
        beq     cmeq
mh1     cmpb    ,x+
        beq     mh2
        decw
        bne     mh1
        bra     cmeq
mh2     tfr     x,d
        decd
        lbra    rtres
r_strchr ldx    ,s
        ldb     3,s
ch1     lda     ,x+
        cmpr    b,a
        beq     mh2
        tsta
        bne     ch1
        bra     cmeq
