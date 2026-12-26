{ DATA's item }
procedure data;
var
   i: integer;
begin
   getitem;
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

{ a statement: where RESUME and RESUME NEXT go }
procedure statement;
var
   i: integer;
begin
   marked := true;
   emit(xstm);
   if op = ystml then
      for i := 1 to 2 do begin
         getw;
         if n = 0 then emit(0) else emit(lab(n))
      end
   else begin
      emit(0);
      emit(-ord(op = ystmn))
   end;
   emit(erl)
end;

{ a word that is known at the end }
procedure ref(kind, what: integer);
begin
   emit(xref);
   emit(kind);
   emit(what)
end;

{ RESTORE, to label n if that is not 0 }
procedure restore;
var
   i: integer;
begin
   i := 0;
   if n > 0 then begin
      if nrest = restmax then full(20);
      rlab[nrest + 1] := n;
      i := 1;
      while rlab[i] <> n do i := i + 1;
      if i > nrest then nrest := i
   end;
   ref(refdp, i);
   ref(refdo, i);
   emit(xrtl);
   emit(natrest)
end;

{ what has no code, or none of its own: is it that }
function silent: boolean;
var
   i: integer;
begin
   silent := true;
   case op of
      ynext: begin
         line := line + 1;
         newline := true
      end;
      yline: begin
         getw;
         line := n;
         newline := true
      end;
      ylabel: begin
         getw;
         if ismain then begin
            write(lines, n);              { for RESTORE }
            fresh := true
         end;
         i := lab(n);
         labpos[i] := top;
         nord := nord + 1;
         laborder[nord] := i
      end;
      ymark: begin                        { the same for one in a SUB }
         getw;
         write(lines, n);
         fresh := true
      end;
      yoff: begin
         getw;
         off := n
      end;
      ybss: begin
         getw;
         g := stat(n, 0);
         getw;
         gsize[g] := n;
         if vfirst = 0 then vfirst := g else glist[vlast] := g;
         vlast := g
      end;
      ydat: data;
      yproc: begin
         getw;
         cur := rtn(n);
         erl := 0;
         getitem
      end;
      yendp: begin
         getw;
         pframe[cur] := n;
         endroutine;
         newline := true
      end;
      yerl: begin
         getw;
         erl := n
      end;
      yend: begin
         done := ismain;
         ending := true
      end;
      yrest0, yrest, ystm, ystml, ystmn, yonerr, yconf, yconl, ycond, yconds,
      yconfi, ycondi, ylits, ycon8, ylag, yadpg, yrt, yrtl: silent := false
   end
end;

{ the other instructions that are not the engine's }
procedure special;
var
   i: integer;
begin
   case op of
      ycon8: begin
         read(f, c);
         con(ord(c))
      end;
      yrt: begin
         read(f, c);
         if ord(c) = rinit then ref(refstk, 0);
         emit(xrt);
         emit(ord(c))
      end;
      yrtl: begin
         read(f, c);
         emit(xrtl);
         emit(ord(c))
      end;
      ylag, yadpg: begin
         getw;
         if op = ylag then emit(xlag) else emit(xadpw);
         emit(stat(n, 0));
         emit(off);
         off := 0
      end;
      ystm, ystml, ystmn: statement;
      yonerr: begin
         getw;
         i := hand(n);
         ref(refhp, i);
         ref(refho, i);
         emit(xrtl);
         emit(natonerr)
      end;
      yrest0: begin
         n := 0;
         restore
      end;
      yrest: begin
         getw;
         restore
      end;
      yconl: begin
         getitem;
         minus := item[1] = '-';
         i := 1 + ord(minus);
         if item[i] = '&' then based(i)
         else begin
            digits(i, 10);
            if hi < 0 then
               if not minus or (hi <> -word - 1) or (lo <> 0) then full(26);
            if minus then negate
         end;
         con(lo);
         con(hi)
      end;
      yconfi: begin
         if izero then begin
            hi := 0;
            lo := 0
         end else begin
            hi := (exp - 897) * 128 + t[0];
            lo := (t[1] - 256 * ord(t[1] >= 128)) * 256
         end;
         cons
      end;
      yconf: begin
         if zero then begin
            minus := false;
            hi := 0;
            lo := 0
         end else single;
         cons
      end;
      ycondi:
         if izero then nothing
         else begin
            exp := exp + 15360;
            wide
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
         getitem;
         emit(xlits);
         emit(len);
         emit(litlen);
         if litlen = 0 then rewrite(lits);
         for i := 1 to len do write(lits, item[i]);
         if litlen > word - 512 then full(11);
         litlen := litlen + len
      end
   end
end;

{ one of the engine's }
procedure instruction;
var
   i: integer;
   s: char;
begin
   emit(op);
   if op = xadpw then emit(0);            { ylag, yadpg: with a variable }
   for i := 1 to words[op] - ord(op = xadpw) do begin
      getw;
      s := spec[op][i];
      if s = 'g' then begin
         emit(stat(n, off));
         off := 0
      end else if s = 'R' then emit(lab(n))
      else if s = 'p' then emit(rtn(n))
      else emit(n)
   end
end;

begin
   erl := 0;
   off := 0;
   fresh := true;
   newline := true;
   ending := false;
   if ismain then begin
      if eof(f) then fail(28, 0);
      read(f, c);
      if ord(c) <> codes then fail(14, 0)
   end;
   while not ending and not eof(f) do begin
      read(f, c);
      op := ord(c);
      if op < 128 then silentop := false else silentop := silent;
      if not silentop then begin
         if newline then begin
            newline := false;
            k := 0;
            if nline > 0 then k := lnval[nline];
            if (nline = 0) or (k <> line) then begin
               if nline = linemax then full(16);
               nline := nline + 1;
               lnpos[nline] := top;
               lnval[nline] := line
            end
         end;
         if op < 128 then instruction else special
      end
   end
end;

{ where DATA goes on after RESTORE's labels, as readcode found them: labels,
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

