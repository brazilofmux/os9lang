* shared by prun and brun: the layout of memory, OS-9's calls, the direct page's
* first part, macros
MEMORY  equ     $6000           data memory at least; more with #nnK
STKBIG  equ     $4000
MEMBIG  equ     $A000           (which leaves two windows)
MAXWIN  equ     4
PGSIZE  equ     7680            a block can be mapped at $E000, and $FE00 is
*                               not the program's
TAB     equ     $0100           the jump table
OUTBUF  equ     $0200           what standard output has waiting
INBUF   equ     $0300
WORK    equ     $0400           the file's header, then lines for errors
        ifdef   BASIC
DATA0   equ     $0580           the program's data
HLEN    equ     26              the file's header
        else
DATA0   equ     $0500           the program's data
HLEN    equ     22              the file's header
        endc
PARMS   equ     $0480           the command line
HDR     equ     7               a frame's header

* (OS-9 allows a process 16 paths)

F$Fork  equ     $03
F$Wait  equ     $04
F$Exit  equ     $06
F$Mem   equ     $07
F$Icpt  equ     $09
F$Send  equ     $08
F$Sleep equ     $0A
F$ID    equ     $0C
F$AllRAM equ    $39
F$MapBlk equ    $4F
F$ClrBlk equ    $50
F$DelRAM equ    $51
I$Create equ    $83
I$Open  equ     $84
I$Delete equ    $87
I$Seek  equ     $88
I$Read  equ     $89
I$Write equ     $8A
I$ReadLn equ    $8B
I$WritLn equ    $8C
I$GetStt equ    $8D
I$SetStt equ    $8E
I$Close equ     $8F

* ours, in the direct page
        org     0
WBASE   rmb     2               where the current page of code is mapped
RBASE   rmb     2               3 less that: added to Y in a call, it gives
*                               the place after the call
        ifdef   CC
PAGE4   rmb     1               its number, for programs made with C 0.4: their gfx.asm looks here
PAGE    equ     $3D             and for all else: PGW's first byte
        else
PAGE    rmb     1               its number
        endc
HLIM    rmb     2               the stack must stay above
HTOP    rmb     2               the heap's end
FREEL   rmb     2               its free blocks, by address
T0      rmb     2
T1      rmb     2
T2      rmb     2
IPSAV   rmb     2               Y, while a run-time routine works
CODE    rmb     2               the first block of code
PAGES   rmb     1               and how many
NWIN    rmb     1
VICT    rmb     1
WINS    rmb     3*MAXWIN        each window: its page ($FF: none), its address
STOP    rmb     2               the top of memory
OUTF    rmb     2               the file output
FID     rmb     2               a write's file, string, length, width
WSTR    rmb     2
WLEN    rmb     2
WWID    rmb     2
NEG     rmb     1
NUM     rmb     8
NUMEND  equ     .
LFOUND  rmb     2
HAVE    rmb     1               the blocks are ours
ERRNO   rmb     1
NEXT    macro
        ldf     ,y+
        jmp     [,w]
        endm
NEXTE   macro
        lde     #TAB/256
        ldf     ,y+
        jmp     [,w]
        endm
SYS     macro
        swi2
        fcb     \1
        endm

