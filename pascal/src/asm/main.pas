{ ---------------------------------------------------- the program file }

procedure writeall;
var
   i, k, r, p, g, len, addr, nlines, hi, lo, prog: integer;
   c: char;
   go: boolean;

{ the next address, after one of size bytes }
procedure beyond(size: integer);
begin
   if not ubelow(wadd(addr, size - 1), -8191) or (size > word) then
      fail(25, 0);
   addr := wadd(addr, size)
end;

begin
   { what is used, and where it goes }
   for i := 1 to nstat do gadr[i] := 0;
   for i := 1 to nrtn do pstate[i] := 0;  { with the library's now }
   prog := rtn(0);
   use(prog);
   npage := 1;
   pagelen[0] := 0;
   nlines := 0;
   reset(fixes);
   for i := 1 to nproc do begin
      r := porder[i];
      if pstate[r] <> 0 then place(r);
      fixup(r, -1, nlines)
   end;
   addr := data0;
   if usereal then addr := addr + reallen;
   g := cfirst;
   while g <> 0 do begin
      if gadr[g] <> 0 then begin
         gadr[g] := addr;
         beyond(gsize[g])
      end;
      g := glist[g]
   end;
   for i := 1 to ndesc do                 { descriptors: page, place }
      if pstate[desc[i]] <> 0 then begin
         pdesc[desc[i]] := addr;
         beyond(3)
      end;
   len := wadd(addr, -data0);
   if len < 0 then fail(26, 0);
   g := vfirst;
   while g <> 0 do begin
      if gadr[g] <> 0 then begin
         gadr[g] := addr;
         beyond(gsize[g])
      end;
      g := glist[g]
   end;

   { the header }
   rewrite(obj);
   write(obj, 'p', '7', 'P', '3');
   wword(data0);
   wword(len);
   wword(addr);
   wbyte(npage);
   wbyte(ppage[prog]);
   wword(pbase[prog]);
   bytesof(len, hi, lo);
   k := pagelen[npage - 1];
   lo := lo + k mod 256 + 22;
   k := hi + k div 256 + (npage - 1) * (pagesize div 256) + lo div 256;
   wbyte(0);
   wword(k);
   wbyte(lo mod 256);
   wword(nlines);
   wword(uadd(uadd(addr, 2048), depth(prog)));

   { the data: the reals' part of the engine, constants, descriptors }
   if usereal then begin
      reset(reals);
      for i := 0 to reallen - 1 do begin
         if eof(reals) then
            fail(27, 0);
         read(reals, c);
         write(obj, c);
         k := i - 30;
         if (k >= 0) and (k < 64) then
            if odd(k) then
               rradr[k div 2] := wadd(rradr[k div 2], ord(c))
            else if ord(c) >= 128 then
               rradr[k div 2] := wadd((ord(c) - 128) * 256 - word, -1)
            else rradr[k div 2] := ord(c) * 256
      end
   end;
   if cfirst <> 0 then reset(consts);
   g := cfirst;
   while g <> 0 do begin
      for i := 1 to gsize[g] do begin
         read(consts, c);
         if gadr[g] <> 0 then write(obj, c)
      end;
      g := glist[g]
   end;
   for i := 1 to ndesc do begin
      r := desc[i];
      if pstate[r] <> 0 then begin
         wbyte(ppage[r]);
         wword(pbase[r])
      end
   end;

   { the pages }
   rewrite(lines);
   for p := 0 to npage - 1 do begin
      reset(bytes);
      reset(fixes);
      for i := 1 to nproc do begin
         r := porder[i];
         go := false;
         if pstate[r] <> 0 then go := ppage[r] = p;
         if go then
            for k := pbase[r] to pbase[r] + psize[r] - 1 do
               read(bytes, m.page[k])
         else
            for k := 1 to psize[r] do get(bytes);
         fixup(r, p, nlines)
      end;
      if p < npage - 1 then begin
         for k := pagelen[p] to pagesize - 1 do m.page[k] := chr(0);
         k := pagesize
      end else k := pagelen[p];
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
   reset(src);
   rewrite(bytes);
   rewrite(consts);
   rewrite(fixes);
   readtext(src, false);
   if not done then
      fail(28, 0);
   if math then begin
      reset(mathlib);
      readtext(mathlib, true)
   end;
   writeall
end.
