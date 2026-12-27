program sethigh(output);
{ an element just outside, or in the first or last byte }
type s1 = set of 5..100; s2 = set of 0..255;
var a: s1; b: s2;
begin
   b := [6, 101];
   a := b;
   writeln(6 in a)
end.
