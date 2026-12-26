{ the same with its branch long, or for a statement what it needs in the
  table at the page's end, at the most }
function longroom(k: integer): integer;
var
   op: integer;
begin
   op := m.code[k];
   if (op = xjmpw) or (op = xjfw) then longroom := 3
   else if op = xstm then longroom := 10
   else longroom := room(k)
end;

{ ------------------------------------------------------------- pieces }

{ in the piece with the code from i up to j: is place p outside }
function outside(p, i, j: integer): boolean;
begin
   outside := (p < i) or (p > j) or (p = j) and (j < top)
end;

{ the piece needs a far to place p }
procedure via(p: integer);
var
   l: integer;
begin
   l := laborder[labelfrom(p)];
   if labvia[l] = 0 then begin
      if nvia = viamax then full(27);
      nvia := nvia + 1;
      vialab[nvia] := l;
      labvia[l] := nvia
   end
end;

procedure novias;
var
   i: integer;
begin
   for i := 1 to nvia do labvia[vialab[i]] := 0;
   nvia := 0
end;

{ its fars: to what comes after it, and one for each place outside }
procedure vias(i, j: integer);
var
   k, op, p: integer;
begin
   if j < top then via(j);
   k := i;
   while k < j do begin
      op := m.code[k] mod mark;
      if isjump[op] then begin
         p := labpos[m.code[k + words[op]]];
         if outside(p, i, j) then via(p)
      end;
      k := k + 1 + words[op]
   end
end;

{ label l's place in this piece, or its far's }
function dest(l, i, j: integer): integer;
begin
   if outside(labpos[l], i, j) then
      dest := codeend + 4 * (labvia[laborder[labelfrom(labpos[l])]] - 1)
   else dest := labid[l]
end;

{ the code from i up to j is a piece: its size, every branch short that
  can be }
procedure piece(i, j: integer);
var
   k, op, off, n, first, nextlab, d, tab: integer;
   again, open: boolean;
begin
   if npiece = piecemax then full(27);
   npiece := npiece + 1;
   if pfirst[cur] = 0 then pfirst[cur] := npiece;
   pcfrom[npiece] := i;
   pcrtn[npiece] := cur;
   vias(i, j);
   first := labelfrom(i);
   repeat
      off := 0;
      if i = 0 then off := 2;
      k := i;
      n := first;
      nextlab := -1;
      if n <= nord then nextlab := labpos[laborder[n]];
      while k < j do begin
         while nextlab = k do begin
            labid[laborder[n]] := off;
            labpiece[laborder[n]] := npiece;
            n := n + 1;
            if n <= nord then nextlab := labpos[laborder[n]]
            else nextlab := -1
         end;
         off := off + room(k);
         k := k + 1 + words[m.code[k] mod mark]
      end;
      if j = top then
         for n := n to nord do begin
            labid[laborder[n]] := off;
            labpiece[laborder[n]] := npiece
         end;
      codeend := off;
      pcsize[npiece] := off + 4 * nvia;
      again := false;
      if i = 0 then off := 2 else off := 0;
      k := i;
      while k < j do begin
         op := m.code[k];
         off := off + room(k);
         if (op = xjmpw) or (op = xjfw) then begin
            d := dest(m.code[k + 1], i, j) - (off - 1);
            if (d < -128) or (d > 127) then begin
               m.code[k] := op + mark;
               again := true
            end
         end;
         k := k + 1 + words[op mod mark]
      end
   until not again;
   tab := 0;
   if marked then begin
      tab := 7;
      open := false;
      k := i;
      while k < j do begin
         op := m.code[k] mod mark;
         if op = xstm then begin
            open := m.code[k + 2] = 0;
            tab := tab + 2 + 3 * ord(m.code[k + 1] <> 0) + 3 * ord(not open)
                   + 2 * ord(m.code[k + 3] <> 0)
         end;
         k := k + 1 + words[op]
      end;
      if open then tab := tab + 3
   end;
   pctab[npiece] := tab;
   if pcsize[npiece] + tab > pagesize then full(7);
   novias
end;

{ where to cut the code from i on, so that a piece fits and few branches
  cross; or top, if it need not be }
function cutat(i, limit: integer): integer;
var
   k, op, size, next, p, q, best, sum, ln, ncand: integer;
   over, good: boolean;
   cand, cross: array [1..candmax] of integer;

{ the first candidate after place p }
function after(p: integer): integer;
var
   lo, hi, mid: integer;
begin
   lo := 1;
   hi := ncand + 1;
   while lo < hi do begin
      mid := (lo + hi) div 2;
      if cand[mid] <= p then lo := mid + 1 else hi := mid
   end;
   after := lo
end;

{ do the lines change at k }
function newline(k: integer): boolean;
begin
   while (ln < nline) and (lnpos[ln] < k) do ln := ln + 1;
   newline := lnpos[ln] = k
end;

begin
   size := 6;                             { as if all branches were long }
   k := i;
   ln := 1;
   ncand := 0;
   over := false;
   while (k < top) and not over do begin
      op := m.code[k];
      next := k + 1 + words[op];
      if (k > i) and (size > pagesize div 4 * 3) then begin
         if not marked then good := newline(k)
         else if op <> xstm then good := false
         else if m.code[k + 2] < 0 then good := false
         else good := not newline(next);
         if good then begin
            if ncand = candmax then full(16);
            ncand := ncand + 1;
            cand[ncand] := k;
            cross[ncand] := 0
         end
      end;
      size := size + longroom(k);
      if isjump[op] then begin
         p := labpos[m.code[k + words[op]]];
         if (p < i) or (p > k) then via(p)
      end;
      if size + 4 * nvia > limit then over := true else k := next
   end;
   novias;
   if not over then cutat := top
   else begin
      if ncand = 0 then full(5);
      k := 0;
      while k < top do begin
         op := m.code[k] mod mark;
         if isjump[op] then begin
            p := labpos[m.code[k + words[op]]];
            if p < k then begin
               q := after(p);
               p := after(k)
            end else begin
               q := after(k);
               p := after(p)
            end;
            if q <= ncand then cross[q] := cross[q] + 1;
            if p <= ncand then cross[p] := cross[p] - 1
         end;
         k := k + 1 + words[op]
      end;
      sum := 0;
      best := word;
      for k := 1 to ncand do begin
         sum := sum + cross[k];
         if sum <= best then begin
            best := sum;
            q := cand[k]
         end
      end;
      cutat := q
   end
end;

{ the routine in pieces }
procedure layout;
var
   i, j, k, n, size, limit: integer;
begin
   for i := 1 to nlab do labvia[i] := 0;
   nvia := 0;
   limit := pagesize;
   if marked then limit := pagesize - 11;
   size := 2;
   k := 0;
   while (k < top) and (size <= limit) do begin
      size := size + longroom(k);
      k := k + 1 + words[m.code[k]]
   end;
   if size <= limit then piece(0, top)
   else begin
      i := 0;
      repeat
         j := cutat(i, limit);
         if j < top then begin
            n := nlab;
            k := labelat(j);
            if nlab > n then labvia[k] := 0
         end;
         piece(i, j);
         i := j
      until i = top
   end
end;

{ A fix: what goes where, and what is added.  kind is a variable's index;
  gfix and more, a ref..., of number add; -index, a routine's page and
  place; under -gfix, a piece's; atline is not one: line number add. }
procedure fix(kind, off, add: integer);
begin
   write(fixes, kind, off, add)
end;

{ a label's piece and place there, for the table of statements }
procedure place3(l: integer);
begin
   if l > 0 then write(fixes, labpiece[l], labid[l]) else write(fixes, l, 0)
end;

{ a piece's bytes; its fixes, and lines; its statements }
procedure putpiece(pc, from, upto: integer; var litat: integer);
var
   k, off, i, j, v, hi, lo, op, li, last, laststm: integer;
   a: operlist;
   s: operands;
   c: char;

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
   vias(from, upto);
   codeend := pcsize[pc] - 4 * nvia;
   li := 1;
   last := -1;
   off := 0;
   if from = 0 then two(pframe[cur]);
   k := from;
   laststm := -1;
   while k < upto do begin
      if m.code[k] = xstm then laststm := k
      else begin
         while (li < nline) and (lnpos[li + ord(li < nline)] <= k) do
            li := li + 1;
         if lnval[li] <> last then begin
            last := lnval[li];
            fix(atline, off, last)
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
                  'w': two(v);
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
                  'k': begin
                     fix(gfix + v, off, a[j + 1]);
                     two(0);
                     j := j + 1
                  end;
                  'r': begin
                     v := dest(v, from, upto) - off;
                     if v < 0 then v := v + 256;
                     one(v)
                  end;
                  'R': two(dest(v, from, upto) - off);
                  'p': begin
                     fix(-v, off, 0);
                     one(0);
                     two(0)
                  end;
                  's': begin
                     one(v);
                     while litat < a[j + 1] do begin
                        get(lits);
                        litat := litat + 1
                     end;
                     for v := 1 to v do begin
                        read(lits, c);
                        write(bytes, c)
                     end;
                     off := off + a[j];
                     litat := litat + a[j];
                     j := j + 1
                  end
               end;
               j := j + 1
            end
      end;
      k := k + 1 + words[m.code[k] mod mark]
   end;
   for i := 1 to nvia do begin
      one(2 * xfar);
      fix(-gfix - labpiece[vialab[i]], off, labid[vialab[i]]);
      one(0);
      two(0)
   end;
   if off <> pcsize[pc] then full(7);
   fix(0, 0, 0);

   if laststm >= 0 then begin
      off := 0;
      if from = 0 then off := 2;
      k := from;
      while k <= laststm do begin
         op := m.code[k];
         if op = xstm then begin
            write(fixes, off);
            if (k = laststm) and (m.code[k + 2] = 0) then
               if upto < top then place3(vialab[1])
               else write(fixes, pc, off)
            else place3(m.code[k + 2]);
            place3(m.code[k + 1]);
            write(fixes, m.code[k + 3])
         end;
         off := off + room(k);
         k := k + 1 + words[op mod mark]
      end
   end;
   if marked then write(fixes, -1);
   novias
end;

procedure putout;
var
   pc, upto, litat: integer;
begin
   if litlen > 0 then reset(lits);
   litat := 0;
   for pc := pfirst[cur] to npiece do begin
      upto := top;
      if pc < npiece then upto := pcfrom[pc + 1];
      putpiece(pc, pcfrom[pc], upto, litat)
   end
end;

{ ---------------------------------------------- which routines are used }

{ whom this routine calls, and the parts of brunlib that it uses }
procedure edges;
var
   k, op, n: integer;
   used: array [0..6] of boolean;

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

begin
   pedge[cur] := nedge + 1;
   for k := 0 to 6 do used[k] := false;
   k := 0;
   while k < top do begin
      op := m.code[k];
      if op = xcall then addedge(m.code[k + 1])
      else if op = xrtl then begin
         used[0] := true;
         n := m.code[k + 1];
         if n >= inmusic then used[6] := true
         else if n >= ingraph2 then begin used[4] := true; used[5] := true end
         else if n >= ingraph then used[4] := true
         else if n >= inextra then used[3] := true
         else if n >= infiles then used[2] := true
         else if n >= indbls then used[1] := true
      end;
      k := k + 1 + words[op]
   end;
   nedge := nedge + 1;
   edge[nedge] := 0;
   plibs[cur] := ord(used[0]) + 2 * ord(used[1]) + 4 * ord(used[2])
                 + 8 * ord(used[3]) + 16 * ord(used[4]) + 32 * ord(used[5]) + 64 * ord(used[6])
end;

{ --------------------------------------------------------- reading }

procedure endroutine;
var
   i, j: integer;
begin
   for i := 1 to nlab do begin
      if labpos[i] < 0 then full(10);
      if pid[cur] = 0 then                { the program, the last one }
         for j := 1 to nhand do
            if hlab[j] = labid[i] then labout[i] := j
   end;
   simplify;
   edges;
   shorten;
   layout;
   for i := 1 to nlab do
      if labout[i] <> 0 then begin
         hpiece[labout[i]] := labpiece[i];
         hoff[labout[i]] := labid[i]
      end;
   putout;
   litlen := 0;
   cur := 0;
   nlab := 0;
   nord := 0;
   nline := 0;
   top := 0;
   for i := 0 to hashmax do labhead[i] := 0
end;

{ what bc wrote: the SUBs, or the program itself, which has all that has an
  order of its own, too: DATA and the storage }
procedure readcode(var f: codefile; ismain: boolean);
var
   n, k, i, g, erl, off, len: integer;
   op: integer;
   c: char;
   fresh, newline, ending, silentop: boolean;
   hi, lo: integer;
   x: doublerec;
   t: array [0..7] of integer;            { a number's mantissa }
   exp: integer;                          { and exponent }
   minus: boolean;
   item: packed array [1..256] of char;

procedure emit(v: integer);
begin
   if top = codemax then full(11);
   m.code[top] := v;
   top := top + 1
end;

procedure con(v: integer);
begin
   emit(xconw);
   emit(v)
end;

{ the next word, into n }
procedure getw;
var
   a, b: char;
begin
   read(f, a, b);
   n := ord(a);
   if n >= 128 then n := n - 256;
   n := n * 256 + ord(b)
end;

{ a number of bytes, and those: into len and item }
procedure getitem;
var
   i: integer;
begin
   read(f, c);
   len := ord(c);
   for i := 1 to len do read(f, item[i])
end;

