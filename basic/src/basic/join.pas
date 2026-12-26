{ --------------------------------------------------------- RUN: lines joined }

{ The program is one row of code: a start, what the lines have for the main program, an end,
  and then what they have in procedures. It is cut into pages between lines. At a page's end is
  a jump to the next one, and to each place elsewhere that a branch in it goes to. walk goes
  along it: 0 to find where all is, 1 to make the pages, 2 to write the table of lines; and 3
  makes page npage of the statement that is held.
  How much a page needs for jumps is guessed, too high, so that 0 and 1 cut alike. }

{ line i goes to what is not there; each is told once, as in bc }
procedure undefined(i, how, v: integer);
var k: integer; known: boolean;
begin
   joined := false;
   if not quiet then begin
      known := false;
      for k := 1 to nund do if (uhow[k] = how) and (uwhat[k] = v) then known := true;
      if not known then begin
         tell(15, lkey[i]);
         if nund < undmax then begin nund := nund + 1; uhow[nund] := how; uwhat[nund] := v end
      end
   end
end;

{ a label between lines; 0: there is none }
function jfind(n: integer): integer;
var i: integer; found: boolean;
begin
   i := jhead[n mod (hashmax + 1)]; found := false;
   while (i > 0) and not found do
      if w.jid[i] = n then found := true else i := w.jnext[i];
   jfind := i
end;

{ DATA from line i on: where. Its page, 255 if there is none }
procedure datafrom(i: integer; var p, o: integer);
var j, n: integer;
begin
   p := dpage0; o := dplace0; j := 1; n := 0;
   while j <= nl do begin
      if has(j, 32) then begin
         blkget(sblk[lblk[j]], loff[j] + 12, hd[0], 0, 2);
         n := hdget(0);
         if o + n + 4 > pagesize - ptab[p] then begin p := p + 1; o := 0 end;
         if j >= i then j := nl + 2 else o := o + n
      end;
      j := j + 1
   end;
   if ndata = 0 then begin p := 255; o := 0 end
end;

procedure walk(mode: integer);
var
   s, pg, at, res, tabn, t, size, thisp: integer;
   erl, base: integer;
   { the last statement, not written yet: }
   waits: boolean;
   woff, won, wpage, wplace, werl, wfrom, wfpage, wfplace: integer;

{ The code that is made is in m.page, that from place base on. At place o in the page: }
procedure putword(o, v: integer);
var hi, lo: integer;
begin
   bytesof(v, hi, lo); m.page[o - base] := chr(hi); m.page[o - base + 1] := chr(lo)
end;

procedure putplace(o, p, v: integer);
begin
   m.page[o - base] := chr(p); putword(o + 1, v)
end;

{ it goes to the page }
procedure flush;
begin
   if at > base then blkput(jblk[pg], base, m.page[0], 0, at - base);
   base := at
end;

{ room for n bytes more }
procedure space(n: integer);
begin if at + n - base > bufmax then flush end;

{ a jump to there }
procedure jumps(p, o: integer);
begin
   space(4); m.page[at - base] := chr(2 * xfar); putplace(at + 1, p, o); at := at + 4
end;

{ its entry in the table }
procedure tabled;
var e: integer;
begin
   if waits then begin
      waits := false;
      hdput(0, woff + 8192 * ord(wfrom <> 0) + 16384 * ord(werl <> erl)); e := 2;
      if won <> 0 then begin
         hd[0] := chr(ord(hd[0]) + 128); hd[2] := chr(wpage); hdput(3, wplace); e := 5
      end;
      if werl <> erl then begin hdput(e, werl); e := e + 2; erl := werl end;
      if wfrom <> 0 then begin hd[e] := chr(wfpage); hdput(e + 1, wfplace); e := e + 3 end;
      blkput(jblk[pg], t, hd[0], 0, e); t := t + e
   end
end;

