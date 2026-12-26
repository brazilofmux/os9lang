' RANDOM and BINARY with all types, LONG and SINGLE places, elements, records, fields in arrays
TYPE pt
  x AS SINGLE
  y AS DOUBLE
END TYPE
TYPE rec
  n AS INTEGER
  nm AS STRING * 7
  p AS pt
  l AS LONG
END TYPE
DIM r AS rec, a(5) AS rec, i%(4), s$(3), f AS STRING * 5
PRINT LEN(r)
OPEN "db" FOR RANDOM AS #1 LEN = LEN(r)
FOR i = 1 TO 5
  r.n = i: r.nm = "name" + STR$(i): r.p.x = i / 4: r.p.y = i / 3: r.l = i * 100000
  PUT #1, 6 - i, r
NEXT
PRINT LOF(1) \ LEN(r); LOC(1); SEEK(1)
FOR i = 1 TO 5: GET #1, i, a(i): NEXT
FOR i = 5 TO 1 STEP -2: PRINT a(i).n; a(i).nm; a(i).p.x; a(i).p.y; a(i).l: NEXT
k& = 3: GET #1, k&, r: PRINT r.n; : k# = 4: GET #1, k#, r: PRINT r.n; : GET #1, 1.5, r: PRINT r.n; : GET #1, 2.5, r: PRINT r.n
GET #1, 9, r: PRINT r.n; LEN(RTRIM$(r.nm)); r.l; EOF(1)
PUT #1, 4000, a(1): PRINT LOF(1): GET #1, 4000, r: PRINT r.nm; SEEK(1)
CLOSE
KILL "db"
OPEN "bin" FOR BINARY AS #2
FOR i = 1 TO 4: i%(i) = i * 1111: PUT #2, , i%(i): NEXT
s$(1) = "hello": s$(2) = "": s$(3) = "there": FOR i = 1 TO 3: PUT #2, , s$(i): NEXT
f = "abc": PUT #2, 30, f: PRINT LOF(2); LOC(2); SEEK(2)
FOR i = 4 TO 1 STEP -1: GET #2, i * 2 - 1, i%(5 - i): NEXT: PRINT i%(1); i%(2); i%(3); i%(4)
t$ = SPACE$(10): GET #2, 9, t$: PRINT t$: GET #2, , t$: PRINT LEN(t$)
GET #2, 30, f: PRINT f; "|"; EOF(2): PRINT INPUT$(4, 2); EOF(2)
CLOSE #2
d# = 1 / 3: x = 2.5: l& = -7
OPEN "bin" FOR BINARY AS #2: PUT #2, 1, d#: PUT #2, , x: PUT #2, , l&: d# = 0: x = 0: l& = 0
GET #2, 1, d#: GET #2, , x: GET #2, , l&: PRINT d#; x; l&: CLOSE: KILL "bin"
' FIELD: arrays, the same variable again, what is left after CLOSE
OPEN "R", 3, "fld", 20
FIELD 3, 5 AS s$(1), 10 AS s$(2), 5 AS q$
FOR i = 1 TO 3: LSET s$(1) = STR$(i): RSET s$(2) = "row" + STR$(i): LSET q$ = MKS$(i / 8): PUT 3, i: NEXT
FOR i = 3 TO 1 STEP -1: GET 3, i: z$ = s$(2): PRINT s$(1); "|"; z$; "|"; CVS(q$): NEXT
SWAP s$(1), z$: PRINT z$; "|"; s$(1); "|"
FIELD #3, 20 AS w$: PRINT w$ = SPACE$(0); LEN(w$); LEFT$(w$, 5)
s$(2) = "own": GET #3, 2: PRINT s$(2); LEFT$(w$, 2)
CLOSE: PRINT LEN(w$); LEN(q$); s$(2); "|"; z$; "|": KILL "fld"
PRINT CVI(MKI$(-5)); CVL(MKL$(123456)); CVD(MKD$(1.25)); LEN(MKI$(1) + MKL$(1) + MKS$(1) + MKD$(1))
