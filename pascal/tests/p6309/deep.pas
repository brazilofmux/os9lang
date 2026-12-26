program deep(output);
{ recursion that must end in "stack overflow", not in a crash }
var n: integer;
procedure down(k: integer);
var a: array [1..10] of integer;
begin
   a[1] := k; n := n + 1;
   down(k + 1);
   n := n + a[1]
end;
begin
   n := 0;
   writeln('going down');
   down(1)
end.
