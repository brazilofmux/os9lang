program setends(output);
{ the check of a set against its type, element by element and all at once }
type s1 = set of 5..100; s2 = set of 0..255;
var a: s1; b: s2; i, n: integer;
begin
   n := 0;
   for i := 5 to 100 do begin b := [i]; a := b; if i in a then n := n + 1 end;
   b := []; a := b; if a = [] then n := n + 1;
   b := [5..100]; a := b; for i := 0 to 255 do if i in a then n := n + 1;
   writeln(n:1)
end.
