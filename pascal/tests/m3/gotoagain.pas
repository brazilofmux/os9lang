{ several gotos out of procedures to the same label, and to two labels }
program gotoagain(output);
label 1, 2, 3;
var n, starts: integer;

procedure leave(k: integer);
   procedure inner;
   begin
      if k = 3 then goto 1;
      if k = 4 then goto 2;
      writeln('inner ', k:1)
   end;
begin
   if k = 1 then goto 1;
   if k = 2 then goto 2;
   inner;
   if k = 5 then goto 1;
   writeln('leave ', k:1)
end;

procedure other(k: integer);
label 1;
   procedure first; begin if k = 6 then goto 1 end;
   procedure second; begin if k = 7 then goto 1; if k = 8 then goto 3 end;
begin
   first; second;
   writeln('other ', k:1);
1: writeln('end of other ', k:1);
   if k = 9 then goto 3
end;

begin
   n := 0;
   writeln('start');
1: writeln('at 1, n = ', n:1);
2: n := n + 1;
   writeln('n = ', n:1);
   if n <= 5 then leave(n) else other(n);
   if n < 12 then goto 2;
3: writeln('at 3, n = ', n:1);
   if n < 9 then goto 2
end.
