#!/usr/bin/env python3
"""randomstream.py SEED LINES: random calls of format and its parts to string and file streams, and what comes out by Python's reckoning. It prints a
program that says "wrong" with a number for each that is not so, and the number of lines at the end."""
import random, sys
R = random.Random(int(sys.argv[1])); N = int(sys.argv[2])
def inradix(n, r):
    s = ""; m = abs(n)
    while m: s = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ"[m % r] + s; m //= r
    return ("-" if n < 0 else "") + (s or "0")
def lisp(s): return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'
def number(): return R.choice([0, 1, -1, R.randint(-20000, 20000), R.randint(-2**31, 2**31), R.randint(-10**40, 10**40), 2**R.randint(1, 200), R.randint(0, 10**R.randint(1, 300))])
def word(): return "".join(R.choice("abc xyz()\"\\'+") for _ in range(R.choice([0, 1, 3, 10, 70])))
class Out:
    def __init__(self): self.s = ""
    def col(self): return len(self.s) - (self.s.rfind("\n") + 1)
    def tab(self, n): self.s += " " * max(1, n - self.col())
def piece(o):                               # a directive, its thing as Lisp has it; o gets the text
    k = R.randrange(12); c = lambda x: x if R.random() < .7 else x.lower()
    if k < 4:
        n = number(); d, r = R.choice([("B", 2), ("O", 8), ("D", 10), ("X", 16), (None, R.randint(2, 36))])
        o.s += inradix(n, r); return ("~" + (c(d) if d else "%d%s" % (r, c("R"))), str(n))
    if k == 4: w = word(); o.s += w; return ("~" + c("A"), lisp(w))
    if k == 5: w = word(); o.s += lisp(w); return ("~" + c("S"), lisp(w))
    if k == 6: ch = R.choice("aZ~9"); o.s += ch; return ("~" + c("C"), "#\\" + ch)
    if k == 7: n = R.randint(0, 40); o.tab(n); return ("~%d%s" % (n, c("T")), None)
    if k == 8: o.s += "\n"; return ("~%", None)
    if k == 9:
        if o.col(): o.s += "\n"
        return ("~&", None)
    if k == 10: o.s += "~"; return ("~~", None)
    w = "".join(R.choice("abc def") for _ in range(R.randint(0, 9))); o.s += w; return (w, None)
print('''(defun same (n a b) (if (string= a b) nil (print (list 'wrong n a b))))
(defun lines (name) (with-open-input-file (f name) (let ((s (create-string-output-stream)) (l nil)) (while (setq l (read-line f nil)) (format s "~A~%" l)) (get-output-stream-string s))))
(defun chars (name) (with-open-input-file (f name) (let ((s (create-string-output-stream)) (c nil)) (while (setq c (read-char f nil)) (if (eql c (preview-char f nil)) (format-char s c) (format s "~C" c))) (get-output-stream-string s))))''')
for i in range(N):
    o = Out(); calls = []
    for _ in range(R.randint(1, 3)):
        p = [piece(o) for _ in range(R.randint(1, 5))]
        calls.append("(format s " + lisp("".join(x[0] for x in p)).replace("\\\\", "\\\\") + "".join(" " + x[1] for x in p if x[1]) + ")")
    if R.random() < .7: print("(let ((s (create-string-output-stream))) %s (same %d (get-output-stream-string s) %s))" % (" ".join(calls), i, lisp(o.s)))
    else:
        print('(with-open-output-file (s "trandom") %s)' % " ".join(calls))
        how = R.randrange(2); want = o.s if how or not o.s or o.s.endswith("\n") else o.s + "\n"
        print('(same %d (%s "trandom") %s)' % (i, "chars" if how else "lines", lisp(want)))
print("(print %d)" % N)
