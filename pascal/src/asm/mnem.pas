{ ------------------------------------------------------------ tables }

procedure mnem(n: name; kind, code: integer);
var
   h: integer;
begin
   if nmnem = mnemax then full(1);
   nmnem := nmnem + 1;
   mnname[nmnem] := n;
   mnkind[nmnem] := kind;
   mncode[nmnem] := code;
   h := (ord(n[1]) * 7 + ord(n[2]) * 5 + ord(n[3]) * 3 + ord(n[4]))
        mod (hashmax + 1);
   mnnext[nmnem] := mnhead[h];
   mnhead[h] := nmnem
end;

{ the code of n among the mnemonics of a kind }
function findmnem(var n: name; kind: integer): integer;
var
   i: integer;
   found: boolean;
begin
   i := mnhead[(ord(n[1]) * 7 + ord(n[2]) * 5 + ord(n[3]) * 3 + ord(n[4]))
               mod (hashmax + 1)];
   found := false;
   while (i <> 0) and not found do
      if mnkind[i] <> kind then i := mnnext[i]
      else if mnname[i] = n then found := true
      else i := mnnext[i];
   if found then findmnem := mncode[i] else findmnem := -1
end;

