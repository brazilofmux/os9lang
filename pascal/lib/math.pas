program math(output);
{ sin, cos, exp, ln and arctan for p7's P-code programs: the assembler
  adds what a program uses.  The methods and constants are those of Sun's
  fdlibm (Copyright (C) 1993 by Sun Microsystems, Inc., which gives
  permission to use, copy, modify and distribute it freely provided that
  this notice is preserved), good to within 1 unit in the last place.

  A call of scale or expo becomes an instruction of the engine's; their
  bodies here are for trying this file on another machine. }

{ x * 2^n }
function scale(x: real; n: integer): real;
begin
   while n > 0 do begin x := x * 2; n := n - 1 end;
   while n < 0 do begin x := x / 2; n := n + 1 end;
   scale := x
end;

{ the n for which x / 2^n is from 0.5 up to 1; 0 for 0 }
function expo(x: real): integer;
var
   n: integer;
begin
   n := 0;
   x := abs(x);
   if x > 0 then begin
      while x >= 1 do begin x := x / 2; n := n + 1 end;
      while x < 0.5 do begin x := x * 2; n := n - 1 end
   end;
   expo := n
end;

function rtln(x: real): real;
const
   ln2hi = 6.93147180369123816490e-01;
   ln2lo = 1.90821492927058770002e-10;
var
   k: integer;
   f, s, z, w, r, h: real;
begin
   k := expo(x);
   f := scale(x, -k);
   if f < 0.70710678118654752 then begin
      f := f * 2;
      k := k - 1
   end;
   f := f - 1;
   s := f / (2 + f);
   z := s * s;
   w := z * z;
   r := w * (3.999999999940941908e-01 + w * (2.222219843214978396e-01 +
        w * 1.531383769920937332e-01)) +
        z * (6.666666666666735130e-01 + w * (2.857142874366239149e-01 +
        w * (1.818357216161805012e-01 + w * 1.479819860511658591e-01)));
   h := 0.5 * f * f;
   rtln := k * ln2hi - ((h - (s * (h + r) + k * ln2lo)) - f)
end;

function rtexp(x: real): real;
const
   ln2hi = 6.93147180369123816490e-01;
   ln2lo = 1.90821492927058770002e-10;
var
   k: integer;
   hi, lo, r, t, c: real;
begin
   if x < -750 then
      rtexp := 0
   else begin
      k := round(x * 1.44269504088896338700);
      hi := x - k * ln2hi;
      lo := k * ln2lo;
      r := hi - lo;
      t := r * r;
      c := r - t * (1.66666666666666019037e-01 +
           t * (-2.77777777770155933842e-03 +
           t * (6.61375632143793436117e-05 +
           t * (-1.65339022054652515390e-06 +
           t * 4.13813679705723846039e-08))));
      rtexp := scale(1 - ((lo - (r * c) / (2 - c)) - hi), k)
   end
end;

{ sin (q = 0) and cos (q = 1) }
function trig(x: real; q: integer): real;
const
   pio21 = 1.57079632673412561417e+00;    { pi/2, 33 bits at a time }
   pio22 = 6.07710050630396597660e-11;
   pio23 = 2.02226624871116645580e-21;
   pio23t = 8.47842766036889956997e-32;
var
   j, n: integer;
   y, z, r, w, t: real;
begin
   { many turns are taken off, some at a time; y is what x lacks }
   y := 0;
   while abs(x) >= 32768.0 do begin
      j := expo(x) - 17;
      if j < 0 then j := 0;
      n := trunc(scale(x, -j) * 0.15915494309189533577);
      t := x - scale(n * pio21, j + 2);
      w := scale(n * pio22, j + 2);
      x := t - w;
      y := y + (((t - x) - w) - scale(n * pio23, j + 2))
   end;
   if abs(x) > 0.78539816339744830962 then begin
      n := round(x * 6.36619772367581382433e-01);
      t := x - n * pio21;
      w := n * pio22;
      r := t - w;
      w := n * 2.02226624879595063154e-21 - ((t - r) - w) - y;
      x := r - w;
      if expo(n) - expo(x) > 45 then begin
         t := r;
         w := n * pio23;
         r := t - w;
         w := n * pio23t - ((t - r) - w) - y;
         x := r - w
      end;
      y := (r - x) - w;
      q := q + (n mod 4)
   end;
   z := x * x;
   if odd(q) then begin
      r := z * (4.16666666666666019037e-02 +
           z * (-1.38888888888741095749e-03 +
           z * (2.48015872894767294178e-05 +
           z * (-2.75573143513906633035e-07 +
           z * (2.08757232129817482790e-09 +
           z * (-1.13596475577881948265e-11))))));
      t := 0.5 * z;
      w := 1 - t;
      x := w + (((1 - w) - t) + (z * r - x * y))
   end else begin
      t := z * x;
      r := 8.33333333332248946124e-03 +
           z * (-1.98412698298579493134e-04 +
           z * (2.75573137070700676789e-06 +
           z * (-2.50507602534068634195e-08 +
           z * 1.58969099521155010221e-10)));
      x := x - ((z * (0.5 * y - t * r) - y) -
           t * (-1.66666666666666324348e-01))
   end;
   if q mod 4 >= 2 then trig := -x else trig := x
end;

function rtsin(x: real): real;
begin
   rtsin := trig(x, 0)
end;

function rtcos(x: real): real;
begin
   rtcos := trig(x, 1)
end;

function rtatan(x: real): real;
var
   neg: boolean;
   hi, lo, z, w, s: real;
begin
   neg := x < 0;
   x := abs(x);
   hi := 0;
   lo := 0;
   if x >= 2.4375 then begin
      x := -1 / x;
      hi := 1.57079632679489655800e+00;
      lo := 6.12323399573676603587e-17
   end else if x >= 1.1875 then begin
      x := (x - 1.5) / (1 + 1.5 * x);
      hi := 9.82793723247329054082e-01;
      lo := 1.39033110312309984516e-17
   end else if x >= 0.6875 then begin
      x := (x - 1) / (x + 1);
      hi := 7.85398163397448278999e-01;
      lo := 3.06161699786838301793e-17
   end else if x >= 0.4375 then begin
      x := (2 * x - 1) / (2 + x);
      hi := 4.63647609000806093515e-01;
      lo := 2.26987774529616870924e-17
   end;
   z := x * x;
   w := z * z;
   s := z * (3.33333333333329318027e-01 +
        w * (1.42857142725034663711e-01 +
        w * (9.09088713343650656196e-02 +
        w * (6.66107313738753120669e-02 +
        w * (4.97687799461593236017e-02 +
        w * 1.62858201153657823623e-02))))) +
        w * (-1.99999999998764832476e-01 +
        w * (-1.11111104054623557880e-01 +
        w * (-7.69187620504482999495e-02 +
        w * (-5.83357013379057348645e-02 +
        w * (-3.65315727442169155270e-02)))));
   if hi = 0 then x := x - x * s
   else x := hi - ((x * s - lo) - x);
   if neg then rtatan := -x else rtatan := x
end;

begin
end.
