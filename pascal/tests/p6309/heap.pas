program heap(output);
{ new and dispose in many orders, blocks of three sizes; everything kept
  is still right at the end, and freed space is used again }
type small = record k: integer end;
     mid = record k: integer; a: packed array [1..20] of char end;
     big = record k: integer; a: array [1..100] of integer end;
     ps = ^small; pm = ^mid; pb = ^big;
var s: array [0..19] of ps; m: array [0..19] of pm; b: array [0..7] of pb;
    r, i, j, n, bad: integer;
function rnd(n: integer): integer;
begin
   r := (r * 21 + 7) mod 1009;
   rnd := r mod n
end;
begin
   r := 1; bad := 0; n := 0;
   for i := 0 to 19 do begin s[i] := nil; m[i] := nil end;
   for i := 0 to 7 do b[i] := nil;
   for j := 1 to 3000 do
      case rnd(3) of
         0: begin i := rnd(20);
            if s[i] = nil then begin new(s[i]); s[i]^.k := i end
            else begin if s[i]^.k <> i then bad := bad + 1;
                       dispose(s[i]); s[i] := nil; n := n + 1 end end;
         1: begin i := rnd(20);
            if m[i] = nil then begin new(m[i]); m[i]^.k := i;
               m[i]^.a := 'twenty characters...' end
            else begin
               if m[i]^.k <> i then bad := bad + 1;
               if m[i]^.a <> 'twenty characters...' then bad := bad + 1;
               dispose(m[i]); m[i] := nil; n := n + 1 end end;
         2: begin i := rnd(8);
            if b[i] = nil then begin new(b[i]); b[i]^.k := i;
               b[i]^.a[1] := i; b[i]^.a[100] := -i end
            else begin
               if (b[i]^.k <> i) or (b[i]^.a[1] <> i) or
                  (b[i]^.a[100] <> -i) then bad := bad + 1;
               dispose(b[i]); b[i] := nil; n := n + 1 end end
      end;
   writeln(n:1, ' ', bad:1)
end.
