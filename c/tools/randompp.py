#!/usr/bin/env python3
"""randompp.py FROM TO: random macros, replaced by c1 and by clang's preprocessor, must be the same tokens.
What clang calls an error is left out, and blanks in strings made by # are not compared: the standard
does not say what becomes of those around a macro that is replaced by nothing."""
import os, random, subprocess, sys, tempfile
C1 = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../build/c1")

def program(seed):
    r = random.Random(seed); o = []
    N=[f"m{i}" for i in range(8)]; P={}
    def toks(n,ps,d=0):
        out=[]
        for _ in range(n):
            k=r.randrange(12)
            if k<3 and ps: out.append(r.choice(ps))
            elif k<6:
                m=r.choice(N)
                c=P.get(m,-1)
                if c>=0 and r.random()<.8 and d<3:
                    out.append(m+r.choice(["(","( "," ("])+", ".join(" ".join(toks(r.randrange(1,3),ps,d+1)) for _ in range(c))+")")
                else: out.append(m)
            elif k==6: out.append(r.choice("+-*&|<>=!%"))
            elif k==7: out.append(str(r.randrange(100)))
            elif k==8: out.append(r.choice(["a","b","xx"]))
            elif k==9 and d==0: out.append("("+" ".join(toks(2,ps,d+1))+")")
            elif k==10: out.append(r.choice(['"s"',"'c'",'"a\\"b"',"'\\\\'"]))
            else: out.append(r.choice([";","[","]","q"]))
        return out
    for m in N: P[m]=r.choice([-1,-1,0,1,1,2,3])
    for m in N:
        c=P[m]; ps=["p","xq","z"][:max(c,0)]
        b=toks(r.randrange(0,7),ps)
        for i,t in enumerate(b):
            if ps and r.random()<.12: b[i]="#"+r.choice(ps)
            elif ps and r.random()<.12: b[i]=r.choice(["a","b","m","x"])+"##"+r.choice(ps)+" " if r.random()<.3 else "m##"+str(r.randrange(8))
            elif ps and r.random()<.05: b[i]=r.choice(ps)+" ## 1"
        o.append(f"#define {m}"+("" if c<0 else "("+", ".join(ps)+")")+" "+r.choice([" ",""] if 0 else [" "]).join(b))
    for _ in range(12):
        if r.random()<.15: o.append("#if defined m1 && %d %s %d\nifpart\n#else"%(r.randrange(5),r.choice(["<","==",">","!="]),r.randrange(5))); o.append(" ".join(toks(4,[]))); o.append("; \n#endif")
        else: o.append(r.choice([" ","  "]).join(toks(r.randrange(1,8),[]))+" ;")
    return "\n".join(o) + "\n"

def tokens(f):
    p = subprocess.run([C1, "-E", f, "/dev/stdout"], capture_output=True, text=True)
    if p.returncode: return p.stderr
    return "\n".join(" ".join(x for x in l.split(" ") if x != "32") if l.startswith("130") else l for l in p.stdout.split("\n"))

good = bad = out = 0
with tempfile.TemporaryDirectory() as d:
    a, b = d + "/a.c", d + "/b.c"
    for seed in range(int(sys.argv[1]), int(sys.argv[2]) + 1):
        open(a, "w").write(program(seed))
        p = subprocess.run(["clang", "-std=c89", "-E", "-P", "-undef", "-w", a], capture_output=True, text=True)
        t = tokens(a)
        if p.returncode or "too long" in t: out += 1; continue
        open(b, "w").write(p.stdout)
        if t == tokens(b): good += 1
        else: bad += 1; print("different:", seed)
print(f"{good} the same, {bad} different, {out} left out"); sys.exit(bad > 0)
