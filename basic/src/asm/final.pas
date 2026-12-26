{ shared by bcasm and basic: how an instruction looks at the end }

{ ------------------------------------------------------- its layout }

{ the shortest form of the instruction at k: its operation, and operands
  as spec has them }
procedure final(k: integer; var op: integer; var a: operlist; var s: operands);
var
   i, v: integer;
   long: boolean;
begin
   op := m.code[k];
   long := op >= mark;
   if long then op := op - mark;
   for i := 1 to words[op] do a[i] := m.code[k + i];
   if words[op] > 0 then v := a[1];
   if op = xlag then begin
      op := xconw;
      s := 'h   '
   end else if op = xref then begin
      op := xconw;
      s := 'k   '
   end else begin
      if op = xconw then begin
         if (v = 0) or (v = 1) then op := xc0 + v
         else if (v > 0) and (v <= 255) then op := xconb
      end else if (op = xldlw) or (op = xstlw) or (op = xlalw) or
                  (op = xretw) or (op = xretfw) then begin
         if (v >= -128) and (v <= 127) then op := op - 1
      end else if (op = xldo) or (op = xsto) then begin
         if v = 0 then op := op - 1
      end else if op = xidxw then begin
         a[2] := count(a[1], a[2]);
         if a[3] = 1 then op := xidx1
         else if a[3] = 2 then op := xidx2
         else if (a[2] >= 0) and (a[2] <= 255) and (a[3] >= 0) and
                 (a[3] <= 255) then op := xidxn
      end else if (op = xjmpw) or (op = xjfw) then
         if not long then op := op - 1;
      s := spec[op]
   end
end;

{ the bytes of the instruction at k }
function room(k: integer): integer;
var
   op, v: integer;
begin
   op := m.code[k];
   if op >= mark then room := opsize[op - mark]
   else if not varies[op] then room := opsize[op]
   else if (op = xjmpw) or (op = xjfw) then room := 2
   else if op = xlits then room := 2 + m.code[k + 1]
   else if op = xconw then begin
      v := m.code[k + 1];
      if (v < 0) or (v > 255) then room := 3
      else if v > 1 then room := 2
      else room := 1
   end else if (op = xldlw) or (op = xstlw) or (op = xlalw) or
               (op = xretw) or (op = xretfw) then begin
      v := m.code[k + 1];
      if (v >= -128) and (v <= 127) then room := 2 else room := 3
   end else if (op = xldo) or (op = xsto) then
      room := 1 + ord(m.code[k + 1] <> 0)
   else begin                             { xidxw }
      v := m.code[k + 3];
      if (v = 1) or (v = 2) then room := 5
      else begin
         op := count(m.code[k + 1], m.code[k + 2]);
         if (op >= 0) and (op <= 255) and (v >= 0) and (v <= 255) then
            room := 5
         else room := 7
      end
   end
end;

