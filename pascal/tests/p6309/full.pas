program full(output);
{ a heap that must end in "out of memory" }
type p = ^r; r = record next: p; a: array [1..200] of integer end;
var h, q: p;
begin
   h := nil;
   writeln('filling');
   while true do begin new(q); q^.next := h; h := q end
end.
