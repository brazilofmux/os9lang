' records: fields of all types, nested, in arrays, locals, parameters, copied, swapped
DEFINT I-K
CONST wide = 6
TYPE pt: x AS INTEGER: y AS SINGLE: END TYPE
TYPE all
  i AS INTEGER
  l AS LONG
  s AS SINGLE
  d AS DOUBLE
  t AS STRING * wide
  p AS pt
END TYPE
DIM SHARED g AS all, ga(2) AS all
DIM a AS all, b AS all, q(1 TO 3) AS pt, n
n = 4: DIM r(n) AS all
PRINT LEN(a); LEN(a.t); LEN(a.p); LEN(q(1)); LEN(a.d); LEN(n); a.i; a.l; a.s; a.d
a.i = 7: a.l = 100000: a.s = 1.5: a.d = 1 / 3: a.t = "hello world": a.p.x = 2.6: a.p.y = a.p.x / 4
show a
b = a: b.i = b.i + 1: b.p = q(1): b.t = "hi": show b: show a
SWAP a, b: show a: SWAP a.p, b.p: PRINT a.p.x; b.p.x
FOR i = 0 TO 4: r(i) = a: r(i).i = i * i: r(i).p.y = i / 8: r(i).l = r(i).l + i: NEXT
change r(2): change r(3): show r(2): show r(3): show r(4)
g = r(1): ga(1) = g: ga(2).p = ga(1).p: shared1: show ga(2)
incr r(1).i: incr a.i: incr a.p.x: incr q(2).x: PRINT r(1).i; a.i; a.p.x; q(2).x
twice r(1).t: twice a.t: PRINT r(1).t; "|"; a.t; "|"
FOR i = 1 TO 3: q(i).x = 10 - i: q(i).y = i / 2: NEXT
order q(): FOR i = 1 TO 3: PRINT q(i).x; q(i).y; : NEXT: PRINT
PRINT area(q(2)); area(q(3)) + area(q(1)) * 2; a.d * 3; a.s + a.l; a.l \ 7; -a.p.y
IF a.t = "hi" + SPACE$(4) AND a.t > "ha" THEN PRINT "same"; LEN(a.t + "x")
rec 3: rec 2
locals
READ a.i, a.s, a.d, a.l, a.t, q(2).y: show a: PRINT q(2).y
DATA 5, 6.5, 7.25, 80000, "read me now", 9.75
MID$(a.t, 2, 3) = "EAD": PRINT a.t; UCASE$(LEFT$(a.t, 4)); INSTR(a.t, "m"); ASC(a.t)
LSET a.t = "ab": PRINT a.t; "|": RSET a.t = "ab": PRINT a.t; "|": RSET a.t = "abcdefgh": PRINT a.t; "|"
v$ = "12345": LSET v$ = "x": PRINT v$; "|": RSET v$ = "yz": PRINT v$; "|"
ERASE r: PRINT UBOUND(q)
ERASE q: PRINT q(2).y
SELECT CASE a.i: CASE 5: PRINT "five": END SELECT
SUB show (z AS all)
  PRINT z.i; z.l; z.s; z.d; z.t; "|"; z.p.x; z.p.y
END SUB
SUB change (z AS all)
  z.i = -z.i: z.t = z.t + "??": z.t = "c" + z.t: z.p.x = z.p.x + 1: z.d = z.d + z.p.y
END SUB
SUB shared1
  ga(2).i = g.i + ga(1).l / 1000: ga(2).t = g.t: g.p.x = 77: ga(2).p.y = g.p.x / 2
END SUB
SUB incr (k AS INTEGER)
  k = k + 100
END SUB
SUB twice (s$)
  s$ = "<" + RTRIM$(s$) + ">": s$ = s$ + s$
END SUB
SUB order (z() AS pt)
  FOR i = LBOUND(z) TO UBOUND(z) - 1: FOR j = i + 1 TO UBOUND(z)
    IF z(j).x < z(i).x THEN SWAP z(i), z(j)
  NEXT j, i
END SUB
FUNCTION area (z AS pt)
  area = z.x * z.y
END FUNCTION
SUB rec (n)
  DIM m AS all, w(2) AS pt
  PRINT m.i; m.d; w(1).x;
  m.i = n: w(1).x = n * 2: m.p.x = n * 3: m.s = n / 2
  IF n > 1 THEN rec n - 1
  PRINT m.i; w(1).x; m.p.x; m.s
END SUB
SUB locals
  STATIC k AS pt
  DIM f AS STRING * 5, h(2) AS STRING * 3
  f = "abc": h(1) = f: h(2) = "zyxw": k.x = k.x + 1
  PRINT f; "|"; h(1); h(2); "|"; LEN(f + h(1)); k.x
  SWAP h(1), h(2): PRINT h(1); h(2): u$ = "long one": SWAP u$, f: PRINT u$; "|"; f; "|"
END SUB
