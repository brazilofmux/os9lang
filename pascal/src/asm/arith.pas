{ shared by pasm and BASIC's bcasm: words of 16 bits }

{ a + b as 16 bits, without overflow }
function wadd(a, b: integer): integer;
begin
   if (b > 0) and (a > word - b) then wadd := a - word - 1 + b - word - 1
   else if (b < 0) and (a < -word - 1 - b) then
      wadd := a + word + 1 + (b + word + 1)
   else wadd := a + b
end;

{ a < b, both 0..65535 in 16 bits }
function ubelow(a, b: integer): boolean;
begin
   if (a < 0) = (b < 0) then ubelow := a < b else ubelow := b < 0
end;

{ a + b, both 0..65535 in 16 bits; at most 65535 }
function uadd(a, b: integer): integer;
var
   s: integer;
begin
   s := wadd(a, b);
   if ubelow(s, a) then uadd := -1 else uadd := s
end;

{ the two bytes of v }
procedure bytesof(v: integer; var hi, lo: integer);
begin
   if v < 0 then begin
      v := v + word + 1;
      hi := v div 256 + 128
   end else
      hi := v div 256;
   lo := v mod 256
end;

