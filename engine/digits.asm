* shared by prun and brun
* D, not negative, as digits ending at NUMEND: from X
digits  tfr     d,w
        ldx     #NUMEND
dg1     clrd
        divq    #10
        addb    #'0
        stb     ,-x
        tstw
        bne     dg1
        rts
