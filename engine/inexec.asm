* shared by prun and brun
* the name X, for reading: @ before it says that it is in the execution directory
inexec  lda     #1
        ldb     ,x
        cmpb    #'@
        bne     ix9
        leax    1,x
        lda     #5
ix9     rts
