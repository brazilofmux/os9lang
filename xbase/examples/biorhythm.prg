* three curves from the day you were born. "xbase biorhythm"
set talk off
set century on
clear
born = ctod("  /  /    ")
@ 3, 5 say "When were you born? (month/day/year)" get born valid born < date() .and. .not. empty(born)
read
if empty(born)
  return
endif
clear
? "P: body 23 days   E: feelings 28 days   I: mind 33 days"
?
for d = date() - 5 to date() + 12
  s = space(61)
  s = stuff(s, 31, 1, ":")
  s = stuff(s, place(d - born, 23), 1, "P")
  s = stuff(s, place(d - born, 28), 1, "E")
  s = stuff(s, place(d - born, 33), 1, "I")
  ? d, s, iif(d = date(), "<", "")
next
?

* a sine without SIN(): 1 to 61
function place
  parameters days, period
  private x
  x = mod(days, period) / period * 2
  if x < 1
    x = 4 * x * (1 - x)
  else
    x = -4 * (x - 1) * (2 - x)
  endif
  return int(31.5 + 30 * x)
