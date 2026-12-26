program wave(output);
{ a sine wave on its side, and some values: real numbers }
const
   pi = 3.14159265358979;
var
   k, i: integer;
   x: real;
begin
   for k := 0 to 16 do begin
      x := k * pi / 8;
      write(x:7:4, sin(x):9:5, cos(x):9:5);
      for i := 0 to round(20 + 18 * sin(x)) do write(' ');
      writeln('*')
   end;
   writeln('the square root of 2 is ', sqrt(2):17:14);
   writeln('e is                    ', exp(1):17:14)
end.
