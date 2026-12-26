* shared by prun and brun: leaving a frame; on to another page
unframe puls    x               our own return
        stx     <T0
        leas    ,u
        puls    u
        puls    a,x             the page and the place
        leas    2,s
        cmpa    <PAGE
        beq     unf1
        lbsr    setpage
unf1    ldy     <WBASE
        addr    x,y
        ldd     <T1
        leas    d,s
        jmp     [T0]
* on to a place in another page: a routine of several pages
gofar   lda     ,y+
        ldx     ,y
        lbsr    setpage
        ldy     <WBASE
        addr    x,y
        rts
o_far   std     <T1
        bsr     gofar
        ldd     <T1
nexte   NEXTE
