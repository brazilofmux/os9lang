* CLOSE ALL ends SET PROCEDURE, too; and the sign of a number with X needs no place
set procedure to lib
close databases
? "still there"
set alternate to xx
close all
on error ? message()
set alternate on
? "not in a file"
set alternate off
? file("xx.txt")
erase xx.txt
? transform(-1234, "@X 9999"), transform(-9.5, "@X 9.9"), transform(-12345, "@X 9999"), transform(-1234.5, "@CX 9,999.9"), transform(-1234, "@( 9999")
