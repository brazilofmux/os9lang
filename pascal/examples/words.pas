program words(output, book);
{ how often each word is in a file, in the order of the alphabet:
     prun words readme
  book is not input or output, so it is the first name after the
  program's.  Records, pointers and a tree. }
const
   len = 12;
type
   word = packed array [1..len] of char;
   link = ^node;
   node = record
             w: word;
             n: integer;
             left, right: link
          end;
var
   book: text;
   tree: link;
   w, blank: word;
   k, col: integer;
   c: char;

procedure count(var t: link);
begin
   if t = nil then begin
      new(t);
      t^.w := w;
      t^.n := 1;
      t^.left := nil;
      t^.right := nil
   end else if w < t^.w then count(t^.left)
   else if w > t^.w then count(t^.right)
   else t^.n := t^.n + 1
end;

procedure list(t: link);
begin
   if t <> nil then begin
      list(t^.left);
      write(t^.n:4, ' ', t^.w);
      col := col + 1;
      if col mod 4 = 0 then writeln;
      list(t^.right)
   end
end;

begin
   blank := '            ';
   tree := nil;
   k := 0;
   w := blank;
   reset(book);
   while not eof(book) do begin
      read(book, c);                    { a line's end is a blank }
      if c in ['A'..'Z'] then c := chr(ord(c) + 32);
      if c in ['a'..'z'] then begin
         k := k + 1;
         if k <= len then w[k] := c
      end else if k > 0 then begin
         count(tree);
         w := blank;
         k := 0
      end
   end;
   col := 0;
   list(tree);
   if col mod 4 <> 0 then writeln
end.
