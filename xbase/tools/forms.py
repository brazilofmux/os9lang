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
