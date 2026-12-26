* what prun.asm and reals.asm share: OS-9's calls, a file variable, the direct
* page, macros
MEMORY  equ     $6000           data memory at least; more with #nnK
STKMIN  equ     $1000           what must be left for the stack and the heap
STKBIG  equ     $4000
MEMBIG  equ     $A000           (which leaves two windows)
MAXWIN  equ     4
PGSIZE  equ     7680            a block can be mapped at $E000, and $FE00 is
*                               not the program's
TAB     equ     $0100           the jump table
OUTBUF  equ     $0200           what standard output has waiting
INBUF   equ     $0300
WORK    equ     $0400           the file's header, then lines for errors
DATA0   equ     $0500           the program's data
PARMS   equ     $0480           the command line
HDR     equ     7               a frame's header

* (OS-9 allows a process 16 paths)

F$Exit  equ     $06
F$Mem   equ     $07
F$Icpt  equ     $09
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

* a file variable: 22 bytes, then its element. All 0: never opened
f.path  equ     0
f.mode  equ     1               0 closed, 1 for reading, 2 for writing
f.flag  equ     2
f.state equ     3               reading: 0 f^ not read yet, 1 there, 2 the end
f.buf   equ     4
f.cnt   equ     6               what waits in the buffer
f.size  equ     8               of an element
f.ptr   equ     10              reading: the next in the buffer
f.eoln  equ     12              text, reading: f^ stands for a line's end
f.last  equ     13              the last one read was a line's end, or none
*                               was; writing: f^ has a value for put
f.arg   equ     14              the parameter naming it, $FF f.name, 0 none
f.tmp   equ     15              a temporary file's number
f.name  equ     16
f.next  equ     20              the next open file
f.elt   equ     22
* f.flag:
FLINE   equ     1               not a disk file: a line at a time
FSTD    equ     2               input or output
FOPEN   equ     4
FTEMP   equ     8               temporary. It is on the disk, and must be deleted,
*                               once a buffer is full; its path is 0 until then
FTEXT   equ     16
FTTY    equ     32              a terminal
FEND    equ     64              no more to read

* ours, in the direct page
        org     0
WBASE   rmb     2               where the current page of code is mapped
RBASE   rmb     2               3 less that: added to Y in a call, it gives
*                               the place after the call
PAGE    rmb     1               its number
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
WR      rmb     1               a file is being opened for writing
ANY     rmb     1               a digit was read
TMPNO   rmb     1               the last temporary file's number
TNAME   rmb     8               its name
OPENL   rmb     2               the open files, each with a link to the next
* two reals at work: 53 bits, 16 more, the exponent and the sign
XM      rmb     13
YM      rmb     13
w.e     equ     10
w.s     equ     12
XE      equ     XM+w.e
XS      equ     XM+w.s
YE      equ     YM+w.e
YS      equ     YM+w.s
PR      rmb     16              a product
CY      rmb     2
AW      rmb     2
MW      rmb     2
CNT     rmb     1
RERR    rmb     1               the error if a real does not fit
* a decimal number: 0.DIGITS times 10 to the DPT
DB      rmb     2               where they are, a byte each
DN      rmb     2               how many
DPT     rmb     2
STICKY  rmb     1               some that are not 0 were dropped
IX      rmb     2
FD      rmb     2               fraction digits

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

