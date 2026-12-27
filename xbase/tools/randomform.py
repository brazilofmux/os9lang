"""randomform.py report|label SEED: in the current folder p.prg, which prints four random forms to f0.txt ... f3.txt, and in in/ their table and files"""
import random,sys,os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from forms import *
what,seed=sys.argv[1],int(sys.argv[2]); R=random.Random(seed); os.makedirs("in",exist_ok=True)
def report():
    words="Oslo Rome Turku ale bolt nut washer Qx a big longerword incredibly".split()
    F=[("CITY","C",R.randint(4,12),0),("NAME","C",R.randint(3,24),0),("QTY","N",5,0),("PAY","N",9,2),("D","D",8,0),("OK","L",1,0)]
    def words1(n,m): return " ".join(R.choice(words) for _ in range(R.randint(0,n)))[:m].strip()
    recs=[]
    for i in range(R.randint(0,30)):
        recs.append((R.choice("     *"),R.choice(["Oslo","Rome","Ty"]),words1(5,F[1][2]),str(R.choice([0,1,1,1,2,7,200,-4])),"%d.%s"%(R.randint(-99,999) if R.random()<.8 else R.randint(0,9999),R.choice(["01","12","37","84","99"])),R.choice(["19900102","19911231",""]),R.choice("TF ")))
    if R.random()<.7: recs.sort(key=lambda r:(r[1],int(r[3])))
    dbf("in/s.dbf",F,recs)
    E=[("city","C"),("name","C"),("trim(name)+' '+city","C"),("qty","N"),("pay","N"),("pay*qty","N"),("d","D"),("ok","L"),("upper(name)","C"),("qty/3","N"),("left(name,3)","C"),("recno()","N")]
    def head(n): return ";".join(words1(3,40) for _ in range(R.randint(1,n))) if R.random()<.85 else ""
    prg="set talk off\nuse s\n"
    for k in range(4):
        width=R.choice([80,80,60,132,45]); left=R.choice([8,0,1,3,10]); right=R.choice([0,0,2,5]); room=width-left-right; cols=[]
        while len(cols)<8:
            e,t=R.choice(E); w=R.randint(4,20) if t=="C" else R.randint(5,14) if t=="N" else 8 if t=="D" else R.randint(4,6)
            if room<w+1: break
            room-=w+1; cols.append((e,head(3),w,(R.randint(0,3) if e in("qty","recno()") else R.randint(2,3)) if t=="N" else 0,"Y" if t=="N" and R.random()<.6 else "N"))
        g=R.choice(["","","city","city","qty","d","left(name,1)"]); s=R.choice(["","qty","d","name"]) if g else ""
        frm("in/r%d.frm"%k,cols,head(4),g,s,words1(2,20) if g else "",words1(2,20) if s else "",width,R.choice([58,58,24,28,32,24+R.randint(0,20)]),left,right,R.choice("NNNY"),R.choice("NNNNY"),R.choice("NNNY"),R.choice([0,0,0,0,1,2,3,4]))
        prg+="report form r%d%s to file f%d\n"%(k,R.choice([""," for qty<>1"," plain"," summary",' heading "%s"'%head(2)," noeject"," next 7",""]),k)
        if R.random()<.5: prg+="go top\n"
    open("p.prg","w").write(prg)
def label():
    w1=R.randint(4,12); w2=R.randint(3,24)
    words="Oslo Rome Turku ale bolt nut washer Qx a big longerword incredibly".split()
    w=lambda m: " ".join(R.choice(words) for _ in range(R.randint(0,4)))[:m].strip()
    recs=[(R.choice("     *"),R.choice(["Oslo","Rome","Ty",""])[:w1],w(w2),str(R.choice([0,1,7,250,-4])),"%d.%s"%(R.randint(-99,9999),R.choice(["01","37","84"])),R.choice(["19900102","19911231",""]),R.choice("TF")) for i in range(R.randint(0,20))]
    dbf("in/s.dbf",[("CITY","C",w1,0),("NAME","C",w2,0),("QTY","N",5,0),("PAY","N",9,2),("D","D",8,0),("OK","L",1,0)],recs)
    E=["name","city","qty","pay","d","trim(name)+' '+city","upper(name)","iif(ok,'yes','')","' '","str(qty,6)","name,city","city,qty,d","d,name","iif(qty>5,'',name),pay","'  x'","space(3)+name","iif(ok,'',city),qty","name,'',city","'a','','b'"]
    prg="set talk off\nuse s\n"
    for k in range(4):
        h=R.randint(1,8); wd=R.randint(4,40); left=R.randint(0,6); ac=R.randint(1,4)
        if left+ac*(wd+4)>200: ac=2
        lbl("in/l%d.lbl"%k,[R.choice(E) if R.random()<.85 else "" for _ in range(h)],h,wd,left,R.randint(0,3),R.randint(0,4),ac)
        prg+="label form l%d%s to file f%d\n"%(k,R.choice([""," for qty<>1",""," next 5"]),k)+R.choice(["","go top\n","go top\n"])
    open("p.prg","w").write(prg)
report() if what=="report" else label()
