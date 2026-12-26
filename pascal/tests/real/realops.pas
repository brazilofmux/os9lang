program realops(input, output);
{ reads: an operation's number, x and y; writes the result, 17 digits }
var o: integer; x, y: real;
begin
   while not eof do begin
      readln(o, x, y);
      case o of
         0: writeln(x + y: 24);
         1: writeln(x - y: 24);
         2: writeln(x * y: 24);
         3: writeln(x / y: 24);
         4: writeln(sqrt(x): 24);
         5: writeln(ord(x < y): 1, ord(x = y): 1, ord(x > y): 1, ord(x <= y): 1);
         6: writeln(round(x): 1, ' ', trunc(x): 1);
         7: writeln(x: 12: 5, ' ', y: 9);
         8: writeln(sin(x): 24);
         9: writeln(cos(x): 24);
         10: writeln(exp(x): 24);
         11: writeln(ln(x): 24);
         12: writeln(arctan(x): 24);
         13: writeln(sqr(x): 24)
      end
   end
end.
