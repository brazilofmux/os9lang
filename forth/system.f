\ Makes the whole system: the command "forth", and an empty file of blocks
INCLUDE core.f
INCLUDE save.f
INCLUDE overlay.f
INCLUDE ovsave.f
INCLUDE block.f
INCLUDE edit.f
CREATE-BLOCKS blocks
SAVE forth
BYE
