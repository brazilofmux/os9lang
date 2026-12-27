"""sameforms.py NAME: compares theirs/F?.TXT with ours/f?.txt for dbaseforms.sh. What dBASE did not write, as it can stand still, does not count"""
import glob,os,re,sys
def lines(f):
    b=open(f,"rb").read().decode("latin1").replace("\x1a","").replace("\r","").split("\n")
    return [re.sub(" +\f","\f",x.rstrip(" ")) for x in b]
def near(x,y):                          # one more or less in the last place of a number
    a,b=x.split(),y.split(); n=r"-?\d*\.?\d+"
    return len(x)==len(y) and len(a)==len(b) and all(p==q or re.fullmatch(n,p) and re.fullmatch(n,q) and abs(int(p.replace(".",""))-int(q.replace(".","")))==1 for p,q in zip(a,b))
for f in sorted(glob.glob("theirs/[Ff]?.[Tt][Xx][Tt]")):
    x=lines(f); g="ours/"+os.path.basename(f).lower(); y=lines(g) if os.path.exists(g) else []
    bad=[i for i in range(max(len(x),len(y))) if x[i:i+1]!=y[i:i+1] and not (i<len(x) and i<len(y) and near(x[i],y[i]))]
    print("form",sys.argv[1],f[-6:-4],"same" if not bad else "line %d: %r here %r"%(bad[0]+1,x[bad[0]:bad[0]+2],y[bad[0]:bad[0]+2]))