{ a new page }
procedure newpage;
begin
   at := 0; base := 0; res := 0; nvia := 0; erl := 0; waits := false;
   if traps then tabn := 14 else tabn := 0;
   if mode = 1 then t := pagesize - ptab[pg]
end;

{ this page is full, or was the last }
procedure endpage(last: boolean);
var i: integer;
begin
   if mode = 0 then begin
      pend[pg] := at; ptab[pg] := tabn;
      if last then begin dpage0 := pg; dplace0 := at + res + 4 end
   end
   else if mode = 1 then begin
      if not last then jumps(pg + 1, 0);
      for i := 1 to nvia do jumps(vpage[i], vplace[i]);
      flush; pend[pg] := at;
      if traps then begin
         if waits and (won = 0) then begin
            won := 1;
            if last then begin wpage := pg; wplace := woff end
            else begin wpage := pg + 1; wplace := 0 end
         end;
         tabled;
         hdput(0, -1); blkput(jblk[pg], t, hd[0], 0, 2);
         hdput(0, pagesize - ptab[pg]); blkput(jblk[pg], pagesize - 2, hd[0], 0, 2)
      end
   end;
   if not last then begin
      if pg = pagemax then nomemory := true else pg := pg + 1;
      newpage
   end
end;

{ room for n bytes, f jumps and tab bytes in the table }
procedure needs(n, f, tab: integer);
begin
   if at + n + res + 4 * f + 4 + tabn + tab > pagesize then endpage(false);
   res := res + 4 * f; tabn := tabn + tab
end;

{ where line key v or label v is; it must be in procedure inp }
procedure finds(how, v, inp: integer; var p, o: integer);
var
   i, k: integer;
begin
   p := 0; o := 0; k := inp;
   if how = ofline then begin
      i := lineat(v);
      if i <= nl then if lkey[i] <> v then i := nl + 1;
      if i > nl then i := 0
      else begin
         p := w.lpage[i]; o := w.lplace[i]; k := 0;
         if has(i, 128) then begin
            blkget(sblk[lblk[i]], loff[i] + 1, hd[0], 0, 1); k := ord(hd[0])
         end
      end
   end
   else begin
      i := jfind(v);
      if i > 0 then begin p := w.jpage[i]; o := w.joff[i]; k := w.jproc[i] end
   end;
   if (i = 0) or (k <> inp) then undefined(li, how, v)
end;

{ the line for RESTORE }
function restoreline(how, v: integer): integer;
var i, k: integer;
begin
   if how = ofnone then i := 1
   else if how = ofline then begin
      i := lineat(v); k := v + 1;
      if i <= nl then k := lkey[i];
      if k <> v then begin i := 1; undefined(li, how, v) end
   end
   else begin
      i := jfind(v);
      if i = 0 then begin i := 1; undefined(li, how, v) end
      else i := w.jline[i]
   end;
   restoreline := i
end;

{ place j in the page is filled in }
procedure fill(how, what, j, v: integer);
var
   p, o, i: integer;
begin
   if how in [fxdpage, fxdoff] then begin
      datafrom(restoreline(what, v), p, o);
      if how = fxdpage then putword(j, p) else putword(j, o)
   end
   else if how = fxcall then begin
      if v > npr then undefined(li, how, v)
      else begin
         putplace(j, prpage[v], prplace[v]);
         { who calls whom }
         i := 1;
         while i <= nedge do
            if (efrom[i] = thisp) and (eto[i] = v) then i := edgemax + 2 else i := i + 1;
         if i <= edgemax + 1 then
            if nedge < edgemax then begin
               nedge := nedge + 1; efrom[nedge] := thisp; eto[nedge] := v
            end
            else nomemory := true
      end
   end
   else begin
      { (ON ERROR's label is the main program's, wherever that stands) }
      if how = fxrel then finds(what, v, thisp, p, o) else finds(what, v, 0, p, o);
      if how = fxpage then putword(j, p)
      else if how = fxoff then putword(j, o)
      else if p = pg then putword(j, o - j)
      else begin
         i := 1;
         while (i <= nvia) and (nvia <= viamax) do
            if (vpage[i] = p) and (vplace[i] = o) then nvia := nvia + viamax + 1
            else i := i + 1;
         if nvia > viamax then nvia := nvia - viamax - 1
         else if nvia < viamax then begin
            nvia := nvia + 1; vpage[nvia] := p; vplace[nvia] := o
         end
         else nomemory := true;
         putword(j, pend[pg] + 4 * i - 4 * ord(pg = npage) - j)
      end
   end
