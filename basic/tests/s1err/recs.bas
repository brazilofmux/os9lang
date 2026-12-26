TYPE a: x AS INTEGER: s AS STRING: END TYPE
TYPE b: x AS INTEGER: x AS LONG: END TYPE
TYPE c: x AS INTEGER: y AS c: END TYPE
TYPE d: x AS nosuch: END TYPE
TYPE p: x AS INTEGER: t AS STRING * 4: END TYPE
TYPE q: x AS INTEGER: END TYPE
DIM r AS p, s AS q, t(2) AS p, f AS STRING * 3
r.z = 1
r.x$ = "a"
r = s
r = 5
PRINT r
r.t = 4
r.x = "a"
IF r = r THEN PRINT 1
t(1) = s
t(1).z = 5
SWAP r, s
DIM u AS STRING * 0
DIM v AS zz
r.x.y = 1
take s
take r.x
LSET r = 3
RSET r = s
PRINT r + 1
CONST k = r.x
SUB take (z AS p)
TYPE inner: x AS INTEGER: END TYPE
END SUB
TYPE e: x AS INTEGER
