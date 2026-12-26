program packvar(output);
{ pack and unpack with a variable index, to and from var parameters,
  elements and fields, in every order of what is on the stack }
type z4 = packed array [1..4] of char; a10 = array [1..10] of char;
     r = record k: integer; z: z4; a: a10 end;
var a: a10; z: z4; i, n: integer; p: ^r; v: array [1..3] of z4; w: array [1..2] of a10;
procedure one(var x: a10; j: integer; var y: z4);
begin
   pack(x, j, y); write(y, ' ');
   x[1] := '1'; y[1] := '#'; unpack(y, x, j + 1); pack(x, j, y); writeln(y, ' ', x[1])
end;
begin
   for i := 1 to 10 do a[i] := chr(ord('a') + i - 1);
   w[1] := a; w[2] := a; new(p); p^.a := a; p^.k := 5;
   for i := 1 to 5 do begin
      one(w[2], i, v[2]); w[2] := a;
      pack(p^.a, i, v[i mod 3 + 1]); write(v[i mod 3 + 1], ' ');
      pack(a, p^.k, p^.z); write(p^.z, ' ');
      pack(w[i mod 2 + 1], i + 1, z); write(z, ' ');
      unpack(z, p^.a, i); for n := 1 to 10 do write(p^.a[n]);
      unpack(p^.z, w[1], p^.k); for n := 1 to 10 do write(w[1][n]);
      writeln
   end
end.
