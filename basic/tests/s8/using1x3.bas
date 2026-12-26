DIM SHARED x, d#, i%, l&, s$, u$
x = -753 / 8: d# = 353 / 7: i% = 399: l& = 6093110: s$ = "some text"
ON ERROR GOTO h
OPEN "us1x3" FOR OUTPUT AS #1
u$ = "abc +**#######^^^+!$": PRINT #1, USING u$; -235E-1;"hello there";SPC(5);
PRINT "x"; USING "_#$$###.#+\ $$###.##^^^-"; -35379E-6;.5
PRINT USING "######+"; 42615468882067D2;10;TAB(7)
u$ = "abc **$#.####-, ########.###^^^^^, #######.#####$": PRINT USING u$; 123456789;99440E-9;"a";-206129423D-6;-56E4,20132494934D-41
PRINT USING " \\_#"; MID$(s$, 2),"hello there";"hello there",s$;
PRINT #1, USING "$\\_#"; s$;MID$(s$, 2);s$,"a";g$(3),""
u$ = " **$#.^^^ = -_&x########": PRINT USING u$; -3839331745D-6;-16878432064844D-11;123456789
PRINT #1, "x"; USING "\ $$#,###++**$, $$########.########,###.#####+ = "; -17E-9;
PRINT #1, USING "_#$$#,#######.### "; x,2D-16;-186046D-4;32767
u$ = "%$$#####,###.####%\     \abc #######,###* ": PRINT USING u$; -6E-2;MID$(s$, 2),10,789261E-5,3773556831D-7;-83205472188D-14
PRINT #1, USING "\ \\.**$#####.####+, \\$\\"; s$ + "z"
PRINT USING "$!_&, $$.##."; "hello there";"";32767
PRINT "x"; USING "_\   \ = **$####^^^^* !"; g$(3);
u$ = " = +##^^^* ##+abc ": PRINT #1, USING u$; l&;9237115924440D-3,7974E2;-98D-1,7659624E-5;
PRINT #1, USING "%#,#.####^^^^abc "; -3999834D-15;.5
PRINT 1, USING " #,###._#**$#,#####.###+ = "; -8674305D-2;7216D-10
u$ = "* ###^^^^^-, \\_**$#####^^^^$$_&x": PRINT 1, USING u$; -906158668903D4
PRINT 1, USING " = \   \abc **######^^^^-$\\"; s$;9.995,"hello there";MID$(s$, 2),TAB(54)
PRINT USING "%**###.^^^^^_&x"; -32768;-9445337439D1;-32768;29978E-1,10,.00005
u$ = "abc +**$####.#_&x**#,######-.$$#########* ": PRINT #1, USING u$; 10;1,-97E-8,526246410938825D-7
PRINT #1, USING " +**####.##\ +###_#& = +######+abc "; g$(3),-44D4,MID$(s$, 2);SPC(5)
PRINT #1, 1, USING ", **###.$\     \+#,#####.#####_"; x / 3;s$ + "z";5508D-5;TAB(21)
PRINT #1, 1, USING "$**##.####_#**#######,###.#-."; d# / 7,-417089835330368D-3;71884108461D-13
PRINT USING "* **###### +**##- "; 123456789;-32768;-32768;59601149066D-15;123456789;-60E-9
PRINT 1, USING "* **$.###_#\\abc +**$######.#^^^-#########-abc "; 438611D-10;"",49481383474257D-9;
u$ = "#######,###-&": PRINT USING u$; 10;"a";-86341455463591D-16,"hello there",TAB(66);-2695018E-5;
PRINT USING ".&* "; "";"hello there";"hello there";"a"
PRINT #1, USING "* !+#^^^^+#####, "; s$ + "z";349813D19;7E-9
PRINT "x"; USING "_#**$###.## **#_&x+#######."; 9;-6D-16;5458989D-8,-32E2,0!;840796009848D4
PRINT #1, USING "+$&\ "; MID$(s$, 2);"a"
inner 2.5
CLOSE
OPEN "us1x3" FOR INPUT AS #1
WHILE NOT EOF(1): LINE INPUT #1, a$: PRINT "["; a$; "]": WEND
CLOSE : KILL "us1x3"
END
h: PRINT "<"; ERR; ">": RESUME NEXT
SUB inner (y)
z$ = "##.#!": q# = y / 3
PRINT USING "abc ######+#,###_$$#####+* "; i%,100000;
PRINT USING " $$##.##%"; 10,2322109D-12,2147483647;544E-9;x * d#
PRINT 1, USING "%&* **$#########.#####+_#**$########.#_#"; s$;-188942024D3;8386E-3,"hello there";5954384642D-5;-498808E0
PRINT USING "%\     \"; s$,"hello there","";s$
PRINT USING z$; y; "abc"; q#; "d"
END SUB
FUNCTION f (y)
f = y * 2 + VAL(g$(2))
END FUNCTION
FUNCTION g$ (y)
g$ = STR$(y) + s$
END FUNCTION