end;

{ the statements of this part, the code of which begins at at }
procedure statements1(first, n: integer);
var
   j, k: integer;
begin
   for j := first to first + n - 1 do begin
      k := j * 10;
      tabled;
      if (t = pagesize - ptab[pg]) and (at + wordof(sts[k + 1], sts[k + 2]) > 0) then begin
         woff := 0; won := 1; wpage := 255; wplace := 0; werl := 0; wfrom := 0; waits := true;
         tabled
      end;
      waits := true;
      woff := at + wordof(sts[k + 1], sts[k + 2]);
      won := ord(sts[k + 3]); wplace := wordof(sts[k + 4], sts[k + 5]);
      wfrom := ord(sts[k + 6]); wfplace := wordof(sts[k + 7], sts[k + 8]);
      werl := wordof(sts[k + 9], sts[k + 10]); if s = 1 then lasterl := werl;
      if won = 3 then begin wpage := 255; wplace := 0 end
      else if won = 1 then begin wpage := pg; wplace := wplace + at end
      else if won = 2 then finds(oflabel, wplace, thisp, wpage, wplace);
      if wfrom = 1 then begin wfpage := pg; wfplace := wfplace + at end
      else if wfrom = 2 then finds(oflabel, wfplace, thisp, wfpage, wfplace)
   end
end;

{ a label, a procedure or its frame, from dfs }
procedure define(j: integer);
var
   v, o, i, h: integer;
begin
   v := wordof(dfs[j + 2], dfs[j + 3]); o := at + wordof(dfs[j + 4], dfs[j + 5]);
   case ord(dfs[j + 1]) of
      oflabel:
         if mode = 0 then begin
            if jfind(v) > 0 then joined := false
            else if njoin = joinmax then nomemory := true
            else begin
               njoin := njoin + 1; i := njoin; h := v mod (hashmax + 1);
               w.jid[i] := v; w.jnext[i] := jhead[h]; jhead[h] := i;
               w.jpage[i] := pg; w.joff[i] := o; w.jproc[i] := thisp; w.jline[i] := li
            end
         end;
      ofproc: begin
         thisp := v;
         if mode = 0 then begin
            prpage[v] := pg; prplace[v] := o; if v > npr then npr := v
         end
         else putword(o, prframe[v])
      end;
      ofsize: begin if mode = 0 then prframe[thisp] := v; thisp := 0 end
   end
end;

{ part s of line li }
procedure part;
var
   b, o, j, k, f0, d0, s0, f: integer;
   at0: integer;
