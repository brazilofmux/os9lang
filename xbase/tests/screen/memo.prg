* the text editor: a memo in EDIT and in BROWSE, MODIFY COMMAND
set talk off
create notes (name c 5, note m)
append blank
replace name with "one", note with "first text"
edit
browse
? note
modify file new
@ 12,0
type new.txt
wait
