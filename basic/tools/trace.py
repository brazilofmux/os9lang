# trace.py SRC OUT NAMES: a copy of a Pascal program that writes the number of the
# routine that runs, two bytes, to one more file, at each call and return; for pages.sh
import re,sys
src,out,names=sys.argv[1:]
s=open(src).read()
tok=re.compile(r"\{[^}]*\}|\(\*.*?\*\)|'(?:[^'\n]|'')*'|[A-Za-z_]\w*|\s+|.",re.S)
res=[]; pend=[]; ids=[]; stack=[]  # stack: open bodies [name,depth]
prevproc=None; depth=0; inbody=[]; last=''; first=True; par=0
for m in tok.finditer(s):
    t=m[0]; w=t.lower() if t[0].isalpha() else None
    if w in('procedure','function') and par==0: prevproc=w; res.append(t); continue
    if prevproc and w:
        pend.append(w); prevproc=None; res.append(t); continue
    if t=='(':par+=1
    if t==')':par-=1
    if w in('forward','external') and pend and not inbody: pend.pop()
    if w=='record' and not inbody: rec=1; res.append(t); inbody.append(['#rec',1]); continue
    if w in('begin','case') :
        if not inbody or inbody[-1][0]=='#rec' and w=='begin':
            nm=pend.pop() if pend else '#main'; inbody.append([nm,1])
            ids.append(nm); k=len(ids); res.append(t)
            if nm!='#main' : res.append(' tin(%d);'%k)
            continue
        if inbody[-1][0]!='#rec': inbody[-1][1]+=1
    if w=='end' and inbody:
        inbody[-1][1]-=1
        if inbody[-1][1]==0:
            nm=inbody.pop()[0]
            if nm not in('#main','#rec'): res.append('; tout ')
    res.append(t)
o=''.join(res)
p="var trf: file of char; trs: array[0..500] of integer; trd: integer;\nprocedure tin(k: integer); begin trd:=trd+1; trs[trd]:=k; write(trf,chr(k div 256),chr(k mod 256)) end;\nprocedure tout; begin trd:=trd-1; write(trf,chr(trs[trd] div 256),chr(trs[trd] mod 256)) end;\n"
i=re.search(r"^(procedure|function) ",o,re.M).start()
# globals: is there a var section before? put the helpers just before the first routine
o=o[:i]+p.replace("var trf","\n trf",1).replace("\nprocedure tin","\nprocedure tin",1)+o[i:]
o=re.sub(r"^(program \w+\([^)]*)\)",r"\1, trf)",o,count=1,flags=re.M)
j=o.rindex('\nbegin'); o=o[:j]+'\nbegin rewrite(trf); trd:=0; trs[0]:=%d;'%len(ids)+o[j+6:]
o=o.replace('\n90:\n','\n90: trd:=0; write(trf,chr(trs[0] div 256),chr(trs[0] mod 256));\n')
open(out,'w').write(o); open(names,'w').write('\n'.join(ids)+'\n')
