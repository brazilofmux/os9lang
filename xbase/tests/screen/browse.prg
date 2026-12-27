* BROWSE FIELDS, SUSPEND at a screen
set talk off
create m (name c 10, age n 3, city c 12, ok l)
append blank
replace name with "Ada", age with 36, city with "London", ok with .t.
append blank
replace name with "Bob", age with 41, city with "Paris"
goto top
browse fields city, age
v = 1
suspend
? "on", v
wait
