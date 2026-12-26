
procedure setup;
var
   i, k, w, s: integer;
   x: doublerec;
begin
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
            'b', 'u': begin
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
            's', 'h': begin
               w := w + 2;
               s := s + 2
            end
         end;
      words[i] := w;
      opsize[i] := s;
      isend[i] := false;
      varies[i] := false
   end;
   words[xlag] := 2;
   words[xstm] := 3;
   words[xref] := 2;
   opsize[xlag] := 3;
   opsize[xstm] := 0;
   opsize[xref] := 3;
   varies[xlits] := true;
   varies[xconw] := true;
   varies[xldlw] := true;
   varies[xstlw] := true;
   varies[xlalw] := true;
   varies[xretw] := true;
   varies[xretfw] := true;
   varies[xldo] := true;
   varies[xsto] := true;
   varies[xidxw] := true;
   varies[xjmpw] := true;
   varies[xjfw] := true;
   isend[xjmpw] := true;
   isend[xretw] := true;
   isend[xretfw] := true;
   isend[xretsub] := true;
   nlab := 0;
   nord := 0;
   nline := 0;
   line := 0;
   nrtn := 0;
   npiece := 0;
   nedge := 0;
   nstat := 0;
   vfirst := 0;
   vlast := 0;
   nhand := 0;
   nrest := 0;
   nchunk := 0;
   litlen := 0;
   top := 0;
   cur := 0;
   done := false;
   marked := false;
   recursive := false;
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
      pfirst[i] := 0;
      plibs[i] := 0;
      pstate[i] := 0
   end;
   rtn := i
end;

{ static storage n's index; one with an offset has its own }
function stat(n, off: integer): integer;
var
   i, h: integer;
   found: boolean;
begin
   h := n mod (hashmax + 1);
   i := ghead[h];
   found := false;
   while (i <> 0) and not found do begin
      if gid[i] = n then
         if galias[i] then found := (off <> 0) and (gsize[i] = off)
         else found := off = 0;
      if not found then i := gnext[i]
   end;
   if not found then begin
      if nstat = statmax then full(3);
      nstat := nstat + 1;
      i := nstat;
      gid[i] := n;
      gnext[i] := ghead[h];
      ghead[h] := i;
      gsize[i] := off;
      gadr[i] := 0;
      glist[i] := 0;
      galias[i] := off <> 0;
      if off <> 0 then begin
         h := stat(n, 0);
         glist[i] := h
      end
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
      if labid[i] = n then found := true else i := labvia[i];
   if not found then begin
      if nlab = labmax then full(4);
      nlab := nlab + 1;
      i := nlab;
      labid[i] := n;
      labvia[i] := labhead[h];
      labhead[h] := i;
      labpos[i] := -1;
      labout[i] := 0;
      labpend[i] := false
   end;
   lab := i
end;

{ ON ERROR's label n }
function hand(n: integer): integer;
var
   i: integer;
begin
   if nhand = handmax then full(19);
   hlab[nhand + 1] := n;
   i := 1;
   while hlab[i] <> n do i := i + 1;
   if i > nhand then begin
      nhand := i;
      hpiece[i] := 0
   end;
   hand := i
end;

{ marks what can be reached from k.  owed: RESUME NEXT can go on at the next
  statement, whatever is in between }
procedure reach(k: integer);
var
   op: integer;
   go, owed: boolean;
begin
   owed := false;
   repeat
      go := true;
      while go and (k < top) do begin
         op := m.code[k];
         if op >= mark then go := false
         else begin
            m.code[k] := op + mark;
            if op = xstm then begin
               owed := m.code[k + 2] = 0;
               if m.code[k + 1] > 0 then labpend[m.code[k + 1]] := true;
               if m.code[k + 2] > 0 then labpend[m.code[k + 2]] := true
            end else if isjump[op] then
               labpend[m.code[k + words[op]]] := true
            else if op = xrt then go := m.code[k + 1] <> rdone;
            if isend[op] then go := false;
            k := k + 1 + words[op]
         end
      end;
      if owed then begin
         owed := false;
         go := true;
         while go and (k < top) do begin
            op := m.code[k] mod mark;
            if op = xstm then go := false else k := k + 1 + words[op]
         end;
         go := true
      end
   until (k >= top) or not go or (m.code[k] >= mark)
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
      if isjump[op] then labpend[m.code[k + words[op]]] := true
      else if op = xstm then
         for i := 1 to 2 do
            if m.code[k + i] > 0 then labpend[m.code[k + i]] := true;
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

