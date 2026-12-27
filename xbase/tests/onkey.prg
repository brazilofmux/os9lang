* ON KEY: what is there stays until it is read
n = 0
on key do handler
keyboard "abc"
? "one"
? "two"
? "three"
on key
keyboard "x"
? "no more", n
? inkey()
on key n = n + inkey()
keyboard "A"
? "four", n
on key ? "key", chr(inkey())
keyboard "xy"
? sub1()
on key
on key nonsense

procedure handler
n = n + 1
? "handler", n
? "it is not called again"
?? inkey()
do deeper
return
procedure deeper
? "deeper"
return
function sub1
? "in sub1"
return "back"
