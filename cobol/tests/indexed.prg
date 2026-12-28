set talk off
use indexed index indexed, indexed1, indexed2, indexed3
list structure
list off member_id, rate, points, thousands, joined, sales1, sales2, sales3, code_n, filler, edited
set order to 2
list off member_id, member_las, member_la2, balance
set order to 3
seek -1234.56
? found(), member_id, balance
list off balance, joined
