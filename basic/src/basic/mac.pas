{ The routines of prun for blocks of memory, for Free Pascal }
type
   macblock = array [0..8191] of char;
var
   macmem: array [1..200] of ^macblock;
   macused: array [1..200] of boolean;

function blknew(n: integer): integer;
var
   i: integer;
begin
   i := 1;
   while (i < 200) and macused[i] do i := i + 1;
   if macused[i] or (n <> 1) then blknew := 0
   else begin
      if macmem[i] = nil then new(macmem[i]);
      macused[i] := true;
      blknew := i
   end
end;

procedure blkfree(b, n: integer);
begin
   if not macused[b] then writeln('blkfree: ', b);
   macused[b] := false
end;

procedure check(b, o, n: integer);
begin
   if (b < 1) or (o < 0) or (n < 0) or (o + n > 8192) then begin
      writeln('block: ', b, o, n);
      halt(99)
   end;
   if not macused[b] then begin writeln('not used: ', b); halt(99) end
end;

procedure blkget(b, o: integer; var into: char; i, n: integer);
begin
   check(b, o, n);
   if n > 0 then move(macmem[b]^[o], (pchar(@into) + i)^, n)
end;

procedure blkput(b, o: integer; var from: char; i, n: integer);
begin
   check(b, o, n);
   if n > 0 then move((pchar(@from) + i)^, macmem[b]^[o], n)
end;

{ and for files, signals and programs. A line's end is CR for basic }
function cread(f: longint; var b: char; n: int64): int64; cdecl; external 'c' name 'read';
function cwrite(f: longint; var b: char; n: int64): int64; cdecl; external 'c' name 'write';
function cclose(f: longint): longint; cdecl; external 'c' name 'close';
function ccreat(n: pchar; m: longint): longint; cdecl; external 'c' name 'creat';
function copen(n: pchar; m: longint): longint; cdecl; external 'c' name 'open';

function osio(what, path: integer; var buffer: char; i, n: integer): integer;
var b: pchar; k: integer; r: int64;
begin
   flush(output);
   b := pchar(@buffer) + i; k := 0; r := 1;
   case what of
      137: k := cread(path, b[0], n);
      139: begin
         while (k < n) and (r = 1) do begin
            r := cread(path, b[k], 1);
            if r = 1 then begin
               k := k + 1;
               if b[k - 1] = chr(10) then begin b[k - 1] := chr(13); r := 2 end
            end
         end;
         if k = 0 then k := -211
      end;
      140: begin b[n - 1] := chr(10); k := cwrite(path, b[0], n) end;
      143: k := cclose(path)
   end;
   osio := k
end;

function fopen(how: integer; var name: char; i: integer): integer;
var b: pchar; s: array [0..99] of char; k: integer;
begin
   b := pchar(@name) + i; k := 0;
   if b[0] = '@' then b := b + 1;
   while b[k] <> chr(13) do begin s[k] := b[k]; k := k + 1 end;
   s[k] := chr(0);
   if how = 0 then k := copen(@s, 0) else k := ccreat(@s, 420);
   if k < 0 then k := -216;
   fopen := k
end;

function breaks: integer;
begin breaks := 0 end;

procedure cmdline(var into: char; i: integer);
var b: pchar;
begin b := pchar(@into) + i; b[0] := chr(13) end;

function runit(var line: names): integer;
begin writeln(output, '(runs)'); flush(output); runit := 1000 end;

function goon(n: integer): integer;
begin goon := 1000 end;

function myid: integer;
begin myid := 1 end;

function stkleft: integer;
begin stkleft := 9999 end;
