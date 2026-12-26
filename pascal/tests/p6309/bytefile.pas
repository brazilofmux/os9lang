program bytefile(output);
{ files of bytes: every value there and back; the buffer variable }
type byte = 0..255; pt = packed record a: char end;
var f: file of char; g: file of byte; h: file of boolean; r: file of pt;
    c: char; i, bad: integer; b: byte; q: pt;
begin
   bad := 0;
   rewrite(f); for i := 0 to 999 do write(f, chr(i mod 256));
   reset(f); i := 0;
   while not eof(f) do begin read(f, c); if ord(c) <> i mod 256 then bad := bad + 1; i := i + 1 end;
   writeln(i:1, ' ', bad:1);
   rewrite(g); for i := 0 to 255 do begin g^ := 255 - i; put(g) end;
   reset(g); i := 0;
   while not eof(g) do begin if g^ <> 255 - i then bad := bad + 1; b := g^; get(g); i := i + 1 end;
   writeln(i:1, ' ', bad:1, ' ', b:1);
   rewrite(h); write(h, true, false, true);
   reset(h); while not eof(h) do begin write(h^:6); get(h) end; writeln;
   q.a := 'x'; rewrite(r); write(r, q); q.a := 'y'; write(r, q);
   reset(r); while not eof(r) do begin read(r, q); write(q.a) end; writeln
end.
