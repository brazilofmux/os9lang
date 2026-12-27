#!/usr/bin/env python3
"""randomp.py SEED: a random Pascal program: sets, conditions, routines in routines, records, case, goto, a few reals. tools/random.sh"""
import random,sys
R=random.Random(int(sys.argv[1])); r=R.randint; ch=R.choice
out=[]
class Sc:  # a scope: names by type
    def __init__(s,up=None):
        s.i=list(up.i) if up else []; s.b=list(up.b) if up else []; s.s=list(up.s) if up else []; s.t=list(up.t) if up else []; s.fi=list(up.fi) if up else []; s.fb=list(up.fb) if up else []; s.p=list(up.p) if up else []; s.a=list(up.a) if up else []
        s.r=list(up.r) if up else []; s.x=list(up.x) if up else []
def ivar(c):
    k=r(0,5)
    if k==0 and c.a: return '%s[%s]'%(ch(c.a),idx(c))
    if k==1 and c.r: return '%s.%s'%(ch(c.r),ch(['n','m','q[%s]'%idx(c)]))
    return ch(c.i)
def idx(c): return ch(['%d'%r(0,7),'abs(%s) mod 8'%ch(c.i),'(%s + 100) mod 8'%ch(c.i)])
def iex(c,d):
    k=r(0,11)
    if d<=0 or k<2: return ch([ivar(c),str(r(0,40)),'(-%d)'%r(1,40)])
    if k<4: return '(%s %s %s)'%(iex(c,d-1),ch('+-'),iex(c,d-1))
    if k==4: return '(%s mod 7) * (%s mod 11)'%(par(iex(c,d-1)),par(iex(c,d-1)))
    if k==5: return '%s mod %d'%(par(iex(c,d-1)),ch([2,3,8,16,10,37,1]))
    if k==6: return '%s div %s'%(par(iex(c,d-1)),ch(['3','2','(-4)','7','(%s mod 5 + 1)'%par(iex(c,d-1))]))
    if k==7: return ch(['abs(%s)','sqr(%s mod 12)','(-(%s))','ord(chr(%s mod 200))'])%par(iex(c,d-1))
    if k==8: return 'ord(%s)'%bex(c,d-1)
    if k==9 and c.fi: return call(c,ch(c.fi),d)
    return iex(c,d-1)
def par(s): return '(%s)'%s
def call(c,f,d):
    n,ps=f; a=[]
    for p in ps:
        if p=='i': a.append(iex(c,d-1)+' mod 50' if 0 else par(iex(c,d-1))+' mod 50')
        elif p=='vi': a.append(ch(c.i))
        elif p=='b': a.append(bex(c,d-1))
        elif p=='s': a.append(sex(c,d-1))
        elif p=='vs': a.append(ch(c.s))
        elif p=='f': a.append(ch(c.fp) if getattr(c,'fp',None) else 'fun0')
    return n+('(%s)'%', '.join(a) if a else '')
def elem(c): return ch(['%d'%r(0,99),'abs(%s) mod 100'%ch(c.i),'(%s) mod 64'%iex(c,1),'%d'%r(0,63)])
def cset():
    e=[]
    for _ in range(r(0,5) if r(0,5) else r(6,12)):
        a=r(0,99); e.append(str(a) if r(0,2) else '%d..%d'%(a,min(99,a+r(-1,9)) if a else 3))
    return '[%s]'%', '.join(e)
def sex(c,d):
    k=r(0,9)
    if d<=0 or k<3: return ch(c.s)
    if k==3: return cset()
    if k<6: return '[%s]'%', '.join(elem(c) if r(0,4) else '%s..%s'%(elem(c),elem(c)) for _ in range(ch([1,1,1,2,3])))
    return '(%s %s %s)'%(sex(c,d-1),ch('++-*'),sex(c,d-1))
def bex(c,d):
    k=r(0,13)
    if d<=0 or k==0: return ch([ch(c.b),ch(c.b),'odd(%s)'%ch(c.i)])
    if k<4: return '(%s %s %s)'%(iex(c,d-1),ch(['=','<>','<','<=','>','>=']),iex(c,d-1))
    if k<7: return '(%s %s %s)'%(bex(c,d-1),ch(['and','or']),bex(c,d-1))
    if k==7: return '(not %s)'%bex(c,d-1)
    if k<10: return '(%s in %s)'%(ch([elem(c),'(%s)'%iex(c,1)]) if 0 else elem(c),cset() if r(0,3) else sex(c,d-1))
    if k==10: return '(%s %s %s)'%(sex(c,d-1),ch(['=','<>','<=','>=']),sex(c,d-1))
    if k==11: return '(%s %s %s)'%(bex(c,d-1),ch(['=','<>']),bex(c,d-1))
    if k==12 and c.fb: return call(c,ch(c.fb),d)
    if k==13 and c.x: return '(%s %s %s)'%(ch(c.x),ch(['<','>=','<>']),ch([ch(c.x),'%d.5'%r(-9,9),iex(c,1)]))
    return bex(c,d-1)
