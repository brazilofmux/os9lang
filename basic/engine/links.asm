* the engine, for native code in a program: r_lib fills these jumps in. brun.asm has the
* same ones in the same order
rterr   jmp     >0
        ifdef   AUX             (the program's page comes back)
xrtend   jmp     >0
rtend   equ     ftend
        else
rtend   jmp     >0
        endc
        ifdef   AUX             (the program's page comes back)
xrtres   jmp     >0
rtres   equ     ftres
        else
rtres   jmp     >0
        endc
sload   jmp     >0
sstore  jmp     >0
sadd    jmp     >0
ssub    jmp     >0
smul    jmp     >0
        ifdef   AUX1
xsdiv    jmp     >0
        else
sdiv    jmp     >0
        endc
snorm   jmp     >0
sshiftj jmp     >0
i2fs    jmp     >0
f2int   jmp     >0
snew    jmp     >0
sgc     jmp     >0
sfree   jmp     >0
spop    jmp     >0
sresult jmp     >0
sasg    jmp     >0
setpage jmp     >0
oserr   jmp     >0
flush   jmp     >0
putc    jmp     >0
newline jmp     >0
putstr  jmp     >0
fmti    jmp     >0
        ifdef   AUX1
xfmtf    jmp     >0
        else
fmtf    jmp     >0
        endc
echo    jmp     >0
sround  jmp     >0
fileh   jmp     >0
ftend   jmp     >0
ftres   jmp     >0
ftasg   jmp     >0
mapcb   jmp     >0
clrcb   jmp     >0
libs2   jmp     >0
windows jmp     >0
sayby   jmp     >0
