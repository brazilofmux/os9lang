* memos: shown, changed, copied, as files
use mm
list
set memowidth to 30
list name, note, len(note) for recno() < 3
go 2
? "x", note, "y"
replace note with "one line" + chr(13) + chr(10) + "and two"
? note
replace note with note + "!"
? len(note), mlcount(note, 20), "[" + memoline(note, 5, 2) + "]", "two" $ note, at("and", note)
x = note
? x = note, type("note"), empty(note)
append blank
? empty(note), len(note), "[", note, "]"
replace name with "new", note with x
copy memo note to m1
append memo note from m1
append memo note from m1
? len(note), left(note, 8), substr(note, 37, 8)
type m1.txt
copy to other for len(note) < 60
use other
list name, len(note), left(note, 8)
use mm
zap
append from other
list name, len(note)
go 1
on error ? message()
use nomemo
copy file mm.dbf to nomemo.dbf
use nomemo
on error
use
