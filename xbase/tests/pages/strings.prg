* characters, and values as text
? "val", val("12"), val("  12.5 "), val("-3.25x"), val("abc"), val("1.2.3"), val("- 5"), val("+7"), val(".5"), val("5."), val("1e3"), val("12345678901.25"), val("")
? "cmp", "abc"="ab", "ab"="abc", "abc">"ab", "ab"<"abc", "abc">="ab", "abc"<="ab", "abc"<>"ab", "abc"#"ab", "abc"!="ab", "a"<"b", ""<"a", "a">""
set exact on
? "exa", "abc"="ab", "ab "="ab", "ab"="ab ", "ab "<="ab", "ab ">"ab", "ab "=="ab", ""="", " "="", "ab "<>"ab"
set exact off
? "log", .t. .and. .f., .t. .or. .f., .not. .t., !.t., .t.=.t., .t.>.f., .y., .n., .f.<.t.
? "in ", "b" $ "abc", "" $ "abc", "abcd" $ "abc"
? "sub", "["+substr("abcdef",3)+"]", "["+substr("abcdef",3,2)+"]", "["+substr("abcdef",0,2)+"]", "["+substr("abcdef",-2)+"]", "["+substr("abcdef",9)+"]", "["+substr("abcdef",2,-1)+"]", "["+left("abc",0)+"]", "["+left("abc",9)+"]", "["+left("abc",-1)+"]", "["+right("abc",2)+"]", "["+right("abc",9)+"]", "["+right("abc",-1)+"]"
? "at ", at("c","abc"), at("x","abc"), at("","abc"), rat("a","banana"), at("abcd","abc")
? "stu", "["+stuff("abcdef",2,3,"XY")+"]", "["+stuff("abc",9,1,"X")+"]", "["+stuff("abc",0,1,"X")+"]", "["+stuff("abc",1,0,"X")+"]", "["+stuff("abc",2,9,"")+"]"
? "trm", "["+trim("ab  ")+"]", "["+rtrim(" ab  ")+"]", "["+ltrim("  ab ")+"]", "["+alltrim("  a b ")+"]", "["+trim("   ")+"]", len(""), len("abc")
? "rep", "["+replicate("ab",3)+"]", "["+replicate("ab",0)+"]", "["+replicate("ab",-1)+"]", "["+space(3)+"]", "["+space(0)+"]"
? "cas", upper("aBc1"), lower("ABc1"), isalpha("a1"), isalpha("1a"), isalpha(""), islower("a"), isupper("A"), isdigit("1"), isupper("a")
? "asc", asc("A"), asc(""), asc("abc"), len(chr(0)), chr(65), chr(321)
? "pad", "["+padl("ab",5)+"]", "["+padr("ab",5,"*")+"]", "["+padc("ab",5)+"]", "["+padc("abcdef",3)+"]", "["+padl("abcdef",3)+"]", "["+padl(12,5)+"]", "["+padr(1.5,6)+"]"
? "emp", empty(""), empty("  "), empty(0), empty(0.1), empty(.f.), empty(ctod("")), empty("a")
? "cat", "["+("ab  "+"c")+"]", "["+("ab  "-"c")+"]", "["+("ab  "-" c ")+"]"
? "strt", strtran("banana","an","X"), strtran("banana","an"), strtran("banana","an","X",2), strtran("banana","an","X",1,1), strtran("abc","","X")
? "strz", strzero(5,3), strzero(-5,4), strzero(1.5,6,2), strzero(12)
? "iif", iif(.t.,1,2), iif(.f.,"a","b"), if(1>2,"x","y")
? "typ", type("5"), type("'a'"), type(".t."), type("ctod('')"), type("nosuch"), type("5+"), type("1+'a'")
