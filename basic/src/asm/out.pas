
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
   end else if op = xref then begin
      op := xconw;
      s := 'k   '
   end else begin
      if op = xconw then begin
         if (v = 0) or (v = 1) then op := xc0 + v
         else if (v > 0) and (v <= 255) then op := xconb
      end else if (op = xldlw) or (op = xstlw) or (op = xlalw) or
                  (op = xretw) or (op = xretfw) then begin
         if (v >= -128) and (v <= 127) then op := op - 1
      end else if (op = xldo) or (op = xsto) then begin
         if v = 0 then op := op - 1
      end else if op = xidxw then begin
         a[2] := count(a[1], a[2]);
         if a[3] = 1 then op := xidx1
         else if a[3] = 2 then op := xidx2
         else if (a[2] >= 0) and (a[2] <= 255) and (a[3] >= 0) and
                 (a[3] <= 255) then op := xidxn
      end else if (op = xjmpw) or (op = xjfw) then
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
   else if not varies[op] then room := opsize[op]
   else if (op = xjmpw) or (op = xjfw) then room := 2
   else if op = xlits then room := 2 + m.code[k + 1]
   else if op = xconw then begin
      v := m.code[k + 1];
      if (v < 0) or (v > 255) then room := 3
      else if v > 1 then room := 2
      else room := 1
   end else if (op = xldlw) or (op = xstlw) or (op = xlalw) or
               (op = xretw) or (op = xretfw) then begin
      v := m.code[k + 1];
      if (v >= -128) and (v <= 127) then room := 2 else room := 3
   end else if (op = xldo) or (op = xsto) then
      room := 1 + ord(m.code[k + 1] <> 0)
   else begin                             { xidxw }
      v := m.code[k + 3];
      if (v = 1) or (v = 2) then room := 5
      else begin
         op := count(m.code[k + 1], m.code[k + 2]);
         if (op >= 0) and (op <= 255) and (v >= 0) and (v <= 255) then
            room := 5
         else room := 7
      end
   end
end;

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
   used: array [0..3] of boolean;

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
   for k := 0 to 3 do used[k] := false;
   k := 0;
   while k < top do begin
      op := m.code[k];
      if op = xcall then addedge(m.code[k + 1])
      else if op = xrtl then begin
         used[0] := true;
         n := m.code[k + 1];
         if n >= inextra then used[3] := true
         else if n >= infiles then used[2] := true
         else if n >= indbls then used[1] := true
      end;
      k := k + 1 + words[op]
   end;
   nedge := nedge + 1;
   edge[nedge] := 0;
   plibs[cur] := ord(used[0]) + 2 * ord(used[1]) + 4 * ord(used[2])
                 + 8 * ord(used[3])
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

{ the program's text.  In pass 1 what counts is the routines in it, and
  DATA and the storage; in pass 2 the program itself }
procedure readtext(pass: integer);
var
   n, k, op, i, g, h, erl: integer;
   c: char;
   inner, active, fresh: boolean;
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

procedure number;
var
   c: char;
begin
   c := src^;
   if (c < '0') and (c <> '-') or (c > '9') then full(13);
   read(src, n)
end;

{ the number made of the word that comes next, as mnem has it }
procedure readkey(kind: integer);
begin
   h := kind;
   c := src^;
   while c > ' ' do begin
      h := h mod hashmod * hashmul + ord(c);
      get(src);
      c := src^
   end
end;

{ hi and lo, times n and d more, in 32 bits }
procedure further(n, d: integer);
var
   a, b, i, s: integer;
begin
   a := hi;
   b := lo;
   hi := 0;
   lo := d;
   for i := 1 to n do begin
      s := wadd(lo, b);
      hi := wadd(wadd(hi, a), ord(ubelow(s, lo)));
      lo := s
   end
end;

{ digits, up to 32 bits: into hi and lo }
procedure digits(base: integer);
var
   d: integer;
begin
   hi := 0;
   lo := 0;
   while src^ > ' ' do begin
      c := src^;
      if (c >= '0') and (c <= '9') then d := ord(c) - ord('0')
      else if (c >= 'A') and (c <= 'F') then d := ord(c) - ord('A') + 10
      else d := base;
      if d >= base then full(13);
      if base = 10 then
         if (hi < 0) or (hi > 3276) then full(26);
      further(base, d);
      get(src)
   end
end;

