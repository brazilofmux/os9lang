* about what c2n makes of it, without 6309 instructions
F$Exit equ 6
FL equ $0600
 mod size,name,$11,$81,start,$3000
name fcs /nat/
 fcb 1
start ldu #$2FE0
 lds #$2FC0
 ldd #1
 std -10,u
L6 ldd #0
 std -8,u
 std -2,u
L10 ldx -2,u
 ldb #1
 stb FL,x
 ldd -2,u
 addd #1
 std -2,u
 cmpd #8190
 ble L10
 ldd #0
 std -2,u
L14 ldx -2,u
 ldb FL,x
 beq L18
 ldd -2,u
 addd -2,u
 addd #3
 std -6,u
 ldd -2,u
 addd -6,u
 std -4,u
 cmpd #8190
 bgt L20
L19 ldx -4,u
 clrb
 stb FL,x
 ldd -4,u
 addd -6,u
 std -4,u
 cmpd #8190
 ble L19
L20 ldd -8,u
 addd #1
 std -8,u
L18 ldd -2,u
 addd #1
 std -2,u
 cmpd #8190
 ble L14
 ldd -10,u
 addd #1
 std -10,u
 cmpd #10
 ble L6
 ldb #0
 ldx -8,u
 cmpx #1899
 beq e1
 ldb #1
e1 swi2
 fcb F$Exit
 emod
size equ *
 end
