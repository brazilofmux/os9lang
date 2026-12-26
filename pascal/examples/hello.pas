program hello(input, output);
{ asks for a name and says hello }
const
   max = 40;
var
   name: packed array [1..max] of char;
   n, i: integer;
begin
   write('What is your name? ');
   n := 0;
   while not eoln and (n < max) do begin
      n := n + 1;
      read(name[n])
   end;
   write('Hello, ');
   for i := 1 to n do write(name[i]);
   writeln('!')
end.
