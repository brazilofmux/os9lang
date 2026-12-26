{ The routines of prun for blocks of memory, for Free Pascal }
type
   macblock = array [0..8191] of char;
var
   macmem: array [1..200] of ^macblock;
   macused: array [1..200] of boolean;

function blknew(n: integer): integer;
var
   i: integer;
begin
   i := 1;
   while (i < 200) and macused[i] do i := i + 1;
   if macused[i] or (n <> 1) then blknew := 0
   else begin
      if macmem[i] = nil then new(macmem[i]);
      macused[i] := true;
      blknew := i
   end
end;

procedure blkfree(b, n: integer);
begin
   if not macused[b] then writeln('blkfree: ', b);
   macused[b] := false
end;

procedure check(b, o, n: integer);
begin
   if (b < 1) or (o < 0) or (n < 0) or (o + n > 8192) then begin
      writeln('block: ', b, o, n);
      halt(99)
   end;
   if not macused[b] then begin writeln('not used: ', b); halt(99) end
end;

procedure blkget(b, o: integer; var into: char; i, n: integer);
begin
   check(b, o, n);
   if n > 0 then move(macmem[b]^[o], into, n)
end;

procedure blkput(b, o: integer; var from: char; i, n: integer);
begin
   check(b, o, n);
   if n > 0 then move(from, macmem[b]^[o], n)
end;
