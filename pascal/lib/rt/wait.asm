* int p7_wait(uchar *g): waits until a child ends or a signal comes: 1, and g[2] is the child, 0 if it was only a signal, g[3] its
* status. 0 if there was a signal before, in g[0] or g[1]; an error is below 0.
* Interrupts are masked from looking for a signal until the system has the call: so none can come between them, and
* F$Wait does not wait for one that has been. A native function, as ../../../c/lib/far.asm
CC      equ     1
        include defs.asm
NVEC    equ     $F0
        org     0
        fdb     2
        fcb     $F8
        pshs    u
        ldx     6,u
        orcc    #$50
        ldd     ,x
        bne     was
        SYS     F$Wait
        andcc   #$AF            (the carry stays)
        bcs     err
        std     2,x
        ldd     #1
        bra     out
was     andcc   #$AF
        clrd
        bra     out
err     clra
        negd
out     puls    u
        jmp     <NVEC+9
