{ ------------------------------ the test: the table of lines, to the file }

procedure wbyte(v: integer);
begin write(out, chr(v)) end;

procedure wword(v: integer);
var hi, lo: integer;
begin bytesof(v, hi, lo); write(out, chr(hi), chr(lo)) end;

{ line key k's number, in 16 bits }
function erlof(k: integer): integer;
begin if k < 0 then erlof := k + aword + 1 else erlof := k - aword - 1 end;

{ the code from here on is line key k's }
procedure tabline(p, o, k: integer);
begin wbyte(p); wword(o); wword(erlof(k)) end;