begin
   b := sblk[lblk[li]]; o := loff[li];
   size := csize[s]; f0 := 0; d0 := 0; s0 := 0; at0 := 0;
   if s = 2 then begin f0 := nfix[1]; d0 := ndef[1]; s0 := nst[1]; at0 := csize[1] end;
   j := 4 * nfix[s];                      { (needs, without a call) }
   if at + size + res + j + 4 + tabn + tabs[s] > pagesize then endpage(false);
   res := res + j; tabn := tabn + tabs[s];
   thisp := 0; if s = 2 then thisp := lcur;
   if mode = 0 then begin
      if (s = 2) = has(li, 128) then begin w.lpage[li] := pg; w.lplace[li] := at end;
      if size > 0 then ln := ln + 1 + ord((s = 2) and (tail >= 0))
   end;
   if mode = 2 then begin
      if size > 0 then begin
         tabline(pg, at, lkey[li]);
         if (s = 2) and (tail >= 0) then tabline(pg, at + tail, tline)
      end
   end
   else begin
      if ndef[s] > 0 then blkget(b, o + headlen + 5 * afix, dfs[1], 0, 5 * adef);
      if mode = 0 then
         for j := d0 to d0 + ndef[s] - 1 do define(5 * j)
      else begin
         space(size);
         if size > 0 then blkget(b, o + atcode + at0, m.page[at - base], 0, size);
         if nst[s] > 0 then blkget(b, o + headlen + 5 * (afix + adef), sts[1], 0, 10 * ast);
         if nfix[s] > 0 then blkget(b, o + headlen, fixes[1], 0, 5 * afix);
         k := d0;
         for j := f0 to f0 + nfix[s] - 1 do begin
            f := wordof(fixes[5 * j + 2], fixes[5 * j + 3]);
            while k < d0 + ndef[s] do
               if wordof(dfs[5 * k + 4], dfs[5 * k + 5]) <= f then begin
                  if ord(dfs[5 * k + 1]) <> oflabel then define(5 * k);
                  k := k + 1
               end
               else k := k + 1000;
            if k >= 1000 then k := k - 1000;
            fill(ord(fixes[5 * j + 1]) div 16, ord(fixes[5 * j + 1]) mod 16, at + f,
                 wordof(fixes[5 * j + 4], fixes[5 * j + 5]))
         end;
         for k := k to d0 + ndef[s] - 1 do
            if ord(dfs[5 * k + 1]) <> oflabel then define(5 * k);
         if nst[s] > 0 then statements1(s0, nst[s])
      end
   end;
   at := at + size
end;

