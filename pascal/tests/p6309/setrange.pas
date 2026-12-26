program setrange(output);
{ set constructors with every mix of constants, variables and calls as
  bounds }
const five = 5;
type s = set of 0..40;
var i, j: integer; t: s; k: array [1..3] of integer;
function f(n: integer): integer;
begin write('f', n:1, ' '); f := n end;
procedure show(x: s);
var n: integer;
begin for n := 0 to 40 do if n in x then write(n:3); writeln end;
begin
   i := 3; j := 8; k[1] := 2; k[2] := 6; k[3] := 1; t := [];
   show([1..i]); show([i..five]); show([i..j]); show([five..j]); show([1..4]);
   show([i + 1..12]); show([2..i * 3]); show([f(2)..f(4)]); show([f(2)..6]); show([1..f(4)]);
   show([k[1]..9]); show([1..k[2]]); show([k[1]..k[2]]); show([k[2]..k[1]]); show([five..k[3]]);
   show([20, 1..i, j, 30..f(33), i * 4..k[1] * 7, 39]); show([1..i] + [5..j] - [2..k[1]]);
   write(5 in [1..j], 9 in [1..j], five in [j..20], i in [1..k[2]], 7 in [1, 3..5, j - 1..j]);
   writeln([1..i] <= [0..j], [1..i] = [1, 2, 3])
end.
