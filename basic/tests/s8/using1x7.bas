DIM SHARED x, d#, i%, l&, s$, u$
x = 215 / 8: d# = 8743 / 7: i% = 451: l& = 3488060: s$ = "some text"
ON ERROR GOTO h
OPEN "us1x7" FOR OUTPUT AS #1
PRINT #1, "x"; USING " ########-* ######.#####$\\."; l&;l&,SPC(0);g$(3);6922059E-6,TAB(64);4E-4;-262727E0
PRINT #1, USING ", !_&x+#######.+\ **#######.##+_&x"; "hello there";TAB(30),7D-7;0#;s$;0!;8646287E0
PRINT "x"; USING "%&abc "; s$;TAB(27);"hello there"
PRINT #1, USING "abc ##.##_"; 100000,99;d#
PRINT "x"; USING "$$#####^^^ !\ +###.#####* +$$######### = "; 99;"a";-7032285E4;SPC(2);1709E-2,7347E-4,"a"
PRINT #1, USING " \\, "; "a";MID$(s$, 2),MID$(s$, 2);g$(3);"";"";
u$ = "\ +**$######\ \       \**#,.##+_&x+**######,###.#### = ": PRINT USING u$; d# / 7
PRINT USING ".+##,###.######_&x$$########.## = & = #-."; 47890167D-73;97079D62
PRINT USING "\\."; g$(3),"";"";MID$(s$, 2),s$ + "z";
PRINT #1, USING "\ \    \_$$#########.#-%#######.^^^ = "; g$(3),0
PRINT #1, "x"; USING "_##.####^^^^\\\ "; 84717506478D-4;
PRINT USING "abc \      \_#.##^^^%######.######-"; MID$(s$, 2);8E3
PRINT #1, "x"; USING "_!_"; g$(3);"a";s$ + "z";g$(3);MID$(s$, 2);MID$(s$, 2)
u$ = " = **###.###_&x": PRINT USING u$; -9E1,2147483647;-297315E-2;-218806D4,-5724231570D3
u$ = ", +########-%+**#+%": PRINT #1, USING u$; 2027409E-3,620751683385D-2;
PRINT #1, USING "abc $$#,###.######\       \abc "; "a";"",-493E2,g$(3);31355394360D2;"hello there"
inner 2.5
CLOSE
OPEN "us1x7" FOR INPUT AS #1
WHILE NOT EOF(1): LINE INPUT #1, a$: PRINT "["; a$; "]": WEND
CLOSE : KILL "us1x7"
END
h: PRINT "<"; ERR; ">": RESUME NEXT
SUB inner (y)
z$ = "##.#!": q# = y / 3
PRINT USING "_#+#+######### = "; 0;-683597953678D0;999999.5;5D-16
PRINT 1, USING "#########.#####-_&x"; -685E-3,80959D0,f(x),123456789;-99999999;
PRINT USING " = +#######,###.##-&$$########,###.######-* "; x,s$ + "z";-83686E1;-32768,"a",10
PRINT USING "**$######### = &, \\%**$#,####$"; 2147483647;"hello there";"hello there";d#;0!,MID$(s$, 2)
PRINT USING z$; y; "abc"; q#; "d"
END SUB
FUNCTION f (y)
f = y * 2 + VAL(g$(2))
END FUNCTION
FUNCTION g$ (y)
g$ = STR$(y) + s$
END FUNCTION