def st(c,d,ind,forb=()):
    P='   '*ind; k=r(0,19)
    if d<=0 and k>9: k=r(0,9)
    if k<3: return P+'%s := %s mod 1000'%(ivar(c) if 0 else ch([v for v in c.i if v not in forb]+c.a and [v for v in c.i if v not in forb]) if r(0,2) or not c.a else '%s[%s]'%(ch(c.a),idx(c)),par(iex(c,3)))
    if k==3: return P+'%s := %s'%(ch(c.b),bex(c,3))
    if k in(4,5):
        s=ch(c.s)
        if r(0,1): return P+'%s := %s %s [%s]'%(s,s,ch('+-'),elem(c))
        return P+'%s := %s'%(s,sex(c,3))
    if k==6 and c.r:
        return P+ch(['%s.n := %s mod 1000'%(ch(c.r),par(iex(c,2))),'%s.q[%s] := %s mod 1000'%(ch(c.r),idx(c),par(iex(c,2))),'%s.w := %s'%(ch(c.r),bex(c,2)),'%s := %s'%(ch(c.r),ch(c.r)),'%s.g := %s.g + [%s]'%((lambda z:(z,z))(ch(c.r))+(elem(c),))])
    if k==7 and c.p: return P+call(c,ch(c.p),2)
    if k==8 and c.x: x=ch(c.x); return P+'%s := %s / 2 %s %s'%(x,x,ch('+-'),ch([iex(c,1),'%d.25'%r(0,9)]))
    if k==9 : return P+'note(%s)'%iex(c,2)
    if k<13: return P+'if %s then begin\n%s\n%send'%(bex(c,3),body(c,d-1,ind+1,forb),P)+(' else begin\n%s\n%send'%(body(c,d-1,ind+1,forb),P) if r(0,1) else '')
    if k<15:
        vs=[v for v in c.loc if v not in forb]
        if not vs: return P+'note(1)'
        v=ch(vs); return P+'for %s := %s %s %s do begin\n%s\n%send'%(v,*((par(iex(c,1))+' mod 6','to','%d'%r(0,9)) if r(0,1) else (str(r(0,9)),'downto',par(iex(c,1))+' mod 5')),body(c,d-1,ind+1,forb+(v,)),P)
    if k<17:
        w=ch([2,3,5]); arms=[]; used=list(range(-w+1,w)); R.shuffle(used); 
        cs=[used[i:i+ch([1,2])] for i in range(0,len(used),2)]
        fl=[x for y in cs for x in y]; miss=[x for x in used if x not in fl]
        if miss: cs.append(miss)
        z=r(0,1)
        if z: cs=[[x for x in y if x>=0] for y in cs]; cs=[y for y in cs if y]
        return P+'case %s of\n'%(('abs(%s) mod %d' if z else 'rem(%s, %d)')%((par(iex(c,2))) if 1 else 0,w))+';\n'.join('%s   %s: begin\n%s\n%s   end'%(P,', '.join(map(str,y)),body(c,d-2,ind+2,forb),P) for y in cs)+'\n%send'%P
    if k==17 and c.r:
        z=ch(c.r); return P+'with %s do begin\n%s   n := (n + m + %s) mod 1000; q[%s] := n; w := not w; g := g + [%s] - [%d]\n%send'%(z,P,iex(c,1),idx(c),elem(c),r(0,99),P)
    if k==18:
        v=[v for v in c.w if v not in forb]
        if not v: return P+'note(2)'
        v=ch(v); return P+'%s := %d; repeat\n%s;\n%s   %s := %s - 1\n%suntil (%s <= 0) or %s'%(v,r(1,6),body(c,d-1,ind+1,forb+(v,)),P,v,v,P,v,bex(c,1))
    return P+'note(%s)'%iex(c,1)
