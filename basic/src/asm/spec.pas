{ shared by bcasm and basic: the table of instructions, and numbers }

{ what each instruction's operands take }
procedure specs;
var
   i, k, w, s: integer;
begin
   optable;
   for i := 0 to nops - 1 do begin
      w := 0;
      s := 1;
      isjump[i] := false;
      for k := 1 to 4 do
         case spec[i][k] of
            ' ': ;
            'b', 'u': begin
               w := w + 1;
               s := s + 1
            end;
            'w', 'g': begin
               w := w + 1;
               s := s + 2
            end;
            'r', 'R': begin
               w := w + 1;
               s := s + 1 + ord(spec[i][k] = 'R');
               isjump[i] := true
            end;
            'p': begin
               w := w + 1;
               s := s + 3
            end;
            's', 'h': begin
               w := w + 2;
               s := s + 2
            end
         end;
      words[i] := w;
      opsize[i] := s;
      isend[i] := false;
      varies[i] := false
   end;
   words[xlag] := 2;
   words[xstm] := 3;
   words[xref] := 2;
   opsize[xlag] := 3;
   opsize[xstm] := 0;
   opsize[xref] := 3;
   varies[xlits] := true;
   varies[xconw] := true;
   varies[xldlw] := true;
   varies[xstlw] := true;
   varies[xlalw] := true;
   varies[xretw] := true;
   varies[xretfw] := true;
   varies[xldo] := true;
   varies[xsto] := true;
   varies[xidxw] := true;
   varies[xjmpw] := true;
   varies[xjfw] := true;
   isend[xjmpw] := true;
   isend[xretw] := true;
   isend[xretfw] := true;
   isend[xretsub] := true;
end;

