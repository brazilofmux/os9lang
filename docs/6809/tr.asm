* V=0: 6309, a byte; V=1: 6809, a byte; V=2: 6809, an address
F$Exit equ 6
F$Icpt equ 9
FL     equ $0600
T      equ $10
P      equ $12
VEC    equ $0100
 mod size,name,$11,$81,start,$3000
name fcs /tr/
 fcb 1
OP macro
 ifeq V-2
 fdb VEC+3*\1
 else
 fcb 2*\1
 endc
 endm
NEXT macro
 ifeq V
 ldf ,y+
 jmp [,w]
 endc
 ifeq V-1
 ldx ,y+
 stx <P+1
 ldx <P
 jmp [,x]
 endc
 ifeq V-2
 jmp [,y++]
 endc
 endm
* b = the operand's byte, D kept in T; x = the local's address
LOC macro
 ifeq V
 ldf ,y+
 leax f,u
 else
 std <T
 ldb ,y+
 leax b,u
 ldd <T
 endc
 endm
tab
 fdb o_con-tab,o_ldl-tab,o_stl-tab,o_adp-tab,o_sac-tab,o_inl-tab,o_jlei-tab,o_ldc-tab,o_jf-tab,o_addp-tab,o_adi-tab,o_addl-tab,o_jgti-tab,o_end-tab
NT equ (*-tab)/2
con equ 0
ldl equ 1
stl equ 2
adp equ 3
sac equ 4
inl equ 5
jlei equ 6
ldc equ 7
jf equ 8
addp equ 9
adi equ 10
addl equ 11
jgti equ 12
endd equ 13
start
 ldx #VEC
 leay tab,pcr
 lda #NT
 pshs a
s1 ldd ,y++
 leau tab,pcr
 leau d,u
 ifeq V-2
 lda #$7e
 sta ,x+
 endc
 stu ,x++
 dec ,s
 bne s1
 puls a
 lda #VEC/256
 sta <P
 lds #$2FF0
 ldu #$2FE0
 lds #$2FC0
 ifeq V
 lde #VEC/256
 endc
 leay code,pcr
 NEXT
o_con pshs d
 ldd ,y++
 NEXT
o_ldl pshs d
 ifeq V
 ldf ,y+
 ldd f,u
 else
 ldb ,y+
 ldd b,u
 endc
 NEXT
o_stl
 ifeq V
 ldf ,y+
 std f,u
 else
 LOC
 std ,x
 endc
 puls d
 NEXT
o_adp addd ,y++
 NEXT
o_adi addd ,y++
 NEXT
o_sac tfr d,x
 puls d
 stb ,x
 puls d
 NEXT
o_inl LOC
 inc 1,x
 bne i1
 inc ,x
i1 NEXT
o_jlei cmpd ,y++
 bgt iskip
 ldb ,y
 beq iskip
 leay b,y
 puls d
 NEXT
iskip leay 1,y
 puls d
 NEXT
o_jgti cmpd ,y++
 ble iskip
 ldb ,y
 beq iskip
 leay b,y
 puls d
 NEXT
o_ldc tfr d,x
 ldb ,x
 sex
 NEXT
o_jf
 ifeq V
 tstd
 else
 std <T
 endc
 beq jgo
 leay 1,y
 puls d
 NEXT
jgo ldb ,y
 leay b,y
 puls d
 NEXT
o_addp addd ,s++
 NEXT
o_addl
 ifeq V
 ldf ,y+
 addd f,u
 else
 LOC
 addd ,x
 endc
 NEXT
o_end ldd -10,u
 addd #1
 std -10,u
 cmpd #10
 bgt e0
 leay L6,pcr
 NEXT
e0 equ *
 ldb #0
 ldx -8,u
 cmpx #1899
 beq e1
 ldb #1
e1 swi2
 fcb F$Exit
J macro
 fcb \1-*
 endm
code
 OP con
 fdb 1
 OP stl
 fcb -10
L6 OP con
 fdb 0
 OP stl
 fcb -8
 OP con
 fdb 0
 OP stl
 fcb -2
L10 OP con
 fdb 1
 OP ldl
 fcb -2
 OP adp
 fdb FL
 OP sac
 OP inl
 fcb -2
 OP ldl
 fcb -2
 OP jlei
 fdb 8190
 J L10
 OP con
 fdb 0
 OP stl
 fcb -2
L14 OP ldl
 fcb -2
 OP adp
 fdb FL
 OP ldc
 OP jf
 J L18
 OP ldl
 fcb -2
 OP ldl
 fcb -2
 OP addp
 OP adi
 fdb 3
 OP stl
 fcb -6
 OP ldl
 fcb -2
 OP addl
 fcb -6
 OP stl
 fcb -4
 OP ldl
 fcb -4
 OP jgti
 fdb 8190
 J L20
L19 OP con
 fdb 0
 OP ldl
 fcb -4
 OP adp
 fdb FL
 OP sac
 OP ldl
 fcb -4
 OP addl
 fcb -6
 OP stl
 fcb -4
 OP ldl
 fcb -4
 OP jlei
 fdb 8190
 J L19
L20 OP inl
 fcb -8
L18 OP inl
 fcb -2
 OP ldl
 fcb -2
 OP jlei
 fdb 8190
 J L14
 OP endd
codeend equ *
 emod
size equ *
 end
