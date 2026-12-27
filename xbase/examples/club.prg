* The members of a club: a menu, a form, a list on paper. "xbase club"
set talk off
set safety off
if .not. file("members.dbf")
  do makeclub
endif
use members index members, cities
choice = 1
do while choice <> 0 .and. choice <> 6
  clear
  @ 1, 24 say "THE COLOR COMPUTER CLUB"
  @ 2, 10 to 11, 60 double
  @ 4, 15 prompt "Look for a member "
  @ 5, 15 prompt "A new member      "
  @ 6, 15 prompt "All of them       "
  @ 7, 15 prompt "What they owe     "
  @ 8, 15 prompt "A report          "
  @ 9, 15 prompt "Enough            "
  menu to choice
  do case
  case choice = 1
    do lookfor
  case choice = 2
    append blank
    replace since with date()
    do form1
    if name = " "
      delete
      pack
    endif
  case choice = 3
    browse noappend
  case choice = 4
    clear
    sum dues to all for .not. paid
    ? "Not paid yet:"
    ?
    list off name, city, dues for .not. paid
    ? "Together", all
    ?
    wait
  case choice = 5
    clear
    set order to 2
    report form members
    set order to 1
    wait
  endcase
enddo
clear
use

procedure lookfor
  clear
  who = space(16)
  @ 5, 10 say "Name, or how it begins" get who picture "@!"
  read
  if who = " "
    return
  endif
  seek upper(trim(who))
  if found()
    do form1
  else
    @ 7, 10 say "There is nobody with that name."
    wait
  endif

procedure form1
  clear
  @ 2, 10 say "Member" + str(recno(), 4)
  @ 4, 10 say "Name  " get name valid name <> " "
  @ 5, 10 say "City  " get city
  @ 6, 10 say "Since " get since
  @ 7, 10 say "Dues  " get dues picture "999.99" range 0, 100
  @ 8, 10 say "Paid  " get paid picture "Y"
  @ 9, 10 say "Notes " get notes picture "@S40"
  read

procedure makeclub
  create members (name C 16, city C 12, since D, dues N 6 2, paid L, notes C 60)
  do member with "Ada", "London", "12/10/85", 25, .t.
  do member with "Grace", "New York", "12/09/84", 25, .f.
  do member with "Konrad", "Berlin", "06/22/83", 12.5, .t.
  do member with "Charles", "London", "12/26/82", 25, .f.
  do member with "Hedy", "Vienna", "11/09/86", 12.5, .f.
  index on upper(name) to members
  index on city + upper(name) to cities
  use

procedure member
  parameters n, c, s, d, p
  append blank
  replace name with n, city with c, since with ctod(s), dues with d, paid with p
