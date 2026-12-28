program pageline(output);
{ page ends a line that is not ended (ISO 7185, 6.9.5), wherever the
  buffer of the file happens to be }
var
   f: text;
   i, n, k: integer;
begin
   rewrite(f);
   page(f);
   page(f);
   writeln(f, 'a');
   page(f);
   for n := 250 to 262 do begin
      for i := 1 to n do write(f, 'x');
      page(f);
      writeln(f)
   end;
   write(f, 'abc':300);
   page(f);
   reset(f);
   while not eof(f) do begin
      k := 0;
      while not eoln(f) do begin
         if ord(f^) = 12 then write('p') else k := k + 1;
         get(f)
      end;
      readln(f);
      write(k:4)
   end;
   writeln
end.
