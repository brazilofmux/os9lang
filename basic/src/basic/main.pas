{ ------------------------------------------- lines one after the other, RUN }

{ after all lines are looked at, or compiled }
procedure lastline;
var c: char;
begin
   if phase = checking then begin
      joined := nest = 0;
      if joined then join;
      if joined then finished(true)
      else if nomemory then nospace       { nor is there if all is compiled }
      else restart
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
         if nomemory then begin freshline; writeln(output, 'out of memory'); errors := 1; nomemory := false end
      end;
      dirty := errors > 0;
      if errors > 0 then writeln(output, errors: 1, ' error(s)');
      finished(errors = 0)
   end
end;

{ on to the next line that must be compiled }
procedure advance;
begin
   if running then if broken then running := false;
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
         progress;
         loadline;
         if phase = scanning then if rro then nrro := nrro + 1
      end
   end
end;

{ line li is compiled, or has a mistake }
procedure settled;
begin
   if (held > 0) and (phase = typing) then directdone(not bad)
   else if phase <> scanning then begin
      if phase = checking then begin
         if bad or declaring or early then restart else keep(true)
      end
      else begin
         keep(not bad);
         if phase = typing then
            if declaring and (bad or (li < nl)) or early then dirty := true
      end;
      if nomemory then nospace
   end
end;

begin
   tables; characters; specs;
   digs1.r := 1.5; bigend := digs1.b[0] <> 0;
   npage0 := 0; nblk := 0; held := 0; nomemory := false; dots := false;
   ended := false; naming := false; seek := false; swide := 0; stat := 1; told := false; quiet := false;
   going := true; busy := false; bad := false; running := false; phase := typing;
   empty; hello;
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
   end;
   goodbye
end.