{ &H and &O }
procedure based;
begin
   get(src);
   if src^ = 'H' then begin
      get(src);
      digits(16)
   end else begin
      if src^ = 'O' then get(src);
      digits(8)
   end;
   if minus then begin
      hi := -1 - hi;
      lo := wadd(-1 - lo, 1);
      if lo = 0 then hi := wadd(hi, 1)
   end
end;

{ up to 16 bits of a line's number }
procedure lineno;
begin
   digits(10);
   if hi <> 0 then full(26)
end;

{ t and exp: the first bit of t[0] set }
procedure normal;
var
   i, c, v: integer;
begin
   while t[0] < 128 do begin
      c := 0;
      for i := 7 downto 0 do begin
         v := t[i] * 2 + c;
         c := v div 256;
         t[i] := v mod 256
      end;
      exp := exp - 1
   end
end;

{ a number, by way of a DOUBLE: t, exp and minus.  Is it 0? }
function zero: boolean;
var
   i: integer;
   b: array [0..7] of integer;
   some: boolean;
begin
   get(src);
   minus := src^ = '-';
   if minus then get(src);
   if src^ = '&' then begin
      based;
      x.r := lo;
      if lo < 0 then x.r := x.r + 65536.0;
      x.r := x.r + hi * 65536.0
   end else begin
      if (src^ < '0') or (src^ > '9') then full(13);
      read(src, x.r);
      if minus then x.r := -x.r
   end;
   some := false;
   for i := 0 to 7 do begin
      if bigend then b[i] := x.b[i] else b[i] := x.b[7 - i];
      if (i > 0) and (b[i] <> 0) then some := true
   end;
   minus := b[0] >= 128;
   if minus then b[0] := b[0] - 128;
   if b[0] <> 0 then some := true;
   zero := not some;
   exp := b[0] * 16 + b[1] div 16;
   b[1] := b[1] mod 16;
   if exp > 0 then b[1] := b[1] + 16 else exp := 1;
   for i := 0 to 5 do t[i] := b[i + 1] mod 32 * 8 + b[i + 2] div 32;
   t[6] := b[7] mod 32 * 8;
   t[7] := 0;
   if some then normal
end;

{ that as a SINGLE, rounded as always, to the even one if it is just half
  way: its two words }
procedure single;
var
   i: integer;
   rest, small: boolean;
begin
   exp := exp - 896;
   if exp >= 255 then full(26);
   small := exp <= 0;
   if exp < -24 then begin
      hi := 0;
      lo := 0
   end else begin
      rest := false;
      while exp <= 0 do begin
         exp := exp + 1;
         rest := rest or odd(t[7]);
         for i := 7 downto 1 do t[i] := t[i] div 2 + ord(odd(t[i - 1])) * 128;
         t[0] := t[0] div 2
      end;
      if small then hi := t[0] else hi := (exp - 1) * 128 + t[0];
      lo := wadd((t[1] - 256 * ord(t[1] >= 128)) * 256, t[2]);
      for i := 4 to 7 do if t[i] <> 0 then rest := true;
      if t[3] mod 128 <> 0 then rest := true;
      if t[3] >= 128 then
         if rest or odd(lo) then begin
            lo := wadd(lo, 1);
            if lo = 0 then hi := hi + 1
         end;
      if hi >= 32640 then full(26)
   end
end;

{ t and exp as a DOUBLE on the stack is }
procedure wide;
var
   i: integer;
begin
   i := 6;
   while i >= 0 do begin
      if t[i] >= 128 then con((t[i] - 256) * 256 + t[i + 1])
      else con(t[i] * 256 + t[i + 1]);
      i := i - 2
   end;
   if minus then con(exp - word - 1) else con(exp)
end;

procedure nothing;
var
   i: integer;
begin
   for i := 1 to 5 do con(0)
end;

{ DATA's item }
procedure data;
var
   i, len: integer;
begin
   len := 0;
   while not eoln(src) do begin
      get(src);
      if not eoln(src) then begin
         number;
         if len = 255 then full(22);
         len := len + 1;
         item[len] := chr(n)
      end
   end;
   i := 1;
   if nchunk > 0 then if chlen[nchunk] + len <= 1500 then i := 0;
   if i > 0 then begin
      if nchunk = chunkmax then full(22);
      nchunk := nchunk + 1;
      chlen[nchunk] := 0
   end;
   if fresh then write(lines, -1, nchunk, chlen[nchunk]);
   fresh := false;
   write(dats, chr(len));
   for i := 1 to len do write(dats, item[i]);
   chlen[nchunk] := chlen[nchunk] + len + 1
end;

{ what is no instruction of the engine's }
procedure special;
var
   i: integer;
begin
   case op of
      yproc: begin
         get(src);
         get(src);
         number;
         inner := n <> 0;
         active := inner = (pass = 1);
         if active then begin
            cur := rtn(n);
            erl := 0
         end
      end;
      yendp: begin
         get(src);
         number;
         if active then begin
            if cur = 0 then full(9);
            pframe[cur] := n;
            endroutine
         end;
         inner := false;
         active := pass = 2
      end;
      ystm: begin
         marked := true;
         emit(xstm);
         if eoln(src) then begin
            emit(0);
            emit(0)
         end else begin
            get(src);
            if src^ = 'L' then
               for i := 1 to 2 do begin
                  if src^ = ',' then get(src);
                  get(src);
                  number;
                  if n = 0 then emit(0) else emit(lab(n))
               end
            else begin
               for i := 1 to 4 do get(src);
               emit(0);
               emit(-1)
            end
         end;
         emit(erl)
      end;
      yerl: begin
         get(src);
         lineno;
         erl := lo
      end;
      yonerr: begin
         get(src);
         get(src);
         number;
         i := hand(n);
         emit(xref);
         emit(refhp);
         emit(i);
         emit(xref);
         emit(refho);
         emit(i);
         emit(xrtl);
         emit(natonerr)
      end;
      yrestore: begin
         i := 0;
         if not eoln(src) then begin
            get(src);
            get(src);
            number;
            if nrest = restmax then full(20);
            rlab[nrest + 1] := n;
            i := 1;
            while rlab[i] <> n do i := i + 1;
            if i > nrest then nrest := i
         end;
         emit(xref);
         emit(refdp);
         emit(i);
         emit(xref);
         emit(refdo);
         emit(i);
         emit(xrtl);
         emit(natrest)
      end;
      yconl: begin
         get(src);
         minus := src^ = '-';
         if minus then get(src);
         if src^ = '&' then based
         else begin
            digits(10);
            if hi < 0 then
               if not minus or (hi <> -word - 1) or (lo <> 0) then full(26);
            if minus then begin
               hi := -1 - hi;
               lo := wadd(-1 - lo, 1);
               if lo = 0 then hi := wadd(hi, 1)
            end
         end;
         con(lo);
         con(hi)
      end;
      yconf: begin
         if zero then begin
            hi := 0;
            lo := 0
         end else begin
            single;
            if minus then hi := hi - word - 1
         end;
         emit(xcons);
         emit(hi);
         emit(lo)
      end;
      ycond:
         if zero then nothing
         else begin
            exp := exp + 15360;
            wide
         end;
      yconds:
         if zero then nothing
         else begin
            single;
            if (hi = 0) and (lo = 0) then nothing
            else begin
               exp := hi div 128;
               t[0] := hi mod 128;
               if exp > 0 then t[0] := t[0] + 128 else exp := 1;
               bytesof(lo, t[1], t[2]);
               for i := 3 to 7 do t[i] := 0;
               normal;
               exp := exp + 16256;
               wide
            end
         end;
      ylits: begin
         emit(xlits);
         i := top;
         emit(0);
         emit(litlen);
         if litlen = 0 then rewrite(lits);
         while not eoln(src) do begin
            get(src);
            if not eoln(src) then begin
               number;
               write(lits, chr(n));
               m.code[i] := m.code[i] + 1
            end
         end;
         if litlen > word - 512 then full(11);
         litlen := litlen + m.code[i];
         if m.code[i] > 255 then full(6)
      end
   end
end;

procedure instruction;
var
   have, want, off, i: integer;
begin
   if op = xrt then begin
      get(src);
      readkey(1);
      n := findmnem(h);
      if n < 0 then full(17);
      if n >= 256 then begin
         emit(xrtl);
         emit(n - 256)
      end else begin
         if n = rinit then begin
            emit(xref);
            emit(refstk);
            emit(0)
         end;
         emit(xrt);
         emit(n)
      end
   end else begin
      emit(op);
      want := words[op];
      if (op = xlag) or (op = xadpw) then want := 1;
      have := 0;
      while have < want do begin
         if eoln(src) then full(18);
         get(src);                        { the blank or the comma }
         c := src^;
         if c = 'G' then begin
            get(src);
            number;
            i := n;
            off := 0;
            if src^ = '+' then begin
               get(src);
               number;
               off := n
            end;
            if want < words[op] then begin
               emit(stat(i, 0));
               emit(off)
            end else emit(stat(i, off))
         end else if c = 'L' then begin
            get(src);
            number;
            emit(lab(n))
         end else if c = 'P' then begin
            get(src);
            number;
            emit(rtn(n))
         end else begin
            number;
            if want < words[op] then emit(0);
            emit(n)
         end;
         have := have + 1
      end
   end
end;

begin
   inner := false;
   active := pass = 2;
   erl := 0;
   fresh := true;
   while not eof(src) do begin
      if eoln(src) then c := ' ' else c := src^;
      if c = 'L' then begin
         if active or (pass = 1) then begin
            get(src);
            number;
            if pass = 1 then begin
               write(lines, n);           { for RESTORE }
               fresh := true
            end;
            if active then begin
               i := lab(n);
               labpos[i] := top;
               nord := nord + 1;
               laborder[nord] := i
            end
         end
      end else if c = '*' then begin
         for i := 1 to 6 do if not eoln(src) then get(src);
         if src^ in ['0'..'9'] then begin
            number;
            done := n = 0
         end
      end else if c = ' ' then
         if not eoln(src) then begin
            get(src);
            c := src^;
            h := 0;
            if not active then
               if c = 'l' then begin      { line, but not ldg and the like }
                  get(src);
                  h := ord(c);
                  if src^ <> 'i' then h := -1
               end else if not (c in ['b', 'd', 'e', 'p']) then h := -1;
            if h >= 0 then begin
               readkey(h);
               op := findmnem(h)
            end else op := yerl;          { nothing to do }
            if op < 0 then full(14);
            if op = yline then read(src, line)
            else if op = ybss then begin
               if pass = 1 then begin
                  get(src);
                  get(src);
                  number;
                  g := stat(n, 0);
                  get(src);
                  number;
                  gsize[g] := n;
                  if vfirst = 0 then vfirst := g else glist[vlast] := g;
                  vlast := g
               end
            end else if op = ydat then begin
               if pass = 1 then data
            end else if (op = yproc) or (op = yendp) then special
            else if active then begin
               if cur = 0 then full(15);
               if op <> yerl then begin
                  k := 0;
                  if nline > 0 then k := lnval[nline];
                  if (nline = 0) or (k <> line) then begin
                     if nline = linemax then full(16);
                     nline := nline + 1;
                     lnpos[nline] := top;
                     lnval[nline] := line
                  end
               end;
               if op >= yline then special else instruction;
               if not eoln(src) then full(21)
            end
         end;
      readln(src)
   end;
   if (cur <> 0) or inner then full(23)
end;

{ where DATA goes on after RESTORE's labels, as pass 1 found them: labels,
  then -1 and the next item's chunk and place }
procedure restores;
var
   n, i, c, p: integer;
begin
   if nrest > 0 then begin
      for i := 1 to nrest do rchunk[i] := -1;
      reset(lines);
      while not eof(lines) do begin
         read(lines, n);
         if n >= 0 then begin
            for i := 1 to nrest do
               if rlab[i] = n then rchunk[i] := 0
         end else begin
            read(lines, c, p);
            for i := 1 to nrest do
               if rchunk[i] = 0 then begin
                  rchunk[i] := c;
                  rplace[i] := p
               end
         end
      end;
      for i := 1 to nrest do
         if rchunk[i] <= 0 then begin     { all is before it }
            rchunk[i] := nchunk;
            if nchunk > 0 then rplace[i] := chlen[nchunk]
         end
   end;
   rchunk[0] := ord(nchunk > 0);
   rplace[0] := 0
end;

{ ------------------------------------------- pages and addresses }

{ piece pc's fixes and statements read, and done if it is in page p
  (or p < 0: what they need marked as used).  t: where that page's table of
  statements goes on, erl: the last in it }
procedure fixup(pc, p: integer; var nlines, t, erl: integer);
var
   kind, off, add, v, hi, lo, r: integer;
   used, here, before: boolean;

procedure put2(off, v: integer);
begin
   bytesof(v, hi, lo);
   m.page[off] := chr(hi);
   m.page[off + 1] := chr(lo)
end;

{ page and place }
procedure put3(off, page, v: integer);
begin
   m.page[off] := chr(page);
   put2(off + 1, v)
end;

{ the table's entry for the place off }
procedure entry(off: integer; on, new, from: boolean);
begin
   put2(t, off + 8192 * ord(from) + 16384 * ord(new));
   if on then m.page[t] := chr(ord(m.page[t]) + 128);
   t := t + 2
end;

{ where to go on, there }
procedure entry3(kind, add: integer);
begin
   if kind < 0 then put3(t, 255, 0)
   else put3(t, pcpage[kind], pcbase[kind] + add);
   t := t + 3
end;

{ what comes before the piece's first statement is none }
procedure nostatement;
begin
   entry(pcbase[pc], true, erl <> 0, false);
   entry3(-1, 0);
   if erl <> 0 then begin
      put2(t, 0);
      t := t + 2;
      erl := 0
   end
end;

procedure statements;
var
   off, onp, ono, frp, fro, e: integer;
begin
   before := true;
   read(fixes, off);
   while off >= 0 do begin
      read(fixes, onp, ono, frp, fro, e);
      if here then begin
         if before and (off > 0) then nostatement;
         before := false;
         if onp < 0 then e := erl;
         entry(pcbase[pc] + off, onp <> 0, e <> erl, frp <> 0);
         if onp <> 0 then entry3(onp, ono);
         if e <> erl then begin
            put2(t, e);
            t := t + 2;
            erl := e
         end;
         if frp <> 0 then entry3(frp, fro)
      end;
      read(fixes, off)
   end;
   if here and before then nostatement
end;

begin
   r := pcrtn[pc];
   used := pstate[r] <> 0;
   here := false;
   if (p >= 0) and used then here := pcpage[pc] = p;
   read(fixes, kind, off, add);
   while kind <> 0 do begin
      if kind = atline then begin
         if (p < 0) and used then nlines := nlines + 1
         else if here then write(lines, p, pcbase[pc] + off, add)
      end else if p < 0 then begin
         if used and (kind > 0) and (kind < gfix) then begin
            gadr[kind] := 1;
            if galias[kind] then gadr[glist[kind]] := 1
         end
      end else if here then begin
         off := off + pcbase[pc];
         if kind > gfix then
            case kind - gfix of
               refhp, refho: begin
                  v := hpiece[add];
                  if v = 0 then fail(10, 0);
                  if kind = gfix + refhp then put2(off, pcpage[v])
                  else put2(off, pcbase[v] + hoff[add])
               end;
               refdp:
                  if nchunk = 0 then put2(off, 255)
                  else put2(off, chpage[rchunk[add]]);
               refdo:
                  if nchunk = 0 then put2(off, 0)
                  else put2(off, chbase[rchunk[add]] + rplace[add]);
               refstk: put2(off, stk)
            end
         else if kind > 0 then put2(off, wadd(gadr[kind], add))
         else begin
            if kind < -gfix then v := -gfix - kind else v := pfirst[-kind];
            put3(off, pcpage[v], pcbase[v] + add)
         end
      end;
      read(fixes, kind, off, add)
   end;
   if marked then statements
end;

{ the first page with room for size bytes, and tab in its table: its number
  and the place there }
procedure place(size, tab: integer; var page, base: integer);
var
   k: integer;
begin
   k := 0;
   while pagelen[k] + tablen[k] + size + tab > pagesize do k := k + 1;
   if k >= npage then begin
      if k = pagemax then fail(24, 0);
      npage := k + 1
   end;
   page := k;
   base := pagelen[k];
   pagelen[k] := pagelen[k] + size;
   tablen[k] := tablen[k] + tab
end;

{ the stack that the longest chain of calls from r takes, each routine
  once in it }
function depth(r: integer): integer;
var
   k, d, e: integer;
begin
   if pstate[r] = 3 then depth := pdepth[r]
   else if pstate[r] = 2 then begin
      depth := 0;
      recursive := true
   end else begin
      pstate[r] := 2;
      d := 0;
      k := pedge[r];
      while edge[k] <> 0 do begin
         e := depth(edge[k]);
         if ubelow(d, e) then d := e;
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

{ a run-time error's text, txt, for so many numbers }
procedure wtext(times: integer);
var
   i, k, n: integer;
begin
   n := 44;
   while txt[n] = ' ' do n := n - 1;
   for k := 1 to times do begin
      for i := 1 to n do write(obj, txt[i]);
      write(obj, chr(13))
   end
end;

