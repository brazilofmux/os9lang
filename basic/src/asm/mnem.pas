{ ------------------------------------------------------------ tables }

{ a mnemonic, or a routine's name, is known by a number made of its letters }
procedure mnem(key, code: integer);
begin
   if nmnem = mnemax then full(1);
   nmnem := nmnem + 1;
   mnkey[nmnem] := key;
   mncode[nmnem] := code;
   mnnext[nmnem] := mnhead[key mod (hashmax + 1)];
   mnhead[key mod (hashmax + 1)] := nmnem
end;

function findmnem(key: integer): integer;
var
   i: integer;
begin
   i := mnhead[key mod (hashmax + 1)];
   while i > 0 do
      if mnkey[i] = key then i := -i else i := mnnext[i];
   if i < 0 then findmnem := mncode[-i] else findmnem := -1
end;

