{ ------------------------------ a test: lines, and commands, from a file }

{ Lines with a number are entered.  RUN writes the program made of them, behind P, or F if all
  lines were compiled, p and f with ON ERROR, the length of its pages, and where each one's code ends; or E if there is
  a mistake; FILE writes only the program; ALWAYS: from now on all
  lines are compiled at each RUN; TRY is RUN that writes nothing; NEW }

procedure wtext(times: integer);
var i, k, n: integer;
begin
   n := 44;
   while txt[n] = ' ' do n := n - 1;
   for k := 1 to times do begin
      for i := 1 to n do write(out, txt[i]);
      write(out, chr(13))
   end
end;

{+messages.pas}

{ the program that RUN made, as a file }
procedure image;
var
   i, p, n, k, len, stop: integer;
begin
   if traps then len := pagesize
   else if ndata > 0 then len := dplace
   else len := pend[npage];
   k := len mod 256 + headsize; n := lastcode * 30 + len div 256 + k div 256; k := k mod 256;
   if framed then begin
      wbyte(80 - 10 * ord(whole) + 32 * ord(traps));
      wbyte(n div 256); wbyte(n mod 256); wbyte(k); wword(ln);
      wbyte(npage + 1);
      for i := 0 to npage do wword(pend[i])
   end;
   write(out, 'b', 'c', 'P', '2');
   wword(data0); wword(0); wword(gtop); wbyte(lastcode + 1); wbyte(0); wword(0);
   wbyte(0); wbyte(n div 256); wbyte(n mod 256); wbyte(k);
   wword(ln); wword(uadd(gtop, uadd(stk, 1024))); wbyte(15);
   if ndata > 0 then begin datafrom(1, p, k); wbyte(p); wword(k) end
   else begin wbyte(255); wword(0) end;
   for p := 0 to lastcode do begin
      n := 0; stop := pagesize; if p = lastcode then stop := len;
      while n < stop do begin
         k := 256; if stop - n < k then k := stop - n;
         blkget(jblk[p], n, m.page[0], 0, k);
         for i := 0 to k - 1 do write(out, m.page[i]);
         n := n + k
      end
   end;
   walk(2);
   if not framed then errortexts
end;

{ a command, or a line for the program: into line, without its number }
procedure command;
var
   n, k: integer;
   c, first: char;
begin
   if eof(input) then going := false
   else begin
      n := 0; llen := 0; lp := 1; nlen := 0; c := ' '; first := ' ';
      while not eoln(input) and (c = ' ') do begin
         read(input, c);
         if c in ['0'..'9'] then begin
            nlen := nlen + 1; name[nlen] := c; c := ' '; n := 1
         end
         else if (c = ' ') and (n = 1) then c := '0'      { a blank after the number }
         else if n = 0 then first := c
         else if c <> ' ' then begin llen := 1; line[1] := c end
      end;
      while not eoln(input) do begin
         read(input, c);
         if llen < linemax then begin llen := llen + 1; line[llen] := c end
      end;
      readln(input);
      for k := 1 to llen do caps[k] := capital[line[k]];
      caps[llen + 1] := ' ';
      if n = 1 then enterline(linekey)
      else if first in ['R', 'F', 'T'] then begin
         writes := first <> 'T';
         framed := first = 'R'; running := true; whole := false; li := 0; nest := 0;
         phase := checking; quiet := true;
         if dirty or always then restart
      end
      else if first = 'A' then always := true
      else if first = 'N' then empty
   end;
   if nomemory then begin writeln(output, 'out of memory'); going := false end
end;

{ RUN is done, or there are mistakes }
procedure finished(good: boolean);
begin
   running := false; quiet := false; phase := typing;
   if writes then
      if good then image else if framed then write(out, 'E')
end;

{ after all lines are looked at, or compiled }
procedure lastline;
var c: char;
begin
   if phase = checking then begin
      joined := nest = 0;
      if joined then join;
      if joined then finished(true) else restart
   end
   else if phase = scanning then begin
      { as bc: names keep the types that DEFINT gave them in the first reading }
      for c := 'A' to 'Z' do deft[c] := tysng;
      whole := true; pass := 2; phase := making; quiet := false; errors := 0; li := 0
   end
   else begin
      np := 0; startcur := 0; ntarget := 0;
      if cur > 0 then begin tell(49, pfrom); finish end;
      if intype > 0 then tell(53, lkey[nl]);
      while nest > 0 do unended;
      if errors = 0 then begin
         join;
         if nomemory then begin writeln(output, 'out of memory'); errors := 1 end
      end;
      dirty := errors > 0;
      if errors > 0 then writeln(output, errors: 1, ' error(s)');
      finished(errors = 0)
   end
end;

{ on to the next line that must be compiled }
procedure advance;
begin
   if not running then command
   else if li = nl then lastline
   else begin
      li := li + 1; busy := true;
      if phase = checking then
         if not has(li, 1) then begin
            busy := false;
            if has(li, 2) then busy := not replayed(li, true)
         end;
      if busy then begin
         loadline;
         if phase = scanning then if rro then nrro := nrro + 1
      end
   end
end;

{ line li is compiled, or has a mistake }
procedure settled;
begin
   if phase <> scanning then begin
      if phase = checking then begin
         if bad or declaring or early then restart else keep(true)
      end
      else begin
         keep(not bad);
         if phase = typing then
            if declaring and (bad or (li < nl)) or early then dirty := true
      end
   end
end;

begin
   tables; characters; specs;
   digs1.r := 1.5; bigend := digs1.b[0] <> 0;
   rewrite(out); npage0 := 0; nblk := 0; nomemory := false; always := false;
   ended := false; seek := false; swide := 0; stat := 1; told := false; quiet := false;
   going := true; busy := false; bad := false; running := false; phase := typing;
   empty;
90:
   if busy then begin bad := true; busy := false; recover; settled end;
   while going do begin
      bad := false; advance;
      if busy then begin
         if phase = scanning then prescan
         else begin
            { a mistake that is only told, or of an earlier line: no code, as RUN needs all lines }
            if phase <> making then errors := 0;
            compileline;
            if errors = 0 then assemble else bad := true
         end;
         busy := false; settled
      end
   end
end.
