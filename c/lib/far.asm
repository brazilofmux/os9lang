* int _far(int put, int block, unsigned at, char *p, int n, int spare): copies n bytes from p to the block, or from there to p.
* A native function of the library, as gfx.asm; it says how the block is reached: for some bytes at a time interrupts are
* masked, and the block is in place of a page of the program that is in a window, but not ours. -1: there is no such window
CC      equ     1
        include defs.asm
MMU     equ     $FFA8
SEG     equ     64              so many bytes with interrupts masked: 200 cycles
        org     SRET
OWN     rmb     1               the block that belongs in the window
BLK     rmb     1
WIN     rmb     1
REG     rmb     2               the window's register
        org     0
        fdb     2               the frame, as c2n has it
        fcb     $F8             nat
        pshs    u
        ldx     #WINS
        ldb     <NWIN
fw1     lda     ,x
        cmpa    <PAGE
        beq     fw2
        cmpa    #$FF
        beq     fw2
        lde     1,x
        cmpe    #$E0            (the end of that one cannot be had)
        blo     fw3
fw2     leax    3,x
        decb
        bne     fw1
        clra
        lde     17,u
        beq     none
fw3     adda    <CODE+1
        sta     <OWN
        lda     9,u
        sta     <BLK
        tfr     e,a
        sta     <WIN
        lsra
        lsra
        lsra
        lsra
        lsra
        ldx     #MMU
        leax    a,x
        stx     <REG
        ldd     10,u
        anda    #$1F
        ora     <WIN
        tfr     d,x             the block's place
        ldy     12,u            ours
        tst     7,u
        beq     loop
        exg     x,y             from X to Y
loop    ldw     14,u
        beq     done
        cmpw    #SEG
        bls     lo1
        ldw     #SEG
lo1     ldd     14,u
        subr    w,d
        std     14,u
        lda     <BLK
        ldb     <OWN
        orcc    #$50
        sta     [REG]
        tfm     x+,y+
        stb     [REG]
        andcc   #$AF
        bra     loop
none    ldd     #-1
        bra     out
done    clrd
out     puls    u
        jmp     <NVEC+9
