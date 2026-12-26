DEF FNA (X) = X * X + 1
DEF FNB% (X%, Y%) = X% * 10 + Y%
DEF FNC$ (A$, N%) = LEFT$(A$, N%) + "..."
DEF FND = K + 1
X = 3: K = 41
PRINT FNA(2); X; FNA(FNA(1)); FNB%(1, 2); FNB%(FNB%(1, 2), 3)
PRINT FNC$("abcdef", 3); FNC$(FNC$("xyzzy", 2), 4); " "; "lit" + FNC$("q", 1) + "end"; FND
PRINT FNA(1) + FNA(2) * FNA(3)
