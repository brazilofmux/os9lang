# Random control statements and files for them: tools/randomdeck.py SEED FOLDER. Writes deck, in1 (in2), args. For a comparison with another
# program that knows the same statements (random.sh). What the two do in different ways on purpose is left out: sums that do not fit, for one
import random, sys, os
R = random.Random(int(sys.argv[1])); D = sys.argv[2]; os.makedirs(D, exist_ok=True); w = lambda n, b: open(D + "/" + n, "wb").write(b)
text = R.random() < .6; join = R.random() < .25; summed = R.random() < .3
# columns: position, length, format
cols = []; p = 1
for k in range(R.randint(2, 7)):
    f = R.choice(["CH", "CH", "ZD", "FS"] if text else ["CH", "ZD", "FS", "PD", "BI", "FI"])
    n = R.randint(1, 12) if f == "CH" else R.randint(2, 9) if f in ("ZD", "FS") else R.randint(1, 5) if f == "PD" else R.choice([1, 2, 4, 3])
    cols.append((p, n, f)); p += n + (R.randint(0, 2) if text else 0)
L = p - 1; few = R.random() < .6
def num(n): return R.randint(-10 ** n + 1, 10 ** n - 1) if not few else R.randint(-3, 3)
def val(c):
    p, n, f = c
    if f == "CH": return "".join(R.choice("aAb" if few else "abcXYZ019 -~") for _ in range(R.choice([1, 2, n]) if few else n))[:n].ljust(n).encode()
    if f == "ZD":
        v = num(n - 1); s = str(abs(v)).zfill(n); return (s[:-1] + (chr(ord(s[-1]) + 64) if v < 0 else s[-1])).encode()
    if f == "FS": return str(num(n - 2) if n > 2 else R.randint(0, 9)).rjust(n).encode()
    if f == "PD":
        v = num(2 * n - 2) if n > 1 else R.randint(-3, 3); s = str(abs(v)).zfill(2 * n - 1) + ("d" if v < 0 else "c"); return bytes.fromhex(s)
    v = R.randint(0, 5) if few else R.randint(0, 256 ** n // 3)
    if f == "FI" and R.random() < .5: v = -v
    return v.to_bytes(n, "big", signed=f == "FI")
orig = cols
def record():
    b = bytearray(b" " * L)
    for c in orig: b[c[0] - 1:c[0] - 1 + c[1]] = val(c)
    if text:
        if R.random() < .2 and not summed: b = b[:R.randint(0, L)]      # (a sum behind the end of a line: the other one cuts it off)
        return bytes(b) + b"\n"
    return bytes(b)
def some(k): return R.sample(cols, min(k, len(cols)))
def lit(c):
    if c[2] == "CH" and R.random() < .8: return "C'%s'" % val(c).decode().rstrip()[:R.randint(1, 12)] if val(c).strip() else "C' '"
    if c[2] == "CH": return "X'%s'" % val(c).hex()
    return R.choice(["", "+"]) * 0 + "%+d" % num(min(c[1] - 1, 8) or 1)
def cond(cs):
    t = []
    for k in range(R.randint(1, 4)):
        c = R.choice(cs); o = R.choice([x for x in cs if (x[2] == "CH") == (c[2] == "CH")])
        t.append("%d,%d,%s,%s,%s" % (*c, R.choice("EQ NE GT GE LT LE".split()), "%d,%d,%s" % o if R.random() < .3 else lit(c)))
        t.append(R.choice(["AND", "OR"]))
    return "(" + ",".join(t[:-1]) + ")"
def items(n):
    t = []; k = 0
    for _ in range(R.randint(1, 6)):
        x = R.random()
        if x < .6: a = R.randint(1, n); b = R.randint(1, n - a + 1); t.append("%d,%d" % (a, b)); k += b
        elif x < .75: b = R.randint(1, 9); t.append("%dX" % b); k += b
        elif x < .9: t.append("C'it''s'"); k += 4
        else: t.append("X'2a2B'"); k += 2
    return "(" + ",".join(t) + ")", k
d = ["* random %s" % sys.argv[1], "RECORD TYPE=%s,LENGTH=%d" % ("L" if text else "F", L)]; args = []; now = cols; n = L; copy = False
x = R.random()
if join:
    k = R.choice([c for c in cols]); k = (k[0], min(k[1], R.randint(1, 4))); o = R.choice("AD")
    d.append("JOINKEYS F1=X1,FIELDS=(%d,%d,%s)" % (*k, o)); d.append("JOINKEYS F2=X2,FIELDS=(%d,%d,%s)" % (*k, o))
    if R.random() < .7: d.append("JOIN UNPAIRED" + R.choice(["", ",F1", ",F2", ",ONLY", ",F1,ONLY"]))
    f = ["F%d:%d,%d" % (R.randint(1, 2), a, R.randint(1, min(9, L - a + 1))) for a in [R.randint(1, L) for _ in range(R.randint(1, 5))]] + ["?"]
    if R.random() < .5: R.shuffle(f)
    d.append("REFORMAT FIELDS=(" + ",".join(f) + ")" + R.choice(["", ",FILL=C'.'"])); args += ["X1=../in1", "X2=../in2"]
    n = sum(1 if x == "?" else int(x.split(",")[1]) for x in f); cols = now = [(1, n, "CH"), (R.randint(1, n), 1, "CH")]; summed = False
if x < .12: d.append("SORT FIELDS=COPY"); copy = True
else:
    ks = some(R.randint(1, 4)); fs = ["%d,%d,%s,%s" % (*c, R.choice("AD")) for c in ks]
    d.append(" SORT  FIELDS=(" + ("," + R.choice(["", "\n   "])).join(fs) + ")")
if R.random() < .4: d.append(R.choice(["INCLUDE", "OMIT"]) + " COND=" + cond(cols))
if not copy and summed:
    s = [c for c in cols if c[2] != "CH" and c not in ks and few and c[1] > (3 if c[2] in ("ZD", "FS") else 2 if c[2] == "PD" else 1)]
    d.append("SUM FIELDS=" + ("(" + ",".join("%d,%d,%s" % c for c in s) + ")" if s and R.random() < .8 else "NONE"))
if R.random() < .3: i, n = items(n); d.append("OUTREC FIELDS=" + i); now = [(a, min(R.randint(1, 5), n - a + 1), "CH") for a in [R.randint(1, n) for _ in range(3)]]
elif R.random() < .1 and copy: i, n = items(n); d.append("INREC FIELDS=" + i); now = [(1, 1, "CH")]
if R.random() < .35:
    for k in range(R.randint(1, 3)):
        o = "OUTFIL FNAMES=O%d" % k; args.append("O%d=o%d" % (k, k)); x = R.random()
        if x < .5: o += "," + R.choice(["INCLUDE", "OMIT"]) + "=" + cond(now)
        elif x < .7: o += ",STARTREC=%d,ENDREC=%d" % (R.randint(1, 5), R.randint(3, 30))
        elif x < .85: o = "OUTFIL FNAMES=(P%d,Q%d),SPLITBY=%d" % (k, k, R.randint(1, 4)); args[-1:] = ["P%d=p%d" % (k, k), "Q%d=q%d" % (k, k)]
        elif k == 0: o += ",SAVE"
        if "SAVE" not in o and R.random() < .3: o += ",OUTREC=" + items(n)[0]
        d.append(o)
many = R.choice([0, 1, 7, 30, 30, 200]); a = [record() for _ in range(many)]
if R.random() < .2 and not copy and not join:
    k = R.randint(0, many); w("in1", b"".join(a[:k])); w("in2", b"".join(a[k:]))
elif join: k = R.randint(0, min(many, 30)); w("in1", b"".join(a[:k])); w("in2", b"".join(a[k:k + 30]))
else: w("in1", b"".join(a))
w("deck", ("\n".join(d) + "\n").encode()); w("args", " ".join(args).encode())
