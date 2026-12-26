* The first OS-9 module around the Forth image. SAVE makes the later ones.
IMAGE   equ     $0100
MEMORY  equ     $6000           data memory; more with the shell's #nnK
        mod     eom,name,$11,$81,stubgo,MEMORY
name    fcs     /forth63/
        fcb     1               edition
        include stub.asm
        fdb     IMGLEN,IMAGE
image   includebin ../build/image.bin
IMGLEN  equ     *-image
        fdb     0
        emod
eom     equ     *
        end
