* part of single.asm, and with sdiv.asm
* exponents in a long expression: far too large stays so, far too small is 0
srange  cmpd    #$5F00
        blo     sr9
        tsta
        bmi     sr0
        ldd     #$5F00
sr9     rts                     (it is not 0)
sr0     clrd
        rts
