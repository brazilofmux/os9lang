program packconf(output);
{ pack and unpack with conformant arrays: each side a global, a local, a
  parameter, or reached through a pointer or an index }
type z4 = packed array [1..4] of char; a10 = array [1..10] of char;
     r = record k: integer; z: z4; a: a10 end;
var ga: a10; gz: z4; i, n: integer; p: ^r; va: array [1..3] of a10; vz: array [1..3] of z4;
procedure reset1;
var i, j: integer;
begin
   for i := 1 to 10 do begin ga[i] := chr(ord('a') + i - 1); p^.a[i] := ga[i];
      for j := 1 to 3 do va[j][i] := chr(ord('a') + i + j) end;
   gz := '1234'; p^.z := '5678'; for j := 1 to 3 do vz[j] := gz
end;
procedure sa(var a: array [l..h: integer] of char);
var i: integer;
begin for i := l to h do write(a[i]); write(' ') end;
procedure sz(var z: packed array [zl..zh: integer] of char);
var i: integer;
begin for i := zl to zh do write(z[i]); write(' ') end;
procedure both(var a: array [l..h: integer] of char; k: integer;
               var z: packed array [zl..zh: integer] of char);
var la: a10; lz: z4;
begin
   la := ga; lz := 'wxyz';
   pack(a, k, z); sz(z);
   z[zl] := '*'; unpack(z, a, k); sa(a);
   pack(a, k, gz); write(gz, ' '); pack(a, k, lz); write(lz, ' ');
   pack(a, k, p^.z); write(p^.z, ' '); pack(a, k, vz[k mod 3 + 1]); write(vz[k mod 3 + 1], ' ');
   pack(ga, k, z); sz(z); pack(la, k, z); sz(z);
   pack(p^.a, k, z); sz(z); pack(va[k mod 3 + 1], k, z); sz(z); writeln;
   z[zh] := '+';
   unpack(gz, a, k); sa(a); unpack(lz, a, k + 1); sa(a); unpack(p^.z, a, k); sa(a);
   unpack(vz[k mod 3 + 1], a, k + 1); sa(a);
   unpack(z, ga, k); sa(ga); unpack(z, la, k); sa(la);
   unpack(z, p^.a, k); sa(p^.a); unpack(z, va[k mod 3 + 1], k + 1); sa(va[k mod 3 + 1]);
   writeln
end;
begin
   new(p);
   for n := 1 to 6 do begin
      reset1; both(va[2], n, vz[3]); reset1; both(ga, n, gz); reset1; both(p^.a, n, p^.z)
   end
end.
