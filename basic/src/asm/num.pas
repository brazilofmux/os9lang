{ shared by bcasm and basic: numbers, inside the procedure that reads the P-code }

{ hi and lo, times n and d more, in 32 bits }
procedure further(n, d: integer);
var
   a, b, i, s: integer;
begin
   a := hi;
   b := lo;
   hi := 0;
   lo := d;
   for i := 1 to n do begin
      s := wadd(lo, b);
      hi := wadd(wadd(hi, a), ord(ubelow(s, lo)));
      lo := s
   end
end;

{ digits, up to 32 bits, from item[k] on: into hi and lo }
procedure digits(from, base: integer);
var
   d, k: integer;
begin
   hi := 0;
   lo := 0;
   for k := from to len do begin
      if item[k] <= '9' then d := ord(item[k]) - ord('0')
      else d := ord(item[k]) - ord('A') + 10;
      if (d < 0) or (d >= base) then full(26);
      if base = 10 then
         if (hi < 0) or (hi > 3276) then full(26);
      further(base, d)
   end
end;

procedure negate;
begin
   hi := -1 - hi;
   lo := wadd(-1 - lo, 1);
   if lo = 0 then hi := wadd(hi, 1)
end;

{ &H and &O; k: where the & is }
procedure based(k: integer);
begin
   if item[k + 1] = 'H' then digits(k + 2, 16)
   else if item[k + 1] = 'O' then digits(k + 2, 8)
   else digits(k + 1, 8);
   if minus then negate
end;

{ t and exp: the first bit of t[0] set }
procedure normal;
var
   i, c, v: integer;
begin
   while t[0] < 128 do begin
      c := 0;
      for i := 7 downto 0 do begin
         v := t[i] * 2 + c;
         c := v div 256;
         t[i] := v mod 256
      end;
      exp := exp - 1
   end
end;

{ a number, by way of a DOUBLE: t, exp and minus.  Is it 0? }
function zero: boolean;
var
   i, k: integer;
   b: array [0..7] of integer;
   some: boolean;
begin
   getitem;
   minus := item[1] = '-';
   k := 1 + ord(minus);
   if item[k] = '&' then begin
      based(k);
      x.r := lo;
      if lo < 0 then x.r := x.r + 65536.0;
      x.r := x.r + hi * 65536.0
   end else begin
      rewrite(digs);                      { it stays in memory }
      for i := k to len do write(digs, item[i]);
      writeln(digs);
      reset(digs);
      read(digs, x.r);
      if minus then x.r := -x.r
   end;
   some := false;
   for i := 0 to 7 do begin
      if bigend then b[i] := x.b[i] else b[i] := x.b[7 - i];
      if (i > 0) and (b[i] <> 0) then some := true
   end;
   minus := b[0] >= 128;
   if minus then b[0] := b[0] - 128;
   if b[0] <> 0 then some := true;
   zero := not some;
   exp := b[0] * 16 + b[1] div 16;
   b[1] := b[1] mod 16;
   if exp > 0 then b[1] := b[1] + 16 else exp := 1;
   for i := 0 to 5 do t[i] := b[i + 1] mod 32 * 8 + b[i + 2] div 32;
   t[6] := b[7] mod 32 * 8;
   t[7] := 0;
   if some then normal
end;

{ the same for the INTEGER that comes }
function izero: boolean;
var
   i: integer;
begin
   getw;
   izero := n = 0;
   minus := n < 0;
   for i := 1 to 7 do t[i] := 0;
   if n = -word - 1 then begin
      exp := 1038;
      t[0] := 128
   end else if n <> 0 then begin
      n := abs(n);
      exp := 1037;
      while n < 16384 do begin
         n := n * 2;
         exp := exp - 1
      end;
      t[0] := n div 128;
      t[1] := n mod 128 * 2
   end
end;

{ that as a SINGLE, rounded as always, to the even one if it is just half
  way: its two words }
procedure single;
var
   i: integer;
   rest, small: boolean;
begin
   exp := exp - 896;
   if exp >= 255 then full(26);
   small := exp <= 0;
   if exp < -24 then begin
      hi := 0;
      lo := 0
   end else begin
      rest := false;
      while exp <= 0 do begin
         exp := exp + 1;
         rest := rest or odd(t[7]);
         for i := 7 downto 1 do t[i] := t[i] div 2 + ord(odd(t[i - 1])) * 128;
         t[0] := t[0] div 2
      end;
      if small then hi := t[0] else hi := (exp - 1) * 128 + t[0];
      lo := wadd((t[1] - 256 * ord(t[1] >= 128)) * 256, t[2]);
      for i := 4 to 7 do if t[i] <> 0 then rest := true;
      if t[3] mod 128 <> 0 then rest := true;
      if t[3] >= 128 then
         if rest or odd(lo) then begin
            lo := wadd(lo, 1);
            if lo = 0 then hi := hi + 1
         end;
      if hi >= 32640 then full(26)
   end
end;

{ t and exp as a DOUBLE on the stack is }
procedure wide;
var
   i: integer;
begin
   i := 6;
   while i >= 0 do begin
      if t[i] >= 128 then con((t[i] - 256) * 256 + t[i + 1])
      else con(t[i] * 256 + t[i + 1]);
      i := i - 2
   end;
   if minus then con(exp - word - 1) else con(exp)
end;

procedure nothing;
var
   i: integer;
begin
   for i := 1 to 5 do con(0)
end;

{ a SINGLE for the code }
procedure cons;
begin
   if minus then hi := hi - word - 1;
   emit(xcons);
   emit(hi);
   emit(lo)
end;

