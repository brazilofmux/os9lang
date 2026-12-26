' arrays: a procedure's own, by use, with bounds from a parameter, STATIC; sorted
DEFINT A-Z
DIM a(20), w$(1 TO 6)
FOR i = 0 TO 20: a(i) = (i * 791) MOD 101: NEXT
qsort a(), 0, 20
FOR i = 0 TO 20: PRINT a(i); : NEXT: PRINT
FOR i = 1 TO 6: READ w$(i): NEXT
ssort w$(): FOR i = 1 TO 6: PRINT w$(i); " "; : NEXT: PRINT
DATA pear, fig, apple, kiwi, date, lime
own 3: own 5: byuse: byuse: keep: keep: keep
deep 4
t$ = "": FOR i = 1 TO 200: t$ = many$(i): NEXT: PRINT LEN(t$)
wipe a(): PRINT a(3); a(20)
wipes w$(): PRINT w$(1); "."; w$(6); "."
IF 0 THEN PRINT first(a())
b$(3) = "used": first2 b$()
SUB qsort (v(), l, h)
  i = l: j = h: m = v((l + h) \ 2)
  DO
    WHILE v(i) < m: i = i + 1: WEND
    WHILE v(j) > m: j = j - 1: WEND
    IF i <= j THEN SWAP v(i), v(j): i = i + 1: j = j - 1
  LOOP WHILE i <= j
  IF l < j THEN qsort v(), l, j
  IF i < h THEN qsort v(), i, h
END SUB
SUB ssort (s$())
  FOR i = LBOUND(s$) TO UBOUND(s$) - 1
    FOR j = i + 1 TO UBOUND(s$): order s$(i), s$(j): NEXT
  NEXT
END SUB
SUB order (p$, q$)
  IF q$ < p$ THEN t$ = p$: p$ = q$: q$ = t$
END SUB
SUB own (n)
  DIM a(n), b$(n), c(2, n)
  FOR i = 0 TO n: PRINT a(i); LEN(b$(i)); : a(i) = i: b$(i) = STRING$(i, "b"): c(2, i) = i: NEXT
  PRINT a(n); b$(n); c(2, n); UBOUND(c, 2)
END SUB
SUB byuse
  x(3) = x(3) + 1: y$(2) = y$(2) + "z": PRINT x(3); y$(2)
END SUB
SUB keep
  STATIC k() AS INTEGER, s$(): DIM k(4) AS INTEGER
  k(2) = k(2) + 2: s$(1) = s$(1) + "s": PRINT k(2); s$(1);
  IF k(2) = 6 THEN PRINT
END SUB
SUB deep (n)
  DIM q$(n), r(1 TO n)
  q$(n) = STRING$(n, "q"): r(n) = n
  IF n > 1 THEN deep n - 1
  PRINT q$(n); r(n);
  IF n = 4 THEN PRINT
END SUB
FUNCTION many$ (n)
  DIM z$(10)
  FOR i = 0 TO 10: z$(i) = STRING$(n, 65 + i): NEXT
  many$ = z$(3) + z$(4)
END FUNCTION
SUB wipe (v())
  ERASE v
END SUB
SUB wipes (v$())
  PRINT v$(1); : ERASE v$
END SUB
FUNCTION first (v())
  first = v(0)
END FUNCTION
SUB first2 (v$())
  PRINT v$(3); UBOUND(v$)
END SUB
