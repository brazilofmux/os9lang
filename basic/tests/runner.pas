{$E+}
program runner(output, prog, lib);

{ Runs a program of BASIC from memory, as basic does: a test of brun, and of the routines
  of prun that basic uses.
     prun runner prog brunlib
  prog is a file made by pasm.py -B. }

const
   pgsize = 7680;
   libpg = 56;                            { as in basic/engine/bdefs.asm }
   liblast = 6;                           { brunlib's last part }
type
   buffer = packed array [0..255] of char;
var
   prog, lib: file of char;
   b: buffer;
   head: array [0..25] of integer;
   i, k, n, cb, blk, pages, status, err, line, entries: integer;
   page, off, pg, pl, ln: integer;
   mess: integer;
   c: char;
   on: boolean;

function blknew(n: integer): integer; external;
procedure blkfree(b, n: integer); external;
procedure blkget(b, o: integer; var into: buffer; i, n: integer); external;
procedure blkput(b, o: integer; var from: buffer; i, n: integer); external;
function runit(var line: buffer): integer; external;

{ n bytes from f to block k, from place o on }
procedure copy1(k, o, n: integer);
var
   i, j: integer;
begin
   while n > 0 do begin
      j := 256;
      if n < j then j := n;
      for i := 0 to j - 1 do read(prog, b[i]);
      blkput(k, o, b, 0, j);
      o := o + j;
      n := n - j
   end
end;

procedure copy2(k: integer);
var
   i, o: integer;
begin
   for o := 0 to pgsize div 256 - 1 do begin
      for i := 0 to 255 do read(lib, b[i]);
      blkput(k, o * 256, b, 0, 256)
   end
end;

{ word w into the list of blocks }
procedure entry(p, w: integer);
begin
   b[0] := chr(w div 256);
   b[1] := chr(w mod 256);
   blkput(cb, 32 + 2 * p, b, 0, 2)
end;

function next: integer;
var
   a, b: char;
begin
   read(prog, a, b);
   if ord(a) > 127 then next := (ord(a) - 256) * 256 + ord(b)
   else next := ord(a) * 256 + ord(b)
end;

begin
   reset(prog);
   for i := 0 to 25 do begin
      read(prog, c);
      head[i] := ord(c);
      b[i] := c
   end;
   cb := blknew(1);
   if cb = 0 then halt(9);
   for i := 26 to 31 do b[i] := chr(0);
   if not odd(head[22]) then b[22] := chr(head[22] + 1);     { it ends with brunlib's help }
   blkput(cb, 0, b, 0, 32);
   for i := 32 to 159 do b[i] := chr(0);
   blkput(cb, 32, b, 32, 128);
   copy1(cb, 256, head[6] * 256 + head[7]);
   pages := head[10];
   for i := 0 to pages - 1 do begin
      blk := blknew(1);
      if blk = 0 then halt(9);
      entry(i, blk);
      if i < pages - 1 then copy1(blk, 0, pgsize)
      else                                { the lines come after the last one's code }
         copy1(blk, 0, (head[15] * 256 + head[16] - (pages - 1) * (pgsize div 256)) * 256
                       + head[17] - 26 - (head[6] * 256 + head[7]))
   end;
   reset(lib);
   k := blknew(liblast + 1);
   if k = 0 then halt(9);
   for i := 0 to liblast do begin
      entry(libpg + i, k + i);
      copy2(k + i)
   end;
   b[0] := 'b'; b[1] := 'r'; b[2] := 'u'; b[3] := 'n'; b[4] := ' '; b[5] := '*';
   n := cb;
   for i := 9 downto 6 do begin
      b[i] := chr(n mod 16 + 64);
      n := n div 16
   end;
   b[10] := chr(13);
   status := runit(b);
   blkget(cb, 26, b, 0, 4);
   err := ord(b[0]);
   if err > 0 then begin                  { its line, and the message }
      pg := ord(b[1]);
      pl := ord(b[2]) * 256 + ord(b[3]);
      entries := head[18] * 256 + head[19];
      line := 0;
      on := true;
      for i := 1 to entries do begin
         read(prog, c);
         page := ord(c);
         off := next;
         ln := next;
         if (page > pg) or (page = pg) and (off >= pl) then on := false;
         if on then line := ln
      end;
      write('Error in line ', line: 1, ': ');
      mess := err;
      if mess > 76 then mess := 0;
      while mess > 0 do begin
         read(prog, c);
         if c = chr(13) then mess := mess - 1
      end;
      read(prog, c);
      while c <> chr(13) do begin write(c); read(prog, c) end;
      writeln
   end
   else if status <> 0 then writeln('runner: status ', status: 1);
   blkfree(k, liblast + 1);
   for i := 0 to pages - 1 do begin
      blkget(cb, 32 + 2 * i, b, 0, 2);
      blkfree(ord(b[0]) * 256 + ord(b[1]), 1)
   end;
   blkfree(cb, 1)
end.