def body(c,d,ind,forb): return ';\n'.join(st(c,d,ind,forb) for _ in range(r(1,3)))
cnt=0
def proc(up,lev,kind):
    global cnt
    cnt+=1; k=cnt; c=Sc(up); I='   '*(lev-1)
    ps=[]; hd=[]
    for j in range(r(0,4)):
        t=ch(['i','i','vi','b','s','vs']); n='a%d%s'%(k,'abcd'[j]); ps.append(t)
        hd.append({'i':'%s: integer','vi':'var %s: integer','b':'%s: boolean','s':'%s: st','vs':'var %s: st'}[t]%n)
        (c.i if t in('i','vi') else c.b if t=='b' else c.s).append(n)
    n='%s%d'%({'p':'pro','i':'fun','b':'pred'}[kind],k)
    head=I+('procedure ' if kind=='p' else 'function ')+n+('('+'; '.join(hd)+')' if hd else '')+{'p':'','i':': integer','b':': boolean'}[kind]+';\n'
    L=['l%d%s'%(k,x) for x in 'abc']; c.loc=['f%d'%k,'g%d'%k]; c.w=['w%d'%k]
    c.i+=L; bl='m%db'%k; sl='m%ds'%k; al='m%da'%k; rl='m%dr'%k; xl='m%dx'%k
    v=I+'var %s: integer; %s: boolean; %s: st; %s: arr; %s: rec; %s: real;\n'%(', '.join(L+c.loc+c.w),bl,sl,al,rl,xl)
    c.b.append(bl); c.s.append(sl); c.a.append(al); c.r.append(rl); c.x.append(xl)
    use=Sc(c); use.loc=c.loc; use.w=c.w
    inner=''
    lab=r(0,3)==0
    if lev<4:
        for _ in range(ch([0,0,1,2])):
            kk=ch('pib'); txt,sig=proc(use,lev+1,kk); inner+=txt; (use.p if kk=='p' else use.fi if kk=='i' else use.fb).append(sig)
    b=I+'begin\n'+I+'   enter;\n'+'\n'.join(I+'   %s := %d;'%(x,r(-20,60)) for x in L+c.loc+c.w)+'\n'+I+'   %s := %s; %s := %s; %s := base; %s := brec; %s := %d.5;\n'%(bl,ch(['true','false']),sl,cset(),al,rl,xl,r(-5,9))
    b+=';\n'.join(st(use,3,lev) for _ in range(r(2,5)))+';\n'
    if lab: b+=I+'   if %s then goto %d;\n'%(bex(use,2),k)+st(use,2,lev)+';\n'+I+'%d: '%k+st(use,1,0)+';\n'
    if kind!='p': b+=I+'   %s := %s;\n'%(n,('%s mod 100'%par(iex(use,2))) if kind=='i' else bex(use,2))
    b+=I+'   depth := depth - 1\n'+I+'end;\n\n'
    return head+(I+'label %d;\n'%k if lab else '')+v+inner+b,(n,ps)
g=Sc(); g.i=['i','j','k']; g.b=['b','bb']; g.s=['s','ss']; g.a=['a','aa']; g.r=['r','rr']; g.x=['x']; g.loc=['fa','fb']; g.w=['wa']
P='''program t(output);
label 999;
type st = set of 0..%d; arr = array [0..7] of integer; rec = record n, m: integer; q: arr; w: boolean; g: st end;
var i, j, k, fa, fb, wa, notes, depth, e: integer; b, bb: boolean; s, ss: st; a, aa, base: arr; r, rr, brec: rec; x: real;

procedure show; forward;
procedure note(n: integer);
begin notes := notes + 1; if notes <= 150 then begin write(n: 7); if notes mod 10 = 0 then writeln end; if notes > 400 then goto 999 end;
procedure enter;
begin depth := depth + 1; if depth > 12 then begin writeln('deep'); goto 999 end; notes := notes + 1; if notes > 400 then goto 999 end;
function rem(a, b: integer): integer; begin rem := a - a div b * b end;
procedure setw(s: st); var i, n: integer;
begin n := 0; for i := 0 to 99 do if i in s then begin n := (n * 3 + i) mod 997; write(i: 3) end; writeln(' =', n: 1) end;
procedure recw(var r: rec); var i: integer; begin write(r.n: 5, r.m: 5, r.w: 6); for i := 0 to 7 do write(r.q[i]: 5); writeln; setw(r.g) end;
procedure show; var i: integer;
begin writeln; writeln(i0(i): 1) end;

'''.replace("procedure show; forward;\n","").replace("procedure show; var i: integer;\nbegin writeln; writeln(i0(i): 1) end;\n","")%ch([99,99,255,127,97,90])
for _ in range(r(2,4)):
    kk=ch('pib'); txt,sig=proc(g,1,kk); P+=txt; (g.p if kk=='p' else g.fi if kk=='i' else g.fb).append(sig)
P+='begin\n   notes := 0; depth := 0; for e := 0 to 7 do base[e] := e * 5 - 9; a := base; aa := base; brec.n := 3; brec.m := -4; brec.q := base; brec.w := true; brec.g := [3, 50..52]; r := brec; rr := brec;\n   i := %d; j := %d; k := %d; fa := 1; fb := 2; wa := 1; b := true; bb := false; s := %s; ss := [1..5, 70]; x := 1.5;\n'%(r(-99,99),r(-9,9),r(0,99),cset())
P+=';\n'.join(st(g,4,1) for _ in range(r(5,9)))+';\n'
P+='999:\n   writeln; writeln(i, j: 7, k: 7, b: 7, bb: 7, x: 14: 4); setw(s); setw(ss); recw(r); recw(rr); for e := 0 to 7 do write(a[e]: 6, aa[e]: 6); writeln(notes: 7)\nend.\n'
print(P)
