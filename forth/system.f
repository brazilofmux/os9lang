\ Makes the whole system: the command "forth", and an empty file of blocks
INCLUDE core.f
INCLUDE save.f
INCLUDE overlay.f
1 TO #WINDOWS
INCLUDE ovsave.f
INCLUDE block.f
INCLUDE edit.f
CREATE-BLOCKS blocks
SAVE forth
BYE
