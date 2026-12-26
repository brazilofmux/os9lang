{ ---------------------------------------------------- the program file }

procedure writeall;
var
   i, k, r, p, g, addr, nlines, hi, lo, prog, t, erl, page: integer;
   c: char;
   used: array [0..6] of boolean;

{ the page as it is in the file: its table at its end, behind zeros }
procedure tail;
var
   k, from, len: integer;
begin
   m.page[t] := chr(255);
   m.page[t + 1] := chr(255);
   from := pagelen[p];
   len := t + 2 - from;
   t := pagesize - 2 - len;
   if t < from then fail(7, 0);
   for k := len - 1 downto 0 do m.page[t + k] := m.page[from + k];
   for k := from to t - 1 do m.page[k] := chr(0);
   bytesof(t, hi, lo);
   m.page[pagesize - 2] := chr(hi);
   m.page[pagesize - 1] := chr(lo)
end;

begin
   { what is used, and where it goes }
   for i := 1 to nstat do gadr[i] := 0;
   for i := 1 to nrtn do pstate[i] := 0;
   prog := rtn(0);
   stk := wadd(depth(prog), 1024 + 2048 * ord(recursive));
   if odd(stk) then stk := stk - 1;
   npage := 1;
   for i := 0 to pagemax do begin
      pagelen[i] := 0;
      tablen[i] := 4 * ord(marked)
   end;
   nlines := 0;
   for k := 0 to 6 do used[k] := false;
   for i := 1 to nrtn do
      if pstate[i] <> 0 then begin
         r := plibs[i];
         for k := 0 to 6 do begin
            if odd(r) then used[k] := true;
            r := r div 2
         end
      end;
   reset(fixes);
   for i := 1 to npiece do begin
      if pstate[pcrtn[i]] <> 0 then begin
         place(pcsize[i], pctab[i], page, pcbase[i]);
         pcpage[i] := page
      end;
      fixup(i, -1, nlines, t, erl)
   end;
   for i := 1 to nchunk do begin
      chlen[i] := chlen[i] + 4;
      place(chlen[i], 0, page, chbase[i]);
      chpage[i] := page
   end;
   addr := data0;
   g := vfirst;
   while g <> 0 do begin
      if gadr[g] <> 0 then begin
         gadr[g] := addr;
         if not ubelow(wadd(addr, gsize[g] - 1), -8191) or (gsize[g] < 0) then
            fail(25, 0);
         addr := wadd(addr, gsize[g])
      end;
      g := glist[g]
   end;
   for i := 1 to nstat do
      if galias[i] then gadr[i] := wadd(gadr[glist[i]], gsize[i]);

   { the header }
   rewrite(obj);
   write(obj, 'b', 'c', 'P', '3');
   wword(data0);
   wword(0);
   wword(addr);
   wbyte(npage);
   wbyte(pcpage[pfirst[prog]]);
   wword(pcbase[pfirst[prog]]);
   k := pagelen[npage - 1];
   if marked then k := pagesize;
   lo := k mod 256 + headsize;
   k := k div 256 + (npage - 1) * (pagesize div 256) + lo div 256;
   wbyte(0);
   wword(k);
   wbyte(lo mod 256);
   wword(nlines);
   bytesof(uadd(addr, wadd(stk, 1024)), k, lo);
   wbyte(k); wbyte(160 - 32 * (ord(used[1]) + ord(used[4])));
   wbyte(ord(used[0]) + 2 * ord(used[1]) + 4 * ord(used[2])
         + 8 * ord(used[3]) + 16 * ord(used[4]) + 32 * ord(used[5]) + 64 * ord(used[6]));
   if nchunk > 0 then begin
      wbyte(chpage[1]);
      wword(chbase[1])
   end else begin
      wbyte(255);
      wword(0)
   end;

   { the pages }
   rewrite(lines);
   for p := 0 to npage - 1 do begin
      reset(bytes);
      reset(fixes);
      t := pagelen[p];
      erl := 0;
      for i := 1 to npiece do begin
         page := -1;
         if pstate[pcrtn[i]] <> 0 then page := pcpage[i];
         if page = p then
            for k := pcbase[i] to pcbase[i] + pcsize[i] - 1 do
               read(bytes, m.page[k])
         else
            for k := 1 to pcsize[i] do get(bytes);
         fixup(i, p, nlines, t, erl)
      end;
      if nchunk > 0 then reset(dats);
      for i := 1 to nchunk do
         if chpage[i] = p then begin
            k := chbase[i];
            for k := k to k + chlen[i] - 5 do read(dats, m.page[k]);
            k := chbase[i] + chlen[i] - 4;
            m.page[k] := chr(255);
            if i < nchunk then begin      { where it goes on }
               m.page[k + 1] := chr(chpage[i + 1]);
               bytesof(chbase[i + 1], hi, lo)
            end else begin
               m.page[k + 1] := chr(255);
               hi := 0;
               lo := 0
            end;
            m.page[k + 2] := chr(hi);
            m.page[k + 3] := chr(lo)
         end else
            for k := 5 to chlen[i] do get(dats);
      k := pagesize;
      if marked then tail
      else if p = npage - 1 then k := pagelen[p]
      else for i := pagelen[p] to pagesize - 1 do m.page[i] := chr(0);
      for i := 0 to k - 1 do write(obj, m.page[i])
   end;

   { the lines, for run-time errors, and those }
   reset(lines);
   while not eof(lines) do begin
      read(lines, p, k, r);
      wbyte(p);
      wword(k);
      wword(r)
   end;
   errortexts
end;

begin
   setup;
   rewrite(bytes);
   rewrite(dats);
   rewrite(fixes);
   rewrite(lines);
   reset(sub);
   readcode(sub, false);
   reset(main);
   readcode(main, true);
   if not done then fail(28, 0);
   restores;
   writeall
end.
