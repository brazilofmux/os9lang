{ shared by pasm and BASIC's bcasm: a routine's instructions made simpler and fewer.
  reach and droplabels are not here: BASIC's know of statements }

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

