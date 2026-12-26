program filerec(output);
{ write(f, x) with x in all the places a value can be, longer files than
  a buffer, elements longer than one, and files in turn read and written }
type cs = set of char; rec = record a: packed array [1..5] of char; k: integer end;
     big = array [1..200] of integer; pr = ^rec;
var fr: file of rec; fb: file of big; fi: file of integer; fc: file of char;
    fs: file of cs; t: text;
    r: rec; p: pr; b, d: big; i, j, n: integer; c: char; v: array [1..3] of rec;
    s: cs;
begin
   new(p); p^.a := 'point'; p^.k := 1; r.a := 'local'; r.k := 2;
   v[3].a := 'array'; v[3].k := 3; i := 3;
   rewrite(fr); write(fr, p^, r, v[i]); fr^ := v[i]; fr^.k := 4; put(fr);
   fr^ := p^; put(fr);
   reset(fr); while not eof(fr) do begin write(fr^.a, fr^.k:2, ' '); get(fr) end;
   writeln;
   reset(fr); read(fr, r, p^, v[2]); writeln(r.a, p^.a, v[2].a, r.k + p^.k + v[2].k:3);
   rewrite(fb); for i := 1 to 5 do begin for j := 1 to 200 do b[j] := i * j; write(fb, b) end;
   reset(fb); n := 0;
   for i := 1 to 5 do begin read(fb, d); for j := 1 to 200 do if d[j] <> i * j then n := n + 1 end;
   writeln('big ', n:1, ' ', eof(fb));
   rewrite(fi); for i := 1 to 1000 do write(fi, i, -i);
   reset(fi); n := 0; for i := 1 to 1000 do begin read(fi, j); if j <> i then n := n + 1;
      if fi^ <> -i then n := n + 1; get(fi) end;
   writeln('ints ', n:1, ' ', eof(fi));
   rewrite(fi); reset(fi); writeln('empty ', eof(fi)); rewrite(fi); write(fi, 7); reset(fi);
   writeln(fi^:1); get(fi); writeln(eof(fi));
   rewrite(fc); for c := 'a' to 'z' do write(fc, c); reset(fc); while not eof(fc) do begin write(fc^); get(fc) end; writeln;
   rewrite(fs); write(fs, ['a', 'q'], ['x']); reset(fs); read(fs, s); if 'q' in s then write('q'); if 'x' in fs^ then writeln('x');
   rewrite(t); t^ := 'p'; put(t); write(t, 'ut'); writeln(t); for i := 1 to 300 do write(t, i mod 10:1); writeln(t); page(t);
   reset(t); while not eof(t) do begin n := 0; while not eoln(t) do begin c := t^; get(t); n := n + 1 end; writeln(n:1, ' ', c); readln(t) end
end.
