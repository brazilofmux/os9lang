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
