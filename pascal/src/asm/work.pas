procedure setup;
var
   i, k, w, s: integer;
   x: doublerec;
begin
   blank := '        ';
   for i := 0 to hashmax do begin
      mnhead[i] := 0;
      labhead[i] := 0;
      phead[i] := 0;
      ghead[i] := 0
   end;
   nmnem := 0;
   optable;
   mnemonics;
   routines;
   for i := 0 to nops - 1 do begin
      w := 0;
      s := 1;
      isjump[i] := false;
      for k := 1 to 4 do
         case spec[i][k] of
            ' ': ;
            'b', 'u', 's': begin
               w := w + 1;
               s := s + 1
            end;
            'w', 'g': begin
               w := w + 1;
               s := s + 2
            end;
            'r', 'R': begin
               w := w + 1;
               s := s + 1 + ord(spec[i][k] = 'R');
               isjump[i] := true
            end;
            'p': begin
               w := w + 1;
               s := s + 3
            end;
            'h': begin
               w := w + 2;
               s := s + 2
            end
         end;
      words[i] := w;
      opsize[i] := s;
      isend[i] := false
   end;
   words[xlag] := 2;
   words[xlap] := 1;
   words[xlac] := 2;
   isend[xjmpw] := true;
   isend[xretw] := true;
   isend[xretfw] := true;
   isend[xretrw] := true;
   isend[xgoto] := true;
   isend[xerr] := true;
   nlab := 0;
   nord := 0;
   nline := 0;
   line := 0;
   nrtn := 0;
   nproc := 0;
   serial := 1;
   nedge := 0;
   nstat := 0;
   cfirst := 0;
   vfirst := 0;
   ndesc := 0;
   clast := 0;
   vlast := 0;
   ctop := 0;
   ngoto := 0;
   top := 0;
   cur := 0;
   done := false;
   usereal := false;
   math := false;
   x.r := 1.5;
   bigend := x.b[0] <> 0
end;

