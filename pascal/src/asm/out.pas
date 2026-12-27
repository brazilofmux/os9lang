
{ string constants that the next instructions use up go in the code }
procedure strings;
var
   k, j, op, g, i: integer;
   go: boolean;
begin
   k := 0;
   while k < top do begin
      op := m.code[k];
      if op = xlag then begin
         g := m.code[k + 1];
         if grtn[g] = serial then
            if (gsize[g] < 256) and (gadr[g] > 0) then begin
               j := k + 3;
               go := true;
               while go and (j < top) do begin
                  op := m.code[j];
                  if (op = xconw) or (op = xlag) or (op = xlap) or
                     (op = xlalw) or (op = xldlw) or (op = xldg) then
                     j := j + 1 + words[op]
                  else go := false
               end;
               if j < top then begin
                  go := op = xmov;
                  if op = xrt then
                     go := (m.code[j + 1] = rwrs) or (m.code[j + 1] = rscmp);
                  if go then begin
                     i := labelfrom(k + 1);
                     if i <= nord then go := labpos[laborder[i]] > j
                  end;
                  if go then m.code[k] := xlac
               end
            end;
         op := xlag
      end;
      k := k + 1 + words[op]
   end
end;


{ ------------------------------------------------------- its layout }

{ the shortest form of the instruction at k: its operation, and operands
  as spec has them }
procedure final(k: integer; var op: integer; var a: operlist; var s: operands);
var
   i, v: integer;
   long: boolean;
begin
   op := m.code[k];
   long := op >= mark;
   if long then op := op - mark;
   for i := 1 to words[op] do a[i] := m.code[k + i];
   if words[op] > 0 then v := a[1];
   if op = xlag then begin
      op := xconw;
      s := 'h   '
   end else if op = xlap then begin
      op := xconw;
      s := 'd   '
   end else begin
      if op = xconw then begin
         if (v = 0) or (v = 1) then op := xc0 + v
         else if (v > 0) and (v <= 255) then op := xconb
      end else if (op = xldlw) or (op = xstlw) or (op = xlalw) or
                  (op = xretw) or (op = xretfw) then begin
         if (v >= -128) and (v <= 127) then op := op - 1
      end else if op = xretrw then begin
         if (v >= 0) and (v <= 255) then op := op - 1
      end else if (op = xldo) or (op = xsto) then begin
         if v = 0 then op := op - 1
      end else if op = xidxw then begin
         a[2] := count(a[1], a[2]);
         if a[3] = 1 then op := xidx1
         else if a[3] = 2 then op := xidx2
         else if (a[2] >= 0) and (a[2] <= 255) and (a[3] >= 0) and
                 (a[3] <= 255) then op := xidxn
      end else if (op = xjmpw) or (op = xjfw) or (op = xjfkw) or
                  (op = xjtkw) then
         if not long then op := op - 1;
      s := spec[op]
   end
end;

{ the bytes of the instruction at k }
function room(k: integer): integer;
var
   op, v: integer;
begin
   op := m.code[k];
   if op >= mark then room := opsize[op - mark]
   else if (op = xlag) or (op = xlap) then room := 3
   else if op = xlac then room := 2 + gsize[m.code[k + 1]]
   else if op = xconw then begin
      v := m.code[k + 1];
      if (v < 0) or (v > 255) then room := 3
      else if v > 1 then room := 2
      else room := 1
   end else if (op = xldlw) or (op = xstlw) or (op = xlalw) or
               (op = xretw) or (op = xretfw) then begin
      v := m.code[k + 1];
      if (v >= -128) and (v <= 127) then room := 2 else room := 3
   end else if op = xretrw then begin
      v := m.code[k + 1];
      if (v >= 0) and (v <= 255) then room := 2 else room := 3
   end else if (op = xldo) or (op = xsto) then
      room := 1 + ord(m.code[k + 1] <> 0)
   else if op = xidxw then begin
      v := m.code[k + 3];
      if (v = 1) or (v = 2) then room := 5
      else begin
         op := count(m.code[k + 1], m.code[k + 2]);
         if (op >= 0) and (op <= 255) and (v >= 0) and (v <= 255) then
            room := 5
         else room := 7
      end
   end else if (op = xjmpw) or (op = xjfw) or (op = xjfkw) or (op = xjtkw)
   then room := 2
   else room := opsize[op]