{ a program's start: conw stack; rt init }
procedure begun;
begin
   putword(0, 6); m.page[2] := chr(2 * xconw); putword(3, stk);
   m.page[5] := chr(2 * xrt); m.page[6] := chr(rinit)
end;

{ the page of the statement that is held: as a program. In a table there is only that statement,
  after which comes the end: for ON ERROR in a program that it goes to }
procedure alone;
var i: integer;
begin
   li := nl + 1; gethead(li); pend[pg] := csize[1] + 9; begun; at := 7; s := 1; part;
   space(2); m.page[at - base] := chr(2 * xrt); m.page[at - base + 1] := chr(rdone);
   hd[0] := chr(128); hd[1] := chr(7); hd[2] := chr(pg); hdput(3, at); hdput(5, -1);
   hdput(7, pagesize - 9); blkput(jblk[pg], pagesize - 9, hd[0], 0, 9);
   at := at + 2;
   for i := 1 to nvia do jumps(vpage[i], vplace[i]);
   flush
end;

{ all lines }
procedure along;
var i: integer;
begin
   pg := 0; newpage; nedge := 0; thisp := 0;
   if mode = 0 then begin
      njoin := 0; npr := 0; ln := 0; prframe[0] := 6;
      for i := 0 to hashmax do jhead[i] := 0
   end;
   if mode = 1 then begun;
   at := 7;
   s := 1;
   while s <= 2 do begin
      i := 1;
      while (i <= nl) and not nomemory do begin
         if s = 1 then begin
            li := i; gethead(i);
            if csize[1] > 0 then part else if not has(i, 128) then part
         end
         else if odd(lflag[i] div 16) or odd(lflag[i] div 128) then begin
            li := i; gethead(i); part
         end;
         i := i + 1
      end;
      if s = 1 then begin                 { the program's end }
         needs(2, 0, 7 * ord(traps));
         if mode = 1 then begin
            if traps then begin
               tabled;
               if t = pagesize - ptab[pg] then begin
                  woff := 0; won := 1; wpage := 255; wplace := 0; werl := 0; wfrom := 0;
                  if at > 0 then begin waits := true; tabled end
               end;
               waits := true; woff := at; won := 1; wpage := pg; wplace := at;
               werl := lasterl; wfrom := 0
            end;
            space(2); m.page[at - base] := chr(2 * xrt); m.page[at - base + 1] := chr(rdone)
         end;
         at := at + 2
      end;
      s := s + 1
   end;
   endpage(true);
   if mode = 0 then npage := pg
end;

begin
   if mode = 3 then begin mode := 1; pg := npage; ptab[pg] := 0; newpage; alone end
   else along
end;

{ the stack for the longest chain of calls }
procedure stacks;
var
   i, n, d, all: integer;
   more: boolean;
begin
   all := 0;
   for i := 0 to npr do begin
      prdepth[i] := uadd(prframe[i], 24); all := uadd(all, prdepth[i])
   end;
   n := 0; more := true;
   while more and (n <= npr + 1) do begin
      more := false; n := n + 1;
      for i := 1 to nedge do begin
         d := uadd(uadd(prframe[efrom[i]], 24), prdepth[eto[i]]);
         if ubelow(prdepth[efrom[i]], d) then begin prdepth[efrom[i]] := d; more := true end
      end
   end;
   if more then stk := uadd(all, 3072) else stk := uadd(prdepth[0], 1024);
   if odd(stk) then stk := stk - 1
end;

{ DATA goes to its pages }
procedure putdata;
var
   i, n, p, o, b, h: integer;

procedure ending1(on, at: integer);
begin
   hd[0] := chr(255); hd[1] := chr(on); hdput(2, at);
   blkput(jblk[p], o, hd[0], 0, 4)
end;

begin
   p := dpage0; o := dplace0;
   for i := 1 to nl do
      if has(i, 32) then begin
         gethead(i); n := ndat; b := sblk[lblk[i]]; h := loff[i] + atdat;
         if o + n + 4 > pagesize - ptab[p] then begin
            ending1(p + 1, 0); p := p + 1; o := 0
         end;
         blkget(b, h, dat[1], 0, n); blkput(jblk[p], o, dat[1], 0, n); o := o + n
      end;
   if ndata > 0 then ending1(255, 0);
   dplace := o + 4
end;

{ where all is: the pages of code, and those with DATA behind them }
procedure places;
var i, p, o: integer;
begin
   ndata := 0; dplace := 0;
   for i := 1 to nl do if has(i, 32) then ndata := ndata + 1;
   walk(0);
   lastcode := npage;
   if (ndata > 0) and not nomemory then begin
      { (their pages have an empty table) }
      for i := npage + 1 to pagemax do ptab[i] := 4 * ord(traps);
      if dplace0 + 4 > pagesize - ptab[npage] then begin
         dpage0 := npage + 1; dplace0 := 0
      end;
      datafrom(nl + 1, p, o);
      if p > lastcode then lastcode := p
   end
end;

{ RUN: joined is true if all is there. Else some label is not, or, nomemory,
  it is too large }
procedure join;
var
   i, b: integer;
begin
   joined := true; nomemory := false; nund := 0; freejoined; places;
   if not nomemory and joined then begin
      for i := 0 to lastcode do
         if not nomemory then begin
            b := blknew(1);
            if b = 0 then nomemory := true
            else begin jblk[i] := b; npage0 := i + 1 end
         end;
      if not nomemory then begin
         walk(1);
         if joined and not nomemory then begin
            for i := npage + 1 to lastcode do
               if traps then begin
                  hd[0] := chr(255); hd[1] := chr(255); hdput(2, pagesize - 4);
                  blkput(jblk[i], pagesize - 4, hd[0], 0, 4)
               end;
            putdata;
            stacks;
            hdput(0, stk); blkput(jblk[0], 3, hd[0], 0, 2)
         end
      end
   end;
   joined := joined and not nomemory
end;