{ routine number n's index }
function rtn(n: integer): integer;
var
   i, h: integer;
   found: boolean;
begin
   h := n mod (hashmax + 1);
   i := phead[h];
   found := false;
   while (i <> 0) and not found do
      if pid[i] = n then found := true else i := pnext[i];
   if not found then begin
      if nrtn = rtnmax then full(2);
      nrtn := nrtn + 1;
      i := nrtn;
      pid[i] := n;
      pnext[i] := phead[h];
      phead[h] := i;
      psize[i] := 0;
      pdesc[i] := -1;
      pstate[i] := 0
   end;
   rtn := i
end;

{ is there a routine number n yet }
function known(n: integer): boolean;
var
   i: integer;
begin
   i := phead[n mod (hashmax + 1)];
   while (i > 0) do
      if pid[i] = n then i := -1 else i := pnext[i];
   known := i < 0
end;

{ static storage n's index }
function stat(n: integer): integer;
var
   i, h: integer;
   found: boolean;
begin
   h := n mod (hashmax + 1);
   i := ghead[h];
   found := false;
   while (i <> 0) and not found do
      if gid[i] = n then found := true else i := gnext[i];
   if not found then begin
      if nstat = statmax then full(3);
      nstat := nstat + 1;
      i := nstat;
      gid[i] := n;
      gnext[i] := ghead[h];
      ghead[h] := i;
      gsize[i] := 0;
      gadr[i] := 0;
      glist[i] := 0;
      grtn[i] := -1
   end;
   stat := i
end;

{ label n's index in this routine }
function lab(n: integer): integer;
var
   i, h: integer;
   found: boolean;
begin
   h := n mod (hashmax + 1);
   i := labhead[h];
   found := false;
   while (i <> 0) and not found do
      if labid[i] = n then found := true else i := labnext[i];
   if not found then begin
      if nlab = labmax then full(4);
      nlab := nlab + 1;
      i := nlab;
      labid[i] := n;
      labnext[i] := labhead[h];
      labhead[h] := i;
      labpos[i] := -1;
      labout[i] := 0;
      labpend[i] := false
   end;
   lab := i
end;

{ --------------------------------------------- a routine made simpler }

{ the first of the labels, in order, that is at k or after it }
function labelfrom(k: integer): integer;
var
   lo, hi, mid: integer;
begin
   lo := 1;
   hi := nord + 1;
   while lo < hi do begin
      mid := (lo + hi) div 2;
      if labpos[laborder[mid]] < k then lo := mid + 1 else hi := mid
   end;
   labelfrom := lo
end;

{ a label at instruction k }
function labelat(k: integer): integer;
var
   i, j, l: integer;
begin
   i := labelfrom(k);
   l := 0;
   if i <= nord then
      if labpos[laborder[i]] = k then l := laborder[i];
   if l = 0 then begin
      if nlab = labmax then full(4);
      nlab := nlab + 1;
      l := nlab;
      labid[l] := -1;
      labpos[l] := k;
      labout[l] := 0;
      labpend[l] := false;
      for j := nord downto i do laborder[j + 1] := laborder[j];
      nord := nord + 1;
      laborder[i] := l
   end;
   labelat := l
end;

{ from k, with the constant c on top if has: where it ends, and whether
  the constant is there still, and which }
procedure follow(var k: integer; var has: boolean; var c: integer);
var
   near, op: integer;
begin
   near := 40;
   while (near > 0) and (k < top) do begin
      near := near - 1;
      op := m.code[k];
      if op = xjmpw then k := labpos[m.code[k + 1]]
      else if not has then near := 0
      else if op = xjfw then begin
         if c <> 0 then k := k + 2 else k := labpos[m.code[k + 1]];
         has := false
      end else if op = xjfkw then
         if c <> 0 then begin
            k := k + 2;
            has := false
         end else k := labpos[m.code[k + 1]]
      else if op = xjtkw then
         if c <> 0 then k := labpos[m.code[k + 1]]
         else begin
            k := k + 2;
            has := false
         end
      else if (op = xnot) and ((c = 0) or (c = 1)) then begin
         k := k + 1;
         c := 1 - c
      end else near := 0
   end
end;

{ conditions that are constant decided, jumps to jumps shortened; was
  there any }
function decided: boolean;
var
   k, j, c, op, t: integer;
   has, some: boolean;
begin
   some := false;
   k := 0;
   while k < top do begin
      op := m.code[k];
      if op = xconw then begin
         j := k + 2;
         c := m.code[k + 1];
         has := true;
         follow(j, has, c);
         if not has and (j <> k + 2) then begin
            m.code[k] := xjmpw;
            m.code[k + 1] := labelat(j);
            some := true
         end
      end else if (op = xjmpw) or (op = xjfw) then begin
         t := labpos[m.code[k + 1]];
         j := t;
         has := false;
         follow(j, has, c);
         if j <> t then begin
            m.code[k + 1] := labelat(j);
            some := true
         end
      end else if (op = xjfkw) or (op = xjtkw) then begin
         t := labpos[m.code[k + 1]];
         j := t;
         has := true;
         c := ord(op = xjtkw);
         follow(j, has, c);
         if has then begin
            if (j <> t) and (c = ord(op = xjtkw)) then begin
               m.code[k + 1] := labelat(j);
               some := true
            end
         end else if op = xjfkw then begin
            m.code[k] := xjfw;
            m.code[k + 1] := labelat(j);
            some := true
         end
      end;
      k := k + 1 + words[op]
   end;
   decided := some
end;

{ marks what can be reached from k }
procedure reach(k: integer);
var
   op: integer;
   go: boolean;
begin
   go := true;
   while go and (k < top) do begin
      op := m.code[k];
      if op >= mark then go := false
      else begin
         m.code[k] := op + mark;
         if isjump[op] then labpend[m.code[k + words[op]]] := true;
         if isend[op] then go := false
         else if op = xrt then
            go := (m.code[k + 1] <> rdone) and (m.code[k + 1] <> rhalt);
         k := k + 1 + words[op]
      end
   end
end;

{ takes out what cannot be reached, and jumps to the next instruction;
  was there any }
function swept: boolean;
var
   i, k, j, w, t, op, li, lo, now, new, nextlab: integer;
   some: boolean;
begin
   for i := 1 to nlab do labpend[i] := labout[i] <> 0;
   reach(0);
   repeat
      some := false;
      for i := 1 to nord do
         if labpend[laborder[i]] then begin
            labpend[laborder[i]] := false;
            k := labpos[laborder[i]];
            if k < top then
               if m.code[k] < mark then begin
                  reach(k);
                  some := true
               end
         end
   until not some;
   k := 0;
   some := false;
   while k < top do begin
      op := m.code[k];
      if op = xjmpw + mark then begin
         t := labpos[m.code[k + 1]];
         if t > k then begin
            j := k + 2;
            while (j < t) and (m.code[j] < mark) do
               j := j + 1 + words[m.code[j]];
            if j = t then begin
               m.code[k] := xjmpw;
               some := true
            end
         end
      end else if op < mark then some := true;
      k := k + 1 + words[m.code[k] mod mark]
   end;
   k := 0;
   w := 0;
   i := 1;                    { the labels }
   li := 1;                   { the lines, and those kept }
   lo := 0;
   now := 0;
   new := 0;
   nextlab := top;
   if nord > 0 then nextlab := labpos[laborder[1]];
   while k < top do begin
      while nextlab = k do begin
         labpos[laborder[i]] := w;
         i := i + 1;
         if i <= nord then nextlab := labpos[laborder[i]]
         else nextlab := -1
      end;
      if li <= nline then
         if lnpos[li] = k then begin
            now := lnval[li];
            li := li + 1
         end;
      op := m.code[k];
      if op >= mark then begin
         op := op - mark;
         if now <> new then begin
            lo := lo + 1;
            lnpos[lo] := w;
            lnval[lo] := now;
            new := now
         end;
         m.code[w] := op;
         for j := 1 to words[op] do m.code[w + j] := m.code[k + j];
         w := w + 1 + words[op]
      end;
      k := k + 1 + words[op]
   end;
   while i <= nord do begin
      labpos[laborder[i]] := w;
      i := i + 1
   end;
   nline := lo;
   top := w;
   swept := some
end;

{ forgets the labels that nothing goes to }
procedure droplabels;
var
   i, k, n, op: integer;
begin
   for i := 1 to nlab do labpend[i] := labout[i] <> 0;
   k := 0;
   while k < top do begin
      op := m.code[k];
      if isjump[op] then labpend[m.code[k + words[op]]] := true;
      k := k + 1 + words[op]
   end;
   n := 0;
   for i := 1 to nord do
      if labpend[laborder[i]] then begin
         n := n + 1;
         laborder[n] := laborder[i]
      end;
   nord := n
end;

procedure simplify;
var
   a, b: boolean;
begin
   repeat
      a := decided;
      b := swept
   until not a and not b;
   droplabels
end;

{ ------------------------------------------------- instructions fused }

{ hi - lo + 1 as 0..65535 in 16 bits; 65536 is 65535 }
function count(lo, hi: integer): integer;
var
   c: integer;
begin
   if lo = -word - 1 then c := wadd(wadd(hi, word), 1)
   else c := wadd(hi, -lo);
   if c = -1 then count := -1 else count := wadd(c, 1)
end;

{ one or two instructions that do what several do are made of them, where
  no label is in between }
procedure shorten;
var
   k, w, i, j, e, li, lo, now: integer;
   n: integer;                            { those since the last label }
   at, ln: array [1..stkmax] of integer;
   c, cl, rl: integer;                    { this one, its line }
   a: array [1..4] of integer;
   rest, more, fused: boolean;

function near(v: integer): boolean;
begin
   near := (v >= -128) and (v <= 127)
end;

{ the last d + 1 with this one are one: c, with the line of the first }
procedure into(op, d: integer);
begin
   n := n - d;
   cl := ln[n + 1];
   w := at[n + 1];
   while (lo > 0) and (w <= lnpos[lo]) do lo := lo - 1;
   c := op;
   fused := true
end;

{ an offset added to p's; of ldo with one, ldo without is left to do }
procedure made(p: integer);
var
   ldo: boolean;
begin
   ldo := c = xldo;
   into(p, 1);
   if ldo then begin
      rest := true;
      rl := cl
   end
end;

procedure try;
var
   p, q, pp, qq, t, i: integer;
begin
   pp := at[n];
   p := m.code[pp];
   q := -1;
   qq := 0;
   if n > 1 then begin
      qq := at[n - 1];
      q := m.code[qq]
   end;
   if c = xjfw then begin
      if (p >= xeq) and (p <= xge) then
         if q = xconw then begin
            a[2] := a[1];
            a[1] := m.code[qq + 1];
            into(p - xeq + xjieq, 2)
         end else
            into(p - xeq + xjeq, 1)
   end else if (c = xadd) or (c = xsub) then begin
      if p = xldlw then begin
         if near(m.code[pp + 1]) then begin
            a[1] := m.code[pp + 1];
            if c = xadd then into(xaddl, 1) else into(xsubl, 1)
         end
      end else if p = xldg then begin
         a[1] := m.code[pp + 1];
         if c = xadd then into(xaddg, 1) else into(xsubg, 1)
      end
   end else if c = xstlw then begin
      if near(a[1]) then
         if (p = xadiw) and (q = xldlw) and (m.code[qq + 1] = a[1]) then
         begin
            a[2] := m.code[pp + 1];
            into(xincl, 2)
         end else if p = xconw then begin
            a[2] := m.code[pp + 1];
            into(xsil, 1)
         end else if p = xldlw then
            if near(m.code[pp + 1]) then begin
               a[2] := a[1];
               a[1] := m.code[pp + 1];
               into(xmvl, 1)
            end
   end else if c = xstg then begin
      if (p = xadiw) and (q = xldg) and (m.code[qq + 1] = a[1]) then begin
         a[2] := m.code[pp + 1];
         into(xincg, 2)
      end else if p = xconw then begin
         a[2] := m.code[pp + 1];
         into(xsig, 1)
      end else if p = xldg then begin
         a[2] := a[1];
         a[1] := m.code[pp + 1];
         into(xmvg, 1)
      end
   end else if c = xldlw then begin
      if p = xstlw then
         if (m.code[pp + 1] = a[1]) and near(a[1]) then into(xtel, 1)
   end else if c = xldg then begin
      if p = xstg then
         if m.code[pp + 1] = a[1] then into(xteg, 1)
   end else if c = xaddp then begin
      if (p = xlag) or (p = xlax) then begin
         a[1] := m.code[pp + 1];
         a[2] := m.code[pp + 2];
         if p = xlag then into(xadpw, 1) else into(xadx, 1)
      end else if p = xlalw then begin
         a[1] := m.code[pp + 1];
         into(xadl, 1)
      end
   end else if (c = xadpw) and (a[1] <> 0) then begin
      if p = xidxw then
         if (m.code[pp + 3] = 1) or (m.code[pp + 3] = 2) then begin
            a[3] := a[1];
            a[4] := a[2];
            a[1] := m.code[pp + 1];
            a[2] := count(a[1], m.code[pp + 2]);
            into(xixg1 + m.code[pp + 3] - 1, 1)
         end
   end else if (c = xadpw) or (c = xldo) and (a[1] <> 0) then begin
      if c = xldo then t := a[1] else t := a[2];
      if (p = xadpw) or (p = xixg1) or (p = xixg2) then begin
         for i := 1 to words[p] do a[i] := m.code[pp + i];
         a[words[p]] := wadd(a[words[p]], t);
         made(p)
      end else if (p = xadl) or (p = xadx) then begin
         i := m.code[pp + words[p]];
         if (i >= 0) and (t <= word - i) or (i < 0) and (t >= -word - 1 - i)
         then begin
            if p = xadx then a[1] := m.code[pp + 1];
            a[words[p]] := i + t;
            made(p)
         end
      end
   end else if c = xldo then begin
      if p = xadpw then begin
         a[1] := m.code[pp + 1];
         a[2] := m.code[pp + 2];
         into(xldag, 1)
      end
   end else if c = xsto then
      if p = xconw then begin
         a[2] := m.code[pp + 1];
         into(xstic, 1)
      end
end;

begin
   k := 0;
   w := 0;
   n := 0;
   j := 1;
   li := 1;
   lo := 0;
   now := 0;
   rl := 0;
   if nord > 0 then i := labpos[laborder[1]] else i := top;
   while k < top do begin
      if i = k then begin
         n := 0;
         more := true;
         while more do begin
            labpos[laborder[j]] := w;
            j := j + 1;
            if j > nord then more := false
            else more := labpos[laborder[j]] = k
         end;
         if j <= nord then i := labpos[laborder[j]] else i := top;
      end;
      if li <= nline then
         if lnpos[li] = k then begin
            now := lnval[li];
            li := li + 1
         end;
      c := m.code[k];
      cl := now;
      for e := 1 to words[c] do a[e] := m.code[k + e];
      k := k + 1 + words[c];
      rest := false;
      repeat
         repeat
            fused := false;
            if n > 0 then try
         until not fused;
         { it goes out }
         if n = stkmax then begin
            for e := 1 to stkmax div 2 do begin
               at[e] := at[e + stkmax div 2];
               ln[e] := ln[e + stkmax div 2]
            end;
            n := stkmax div 2
         end;
         n := n + 1;
         at[n] := w;
         ln[n] := cl;
         more := true;
         if lo > 0 then more := lnval[lo] <> cl;
         if more then begin
            lo := lo + 1;
            lnpos[lo] := w;
            lnval[lo] := cl
         end;
         m.code[w] := c;
         for e := 1 to words[c] do m.code[w + e] := a[e];
         w := w + 1 + words[c];
         more := rest;
         if rest then begin
            rest := false;
            c := xldo;
            a[1] := 0;
            cl := rl
         end
      until not more
   end;
   while j <= nord do begin
      labpos[laborder[j]] := w;
      j := j + 1
   end;
   nline := lo;
   top := w
end;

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