end;

{ its size, every branch short that can be }
procedure layout;
var
   k, op, off, i, nextlab, d: integer;
   again: boolean;
begin
   repeat
      off := 2;
      k := 0;
      i := 1;
      nextlab := -1;
      if nord > 0 then nextlab := labpos[laborder[1]];
      while k < top do begin
         while nextlab = k do begin
            laboff[laborder[i]] := off;
            i := i + 1;
            if i <= nord then nextlab := labpos[laborder[i]]
            else nextlab := -1
         end;
         off := off + room(k);
         if off > pagesize then full(5);
         k := k + 1 + words[m.code[k] mod mark]
      end;
      while i <= nord do begin
         laboff[laborder[i]] := off;
         i := i + 1
      end;
      psize[cur] := off;
      again := false;
      off := 2;
      k := 0;
      while k < top do begin
         op := m.code[k];
         off := off + room(k);
         if (op = xjmpw) or (op = xjfw) or (op = xjfkw) or (op = xjtkw)
         then begin
            d := laboff[m.code[k + 1]] - (off - 1);
            if (d < -128) or (d > 127) then begin
               m.code[k] := op + mark;
               again := true
            end
         end;
         k := k + 1 + words[op mod mark]
      end
   until not again
end;

{ A fix: what goes where, and what is added.  kind is a variable's or a
  constant's index; gfix and more, a reals' routine's address;
  -index, a routine's place; under -gfix, a goto's label; under
  -2 gfix, the address of a routine's descriptor. }
procedure fix(kind, off, add: integer);
begin
   write(fixes, kind, off, add)
end;

{ the routine's bytes, its fixes, then its lines }
procedure putout;
var
   k, off, i, j, c, v, hi, lo, op, li: integer;
   a: operlist;
   s: operands;

procedure one(v: integer);
begin
   write(bytes, chr(v));
   off := off + 1
end;

procedure two(v: integer);
begin
   bytesof(v, hi, lo);
   write(bytes, chr(hi), chr(lo));
   off := off + 2
end;

begin
   off := 0;
   two(pframe[cur]);
   k := 0;
   li := 1;
   while k < top do begin
      if li <= nline then
         if lnpos[li] = k then begin
            lnpos[li] := off;
            li := li + 1
         end;
      final(k, op, a, s);
      one(2 * op);
      j := 1;
      for i := 1 to 4 do
         if s[i] <> ' ' then begin
            v := a[j];
            case s[i] of
               'b', 'u': begin
                  if s[i] = 'b' then begin
                     if (v < -128) or (v > 127) then full(6);
                     if v < 0 then v := v + 256
                  end else if (v < 0) or (v > 255) then full(6);
                  one(v)
               end;
               'w':
                  if op = xsets then two(pframe[cur] + 2 * v)
                  else if op = xrtr then begin
                     fix(gfix + v, off, 0);
                     two(0)
                  end else two(v);
               'g': begin
                  fix(v, off, 0);
                  two(0)
               end;
               'h': begin
                  if v = 0 then two(a[j + 1])
                  else begin
                     fix(v, off, a[j + 1]);
                     two(0)
                  end;
                  j := j + 1
               end;
               'd': begin
                  fix(-2 * gfix - v, off, 0);
                  two(0)
               end;
               'r': begin
                  v := laboff[v] - off;
                  if v < 0 then v := v + 256;
                  one(v)
               end;
               'R': two(laboff[v] - off);
               'p': begin
                  if op = xgoto then fix(-gfix - v, off, 0)
                  else fix(-v, off, 0);
                  one(0);
                  two(0)
               end;
               's': begin
                  one(gsize[v]);
                  for c := gadr[v] to gadr[v] + gsize[v] - 1 do
                     one(ord(cbuf[c]))
               end
            end;
            j := j + 1
         end;
      k := k + 1 + words[m.code[k] mod mark]
   end;
   fix(0, 0, 0);
   for i := 1 to nline do write(fixes, lnpos[i], lnval[i]);
   write(fixes, 0, 0);
   if off <> psize[cur] then full(7)
end;

{ ---------------------------------------------- which routines are used }

procedure use(r: integer);
var
   k, q: integer;
begin
   if pstate[r] = 0 then begin
      pstate[r] := 1;
      if pid[r] > libfirst then usereal := true;
      if psize[r] > 0 then begin
         k := pedge[r];
         while edge[k] <> 0 do begin
            q := abs(edge[k]);
            if q > gfix then usereal := true else use(q);
            k := k + 1
         end
      end
   end
end;

procedure addedge(e: integer);
var
   k: integer;
begin
   edge[nedge + 1] := e;
   k := pedge[cur];
   while edge[k] <> e do k := k + 1;
   if k > nedge then begin
      nedge := nedge + 1;
      if nedge >= edgemax then full(8)
   end
end;

{ whom this routine calls; one of the reals' own counts as gfix + 1 }
procedure edges;
var
   k, op: integer;
begin
   pedge[cur] := nedge + 1;
   k := 0;
   while k < top do begin
      op := m.code[k];
      if (op = xcall) or (op = xcallx) then
         addedge(m.code[k + words[op]])
      else if op = xlap then addedge(-m.code[k + 1])
      else if op = xrtr then addedge(-gfix - 1);
      k := k + 1 + words[op]
   end;
   nedge := nedge + 1;
   edge[nedge] := 0
end;

{ --------------------------------------------------------- reading }

procedure endroutine;
var
   i, j: integer;
begin
   if cur = 0 then full(9);
   for i := 1 to nlab do
      if labpos[i] < 0 then full(10);
   for i := 1 to ngoto do
      if gotortn[i] = 0 then
         for j := 1 to nlab do
            if labid[j] = gotolab[i] then begin
               labout[j] := i;
               gotortn[i] := cur
            end;
   simplify;
   edges;
   if pid[cur] = 0 then begin             { the program: the last one }
      psize[cur] := 1;
      use(cur);
      if usereal then begin
         { the first thing it does is to make the reals' part ready }
         if top + 2 > codemax then full(11);
         for i := top - 1 downto 0 do m.code[i + 2] := m.code[i];
         m.code[0] := xrt;
         m.code[1] := rrfix;
         top := top + 2;
         for i := 1 to nord do
            labpos[laborder[i]] := labpos[laborder[i]] + 2;
         for i := 2 to nline do lnpos[i] := lnpos[i] + 2
      end
   end;
   shorten;
   strings;
   layout;
   for i := 1 to nlab do
      if labout[i] <> 0 then gotooff[labout[i]] := laboff[i];
   putout;
   nproc := nproc + 1;
   porder[nproc] := cur;
   for i := 1 to nstat do
      if grtn[i] = serial then gadr[i] := 0;
   serial := serial + 1;
   ctop := 0;
   cur := 0;
   nlab := 0;
   nord := 0;
   nline := 0;
   top := 0;
   for i := 0 to hashmax do labhead[i] := 0
end;

{ the program's text, or what it uses of the library }
procedure readtext(var f: text; islib: boolean);
var
   n, k, op, i, g, data: integer;
   w: name;
   c: char;
   skip, isrt: boolean;
   x: doublerec;

procedure putconst(v: integer);
begin
   if data = 0 then full(12);
   write(consts, chr(v));
   gsize[data] := gsize[data] + 1;
   if gadr[data] > 0 then
      if ctop = constmax then gadr[data] := 0
      else begin
         ctop := ctop + 1;
         cbuf[ctop] := chr(v)
      end
end;

procedure emit(v: integer);
begin
   if top = codemax then full(11);
   m.code[top] := v;
   top := top + 1
end;

procedure number;
var
   c: char;
begin
   c := f^;
   if (c < '0') and (c <> '-') or (c > '9') then full(13);
   read(f, n)
end;

procedure instruction;
var
   i, have, want: integer;
begin
   op := findmnem(w, kop);
   isrt := op = xrt;
   if op < 0 then full(14);
   if cur = 0 then full(15);
   k := 0;
   if nline > 0 then k := lnval[nline];
   if (nline = 0) or (k <> line) then begin
      if nline = linemax then full(16);
      nline := nline + 1;
      lnpos[nline] := top;
      lnval[nline] := line
   end;
   if isrt then begin
      get(f);
      w := blank;
      k := 0;
      while (f^ > ' ') and (k < 8) do begin
         k := k + 1;
         w[k] := f^;
         get(f)
      end;
      n := findmnem(w, krt);
      if n < 0 then begin
         n := findmnem(w, krr);
         op := xrtr
      end;
      if n < 0 then begin
         n := findmnem(w, kmath);
         op := xcall;
         if n >= 0 then begin
            n := rtn(n);
            math := true
         end
      end;
      if n < 0 then full(17);
      emit(op);
      emit(n)
   end else begin
      emit(op);
      want := words[op];
      if (op = xlag) or (op = xadpw) then want := 1;
      if op = xadpw then emit(0);
      have := 0;
      while have < want do begin
         if eoln(f) then full(18);
         get(f);                          { the blank or the comma }
         c := f^;
         if c = 'G' then begin
            get(f);
            number;
            emit(stat(n))
         end else if c = 'L' then begin
            get(f);
            number;
            if op = xgoto then begin
               { all that go to one label share its place: endroutine
                 can give a label only one }
               i := 1;
               while (i <= ngoto) and ((gotolab[i] <> n) or (gotortn[i] <> 0)) do i := i + 1;
               if i > ngoto then begin
                  if ngoto = gotomax then full(19);
                  ngoto := i;
                  gotolab[i] := n;
                  gotortn[i] := 0
               end;
               emit(i)
            end else emit(lab(n))
         end else if c = 'P' then begin
            get(f);
            number;
            n := rtn(n);
            if op = xlap then
               if pdesc[n] < 0 then begin
                  if ndesc = descmax then full(20);
                  ndesc := ndesc + 1;
                  desc[ndesc] := n;
                  pdesc[n] := 0
               end;
            emit(n)
         end else begin
            number;
            emit(n)
         end;
         have := have + 1
      end;
      if op = xlag then emit(0)
   end;
   if not eoln(f) then full(21)
end;

begin
   skip := islib;
   data := 0;
   while not eof(f) do begin
      if eoln(f) then c := ' ' else c := f^;
      if (c = 'L') and not skip then begin
         get(f);
         number;
         i := lab(n);
         labpos[i] := top;
         nord := nord + 1;
         laborder[nord] := i
      end else if c = '*' then begin
         for i := 1 to 6 do if not eoln(f) then get(f);
         if f^ in ['0'..'9'] then begin
            number;
            done := n = 0
         end
      end else if c = ' ' then begin
         repeat                 { at a line's end f^ is a blank too }
            get(f)
         until (f^ <> ' ') or eoln(f);
         if not eoln(f) then begin
            w := blank;
            k := 0;
            c := f^;
            while (c > ' ') and (k < 8) do begin
               k := k + 1;
               w[k] := c;
               get(f);
               c := f^
            end;
            if w = 'line    ' then read(f, line)
            else if w = 'proc    ' then begin
               get(f);
               get(f);
               number;
               if islib then skip := not known(n);
               if not skip then begin
                  if (n >= libfirst) and not islib then full(22);
                  cur := rtn(n)
               end
            end else if skip then { nothing }
            else if w = 'endp    ' then begin
               get(f);
               number;
               pframe[cur] := n;
               endroutine;
               data := 0;
               if islib then skip := true
            end else if w = 'bss     ' then begin
               get(f);
               get(f);
               number;
               g := stat(n);
               get(f);
               number;
               gsize[g] := n;
               if vfirst = 0 then vfirst := g else glist[vlast] := g;
               vlast := g
            end else if w = 'data    ' then begin
               get(f);
               get(f);
               number;
               data := stat(n);
               grtn[data] := serial;
               gadr[data] := ctop + 1;
               if cfirst = 0 then cfirst := data
               else glist[clast] := data;
               clast := data
            end else if w = 'byte    ' then
               repeat
                  get(f);
                  number;
                  putconst(n)
               until f^ <> ','
            else if w = 'real    ' then begin
               read(f, x.r);
               for i := 0 to 7 do
                  if bigend then putconst(x.b[i]) else putconst(x.b[7 - i])
            end else instruction
         end
      end;
      readln(f)
   end;
   if cur <> 0 then full(23)
end;

{ ------------------------------------------- pages and addresses }

{ routine r's fixes and lines read, and done if it is in page p (or
  p < 0: what they need marked as used) }
procedure fixup(r, p: integer; var nlines: integer);
var
   kind, off, add, v, hi, lo: integer;
   here: boolean;

procedure put2(v: integer);
begin
   bytesof(v, hi, lo);
   m.page[off] := chr(hi);
   m.page[off + 1] := chr(lo)
end;

begin
   here := false;
   if p >= 0 then
      if pstate[r] <> 0 then here := ppage[r] = p;
   read(fixes, kind, off, add);
   while kind <> 0 do begin
      if p < 0 then begin
         if (pstate[r] <> 0) and (kind > 0) and (kind < gfix) then
            gadr[kind] := 1
      end else if here then begin
         off := off + pbase[r];
         if kind >= gfix then put2(rradr[kind - gfix])
         else if kind > 0 then put2(wadd(gadr[kind], add))
         else if kind < -2 * gfix then put2(pdesc[-2 * gfix - kind])
         else begin
            if kind < -gfix then begin
               kind := -gfix - kind;
               v := gotortn[kind];
               add := gotooff[kind]
            end else v := -kind;
            m.page[off] := chr(ppage[v]);
            off := off + 1;
            put2(pbase[v] + add)
         end
      end;
      read(fixes, kind, off, add)
   end;
   read(fixes, off, v);
   while off <> 0 do begin
      if (p < 0) and (pstate[r] <> 0) then nlines := nlines + 1
      else if here then write(lines, p, pbase[r] + off, v);
      read(fixes, off, v)
   end
end;

{ the first page with room for routine r }
procedure place(r: integer);
var
   k: integer;
begin
   k := 0;
   while pagelen[k] + psize[r] > pagesize do k := k + 1;
   if k >= npage then begin
      if k = pagemax then full(24);
      npage := k + 1;
      pagelen[npage] := 0
   end;
   ppage[r] := k;
   pbase[r] := pagelen[k];
   pagelen[k] := pagelen[k] + psize[r]
end;

{ the stack that the longest chain of calls from r takes, each routine
  once in it }
function depth(r: integer): integer;
var
   k, d, e: integer;
begin
   if pstate[r] = 3 then depth := pdepth[r]
   else if pstate[r] = 2 then depth := 0
   else begin
      pstate[r] := 2;
      d := 0;
      k := pedge[r];
      while edge[k] <> 0 do begin
         if edge[k] > 0 then begin
            e := depth(edge[k]);
            if ubelow(d, e) then d := e
         end;
         k := k + 1
      end;
      pstate[r] := 3;
      pdepth[r] := uadd(uadd(d, pframe[r]), 24);
      depth := pdepth[r]
   end
end;

procedure wbyte(v: integer);
begin
   write(obj, chr(v))
end;

procedure wword(v: integer);
var
   hi, lo: integer;
begin
   bytesof(v, hi, lo);
   write(obj, chr(hi), chr(lo))
end;

{ a run-time error's text, txt }
procedure wtext;
var
   i, n: integer;
begin
   n := 40;
   while txt[n] = ' ' do n := n - 1;
   for i := 1 to n do write(obj, txt[i]);
   write(obj, chr(13))
end;
