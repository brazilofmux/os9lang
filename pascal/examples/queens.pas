program queens(output);
{ eight queens on a chess board, none in reach of another: how many ways
  there are, and a picture of the first.  Sets, and a procedure that
  calls itself. }
const
   n = 8;
type
   index = 1..n;
var
   place: array [index] of index;            { the row in each column }
   rows: set of index;                       { those taken }
   up: set of 2..16;                         { rising diagonals }
   down: set of 0..14;                       { falling ones, + 7 }
   ways: integer;

procedure show;
var
   r, c: index;
begin
   for r := 1 to n do begin
      for c := 1 to n do
         if place[c] = r then write(' Q') else write(' .');
      writeln
   end;
   writeln
end;

procedure try(c: integer);
var
   r: index;
begin
   if c > n then begin
      ways := ways + 1;
      if ways = 1 then show
   end else
      for r := 1 to n do
         if not (r in rows) and not (r + c in up) and
            not (r - c + 7 in down) then begin
            place[c] := r;
            rows := rows + [r];
            up := up + [r + c];
            down := down + [r - c + 7];
            try(c + 1);
            rows := rows - [r];
            up := up - [r + c];
            down := down - [r - c + 7]
         end
end;

begin
   ways := 0;
   rows := [];
   up := [];
   down := [];
   try(1);
   writeln(ways:1, ' ways')
end.
