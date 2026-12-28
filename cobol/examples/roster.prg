* Lists what the COBOL program roster has written. "xbase roster"
set talk off
set deleted on
use roster index roster, roster1
? "By number:"
list off member_no, member_nam, city, dues
set order to 2
? "By name, those who have not paid:"
list off member_nam, city, dues for paid <> "Y"
sum dues to all for paid <> "Y"
? "Together", all
use
