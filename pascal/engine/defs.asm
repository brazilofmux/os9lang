* what prun.asm and reals.asm share: a file variable, the direct page
        include ../../engine/defs.asm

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

* ours, in the direct page, after what is shared
WR      rmb     1               a file is being opened for writing
ANY     rmb     1               a digit was read
TMPNO   rmb     1               the last temporary file's number
TNAME   rmb     8               its name
STB     rmb     2               the block in the window STORE, for blkget
STORE   equ     $FE             (no page has that number)
CATCH   rmb     1               signals do not end the program (see breaks)
SIGNO   rmb     1               the last one
CHILD   rmb     1               a program that runit started and that is still there
CHSIG   rmb     1               its signal: it pauses
SCALL   rmb     4               a system call: swi2, which, rts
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
FBLK    rmb     1               see fastmap: the block with our process descriptor
FOFF    rmb     2               and where in it the blocks we have are; 0: ask the system
        ifgt    .-$100
        error   the direct page is full
        endc
