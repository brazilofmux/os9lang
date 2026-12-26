{ --------------------------------------------- where a program has failed }

{ the code from here on is line key k's }
procedure tabline(p, o, k: integer);
begin
   if (p < epage) or (p = epage) and (o < eplace) then begin eline := k; efound := true end
end;
