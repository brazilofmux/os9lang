* What few programs need: PRINT USING. Native code in a page of the program's that is there
* only while one of its routines runs, as files.asm's is; they too end with ftend or ftres,
* and U stays the frame
BASIC   equ     1
        include defs.asm
        include bdefs.asm
        pragma  autobranchlength
        org     0
        include links.asm
        include extra.inc

        include using.asm
        end
