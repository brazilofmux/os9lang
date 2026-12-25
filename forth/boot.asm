* The OS-9 module around the Forth image: it copies the image to the fixed
* address in the data area where it runs.
IMAGE   equ     $0100
MEMORY  equ     $6000           data memory; more with the shell's #nnK
        mod     eom,name,$11,$81,start,MEMORY
name    fcs     /forth63/
        fcb     1               edition
start   cmpu    #0              only Level 2 puts the data at 0
        bne     level1
        pshs    d,x
        leax    image,pcr
        ldy     #IMAGE
        ldw     #imglen
        tfm     x+,y+
        puls    d,x
        jmp     IMAGE
level1  ldb     #$CF            E$MemFul: it cannot run here
        swi2
        fcb     $06
image   includebin "image.bin"
imglen  equ     *-image
        emod
eom     equ     *
        end
