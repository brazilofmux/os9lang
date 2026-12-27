"""Makes report and label files (.frm, .lbl) in the layout of dBASE III PLUS."""
import struct
def frm(fn,cols,title="",grp="",sub="",ghead="",shead="",width=80,lines=58,left=8,right=0,double="N",summary="N",eject="N",opt=0):
    """cols: (expr, header, width, decimals, total)"""
    ex=b"";le=[];of=[]
    def add(s,force=False):
        nonlocal ex
        if not s and not force: return 65535
        b=s.encode()+b"\0"; le.append(len(b)); of.append(len(ex)); ex+=b; return len(le)-1
    t=add(title); g=add(grp); s=add(sub); gh=add(ghead); sh=add(shead)
    fl=b"\0"*12
    for e,h,w,d,tot in cols: c=add(e); hh=add(h); fl+=struct.pack("<HHBcHHH",w,1,0,tot.encode(),d,c,hh)
    b=struct.pack("<HHB",2,len(ex),0)[:4]
    b=struct.pack("<HH",2,len(ex))
    b+=b"".join(struct.pack("<H",x) for x in le).ljust(110,b"\0")
    b+=b"".join(struct.pack("<H",x) for x in of).ljust(110,b"\0")
    b+=ex.ljust(1440,b"\0")+fl.ljust(300,b"\0")
    b+=struct.pack("<HHHHHHHHHH",t,g,s,gh,sh,width,lines,left,right,len(cols))+double.encode()+summary.encode()+eject.encode()+bytes([opt])+struct.pack("<H",2)
    assert len(b)==1990,len(b)
    open(fn,"wb").write(b)
def lbl(fn,lines,height=5,width=35,left=0,between=1,spaces=0,across=1,remark=""):
    b=b"\x02"+remark.encode().ljust(60)+struct.pack("<6H",height,width,left,between,spaces,across)+b"".join((lines[i] if i<len(lines) else "").encode().ljust(60) for i in range(16))+b"\x02"
    assert len(b)==1034; open(fn,"wb").write(b)
def dbf(fn,fields,recs,ver=3):
    n=len(fields);rl=1+sum(f[2] for f in fields)
    h=struct.pack("<BBBBIHH20x",ver,90,1,2,len(recs),32*n+34,rl)
    for f in fields: h+=f[0].encode().ljust(11,b"\0")+f[1].encode()+b"\0\0\0\0"+bytes([f[2],f[3]])+b"\0"*14
    h+=b"\r\0"
    for r in recs: h+=(b"*" if r[0]=="*" else b" ")+b"".join(x.encode("latin1").ljust(f[2]) if f[1] not in "NM" else x.encode().rjust(f[2]) for f,x in zip(fields,r[1:]))
    open(fn,"wb").write(h+b"\x1a")

def low(b,k): return b[k]|b[k+1]<<8
def readform(fn):
    """what is in a file, .frm or .lbl, so that two can be compared"""
    b=open(fn,"rb").read()
    if len(b)==1034: return [low(b,61+2*i) for i in range(6)],[b[73+60*i:133+60*i].rstrip(b" \0").decode() for i in range(16)]
    T=lambda k: "" if k>54 else b[224+low(b,114+2*k):].split(b"\0")[0].decode().rstrip(";")
    q=1964; n=low(b,q+18)
    c=[(T(low(b,1664+12*i+8)),T(low(b,1664+12*i+10)),low(b,1664+12*i),low(b,1664+12*i+6),chr(b[1664+12*i+5])) for i in range(1,n+1)]
    return c,[T(low(b,q+2*i)) for i in range(5)],[low(b,q+10+2*i) for i in range(4)],b[q+20:q+23].decode(),b[q+23]
def typed(fn):
    """the keys that make this file in the empty form of CREATE REPORT, CREATE LABEL"""
    D="\x18"; f=readform(fn); num=lambda n,w: str(n)+("" if len(str(n))==w else D)
    if len(f)==2:
        n=f[0]; k="".join(num(n[i],3) for i in range(6))
        return k+"".join(x+(D if len(x)<60 else "") for x in f[1][:n[0]])+"\x17"
    c,t,n,o,opt=f; yes=lambda x: "Y" if x else "N"; four=lambda s: "".join(x+D for x in (s.split(";")+["","",""])[:4])
    k=four(t[0])+"".join(num(x,3) for x in n)+o[0]+o[1]+yes(opt&4)+yes(not opt&1)+yes(opt&2)+t[1]+D+t[3]+D+o[2]+t[2]+D+t[4]+"\x03"
    for e,h,w,d,tot in c: k+=e+D+four(h)+num(w,3)+num(d,2)+tot
    return k+"\x17"
