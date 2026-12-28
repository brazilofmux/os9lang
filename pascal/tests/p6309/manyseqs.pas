program manyseqs(output);
{ more statement sequences than p7 on the CoCo has room for in one routine: each
  routine gives its own back.  With gotos, inside and out of routines. }
label
   9;
var
   i, n: integer;

procedure p0;
label
   1, 9;
begin
   i := 0;
   if i < 0 then goto 9;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
1:
   i := i + 10;
   if i < 25 then goto 1;
9:
end;

procedure p1;
label
   1, 9;
begin
   i := 1;
   if i < 0 then goto 9;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
1:
   i := i + 10;
   if i < 25 then goto 1;
9:
end;

procedure p2;
label
   1, 9;
begin
   i := 2;
   if i < 0 then goto 9;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
1:
   i := i + 10;
   if i < 25 then goto 1;
9:
end;

procedure p3;
label
   1, 9;
begin
   i := 3;
   if i < 0 then goto 9;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
1:
   i := i + 10;
   if i < 25 then goto 1;
9:
end;

procedure p4;
label
   1, 9;
begin
   i := 4;
   if i < 0 then goto 9;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
1:
   i := i + 10;
   if i < 25 then goto 1;
9:
end;

procedure p5;
label
   1, 9;
begin
   i := 5;
   if i < 0 then goto 9;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
1:
   i := i + 10;
   if i < 25 then goto 1;
9:
end;

procedure p6;
label
   1, 9;
begin
   i := 6;
   if i < 0 then goto 9;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
1:
   i := i + 10;
   if i < 25 then goto 1;
9:
end;

procedure p7;
label
   1, 9;
begin
   i := 7;
   if i < 0 then goto 9;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
1:
   i := i + 10;
   if i < 25 then goto 1;
9:
end;

procedure p8;
label
   1, 9;
begin
   i := 8;
   if i < 0 then goto 9;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
1:
   i := i + 10;
   if i < 25 then goto 1;
9:
end;

procedure p9;
label
   1, 9;
begin
   i := 9;
   if i < 0 then goto 9;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
1:
   i := i + 10;
   if i < 25 then goto 1;
9:
end;

procedure p10;
label
   1, 9;
begin
   i := 10;
   if i < 0 then goto 9;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
1:
   i := i + 10;
   if i < 25 then goto 1;
9:
end;

procedure p11;
label
   1, 9;
begin
   i := 11;
   if i < 0 then goto 9;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
1:
   i := i + 10;
   if i < 25 then goto 1;
9:
end;

procedure p12;
label
   1, 9;
begin
   i := 12;
   if i < 0 then goto 9;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
1:
   i := i + 10;
   if i < 25 then goto 1;
9:
end;

procedure p13;
label
   1, 9;
begin
   i := 13;
   if i < 0 then goto 9;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
1:
   i := i + 10;
   if i < 25 then goto 1;
9:
end;

procedure p14;
label
   1, 9;
begin
   i := 14;
   if i < 0 then goto 9;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
1:
   i := i + 10;
   if i < 25 then goto 1;
9:
end;

procedure p15;
label
   1, 9;
begin
   i := 15;
   if i < 0 then goto 9;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
1:
   i := i + 10;
   if i < 25 then goto 1;
9:
end;

procedure p16;
label
   1, 9;
begin
   i := 16;
   if i < 0 then goto 9;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
1:
   i := i + 10;
   if i < 25 then goto 1;
9:
end;

procedure p17;
label
   1, 9;
begin
   i := 17;
   if i < 0 then goto 9;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
1:
   i := i + 10;
   if i < 25 then goto 1;
9:
end;

procedure p18;
label
   1, 9;
begin
   i := 18;
   if i < 0 then goto 9;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
1:
   i := i + 10;
   if i < 25 then goto 1;
9:
end;

procedure p19;
label
   1, 9;
begin
   i := 19;
   if i < 0 then goto 9;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
   if i = 2 then begin n := n + 1 end else begin n := n + 2 end;
1:
   i := i + 10;
   if i < 25 then goto 1;
9:
end;

procedure leave;
begin
   goto 9
end;

begin
   n := 0;
   p0;
   p1;
   p2;
   p3;
   p4;
   p5;
   p6;
   p7;
   p8;
   p9;
   p10;
   p11;
   p12;
   p13;
   p14;
   p15;
   p16;
   p17;
   p18;
   p19;
   writeln(n:1, i:4);
   leave;
   writeln('never');
9:
   writeln('end')
end.
