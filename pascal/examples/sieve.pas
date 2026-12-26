program sieve(output);
{ the Byte magazine sieve: the primes among the odd numbers from 3 to
  16383, ten times over.  It prints 1899. }
const
   size = 8190;
var
   flags: packed array [0..size] of boolean;
   i, k, prime, count, pass: integer;
begin
   for pass := 1 to 10 do begin
      count := 0;
      for i := 0 to size do flags[i] := true;
      for i := 0 to size do
         if flags[i] then begin
            prime := i + i + 3;
            k := i + prime;
            while k <= size do begin
               flags[k] := false;
               k := k + prime
            end;
            count := count + 1
         end
   end;
   writeln(count:1, ' primes')
end.
