program manytemp(output);
{ more temporary files than OS-9 has paths for; small ones stay in memory,
  sizes around a buffer's 256 bytes; read, read again, written again }
type ft = file of integer;
var a: array [1..40] of text; b: array [1..8] of ft;
    i, j, k, s, n: integer; c: char;
procedure sum(var f: ft; stop: integer);
var s, n: integer;
begin
   reset(f); s := 0; n := 0;
   while not eof(f) and (n < stop) do begin s := (s + f^) mod 10007; n := n + 1; get(f) end;
   write(n:5, s:6, eof(f):6)
end;
procedure count(var f: text; stop: integer);
var n, l: integer; c: char;
begin
   reset(f); n := 0; l := 0;
   while not eof(f) and (n < stop) do begin
      if eoln(f) then l := l + 1; read(f, c); n := n + 1 end;
   write(n:5, l:3)
end;
procedure own(k: integer);
var t: text; i: integer;
begin
   rewrite(t); for i := 1 to k do write(t, 'x');
   if k > 200 then own(k - 40) else writeln('deep');
   count(t, 1000); writeln
end;
begin
   for i := 1 to 40 do begin rewrite(a[i]); writeln(a[i], 'file ', i:1) end;
   for i := 40 downto 1 do begin reset(a[i]); s := 0;
      while not eoln(a[i]) do begin read(a[i], c); s := s + ord(c) end; write(s:5) end;
   writeln;
   for i := 1 to 8 do begin
      n := 124 + i; rewrite(b[i]); for j := 1 to n do begin b[i]^ := j * i; put(b[i]) end;
      sum(b[i], 1000); sum(b[i], 5); sum(b[i], 127); sum(b[i], 1000);
      rewrite(b[i]); sum(b[i], 9); rewrite(b[i]);
      for j := 1 to n + 128 do begin b[i]^ := j; put(b[i]) end; sum(b[i], 1000); sum(b[i], 128); sum(b[i], 1000);
      rewrite(b[i]); b[i]^ := i; put(b[i]); sum(b[i], 9); sum(b[i], 9); writeln
   end;
   for k := 254 to 258 do begin
      rewrite(a[k - 250]); for i := 1 to k do write(a[k - 250], '.');
      count(a[k - 250], 1000); count(a[k - 250], 255); count(a[k - 250], 1000); writeln
   end;
   own(290)
end.
