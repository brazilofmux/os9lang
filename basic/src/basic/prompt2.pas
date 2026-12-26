{ --------------------------------------------------------------- the prompt }

{ an error of the system's }
procedure oserror(n: integer);
begin
   if n < 0 then n := -n;
   if n = 216 then write(output, 'file not found')
   else if n = 248 then write(output, 'disk full')
   else if n = 214 then write(output, 'no permission')
   else if (n = 207) or (n = 237) then write(output, 'out of memory')
   else write(output, 'error ', n: 1);
   writeln(output)
end;

{ a signal came }
function broken: boolean;
begin
   if breaks = 0 then broken := false
   else begin
      broken := true; okdue := true; quiet := false; phase := typing;
      freshline;
      writeln(output, 'Break')
   end
end;

{ RUN compiles line li, or LOAD has it: something to look at }
procedure progress;
begin if (li mod 10 = 0) and (running or loading) then begin write(output, '.'); dots := true end end;

{ a line from there to m.page: len. Below 0: -1 the end, -2 Break, -3 it is too long, -4 an
  error, that has been told }
procedure getline(path: integer);
var n: integer;
begin
   len := osio(139, path, m.page[0], 0, 300);
   if len < 0 then begin
      n := len;
      if n = -211 then len := -1
      else if (n = -2) or (n = -3) then len := -2
      else begin oserror(n); len := -4 end
   end
   else if len = 0 then len := -1
   else if m.page[len - 1] = chr(13) then len := len - 1
   else if len >= 256 then begin
      repeat n := osio(139, path, m.page[0], 0, 300);
         if n > 0 then if m.page[n - 1] = chr(13) then n := 0
      until n <= 0;
      len := -3
   end;
   p := 0
end;

procedure blanks1;
var more: boolean;
begin
   more := true;
   while more do
      if p >= len then more := false
      else if m.page[p] = ' ' then p := p + 1 else more := false
end;

function adigit: boolean;
begin
   adigit := false;
   if p < len then adigit := m.page[p] in ['0'..'9']
end;

{ a line's number: its key. False if it is too large }
function lineval(var k: integer): boolean;
var a, b: integer; good: boolean;
begin
   a := 0; b := 0; good := true;
   while adigit do begin
      if a > 655 then good := false else a := a * 10 + b;
      b := ord(m.page[p]) - ord('0'); p := p + 1;
      if a > 6552 then good := false
   end;
   if good then k := (a - 3276) * 10 + (b - 8);
   lineval := good
end;

procedure nospace; forward;

{ the rest of m.page is line key k's text; or it has none, and goes }
procedure entered(k: integer);
var i: integer;
begin
   if len - p > linemax then begin
      write(output, 'line '); wkey(k); writeln(output, ': longer than 255 characters')
   end
   else begin
      llen := len - p;
      for i := 1 to llen do begin
         line[i] := m.page[p + i - 1]; caps[i] := capital[line[i]]
      end;
      caps[llen + 1] := ' ';
      changed := true; fit := false;
      enterline(k);
      if nomemory then nospace
   end
end;

{ y or n }
function sure: boolean;
begin
   write(output, ' (y/n)? ');
   getline(0);
   blanks1;
   sure := false;
   if p < len then sure := m.page[p] in ['y', 'Y'];
   if len = -1 then sure := true          { nobody is there }
end;

{ may what is here go? }
function maygo: boolean;
begin
   maygo := true;
   if changed and (nl > 0) then begin
      write(output, 'The program is not saved. Go on'); maygo := sure
   end
end;

{ no program }
procedure nothing1;
begin
   empty; changed := false; fit := false; freejoined; fname[1] := chr(13)
end;

procedure closed(path: integer);
var n: integer;
begin n := osio(143, path, m.page[0], 0, 0) end;

procedure startrun; forward;

{ LOAD has ended, good or not }
procedure loaded(good: boolean);
begin
   closed(lpath); loading := false; quiet := false; okdue := true;
   freshline;
   if good then begin
      changed := false;
      if runafter then startrun
   end
   else begin nothing1; writeln(output, 'nothing is loaded') end
end;

procedure nospace;
begin
   freshline; okdue := true; nomemory := false; running := false; quiet := false; phase := typing;
   writeln(output, 'out of memory');
   if loading then loaded(false)
end;

{ a file's name, into newname, with .bas if it has no "."; false if there is none }
function aname: boolean;
var n: integer; stop: char; dot1: boolean;
begin
   blanks1; n := 0; stop := ' '; dot1 := false;
   if p < len then if m.page[p] = '"' then begin stop := '"'; p := p + 1 end;
   while p < len do
      if m.page[p] = stop then begin p := p + 1; len := p end
      else begin
         if n < namemax - 5 then n := n + 1;
         newname[n] := m.page[p];
         if m.page[p] = '.' then dot1 := true else if m.page[p] = '/' then dot1 := false;
         p := p + 1
      end;
   aname := n > 0;
   if not dot1 then begin
      newname[n + 1] := '.'; newname[n + 2] := 'b'; newname[n + 3] := 'a'; newname[n + 4] := 's';
      n := n + 4
   end;
   newname[n + 1] := chr(13)
end;

{ LOAD: the file is looked through for numbers first }
procedure startload;
var k: integer;
begin
   lpath := fopen(0, newname[1], 0);
   if lpath < 0 then oserror(lpath)
   else begin
      lstep := 10;
      repeat
         getline(lpath);
         if len > 0 then begin blanks1; if adigit then lstep := 1 end
      until (len < 0) and (len <> -3) or (lstep = 1);
      closed(lpath);
      lpath := fopen(0, newname[1], 0);
      nothing1; k := breaks;
      if lpath < 0 then oserror(lpath)
      else begin
         fname := newname; loading := true; quiet := true; okdue := false; lastnum := minint
      end
   end
end;
{ LOAD: one line }
procedure loadline1;
var k: integer; good: boolean;
begin
   getline(lpath);
   if broken or (len = -2) or (len = -4) then loaded(false)
   else if len = -1 then loaded(true)
   else if len = -3 then begin
      freshline;
      writeln(output, 'a line is longer than 255 characters'); loaded(false)
   end
   else begin
      blanks1;
      if p < len then begin
         good := true;
         if adigit then begin
            good := lineval(k);
            if p < len then if m.page[p] = ' ' then p := p + 1;
            if p = len then begin m.page[p] := ''''; len := len + 1 end      { empty, but it may be gone to }
         end
         else begin
            p := 0; good := lastnum <= maxkey - lstep;
            if good then k := lastnum + lstep
         end;
         if good and (nl > 0) then good := k > lastnum;
         if good then begin
            lastnum := k;
            entered(k); progress
         end
         else begin
            freshline;
            write(output, 'numbers of lines not in order, or too large, after line '); wkey(lastnum);
            writeln(output); loaded(false)
         end
      end
   end
end;

{ line i is written: what osio says }
function putline(i, path: integer): integer;
var a, n: integer;
begin
   a := lkey[i];
   if a < 0 then begin a := a + aword + 1; n := a mod 10; a := a div 10 end
   else begin n := (a mod 10 + 8) mod 10; a := a div 10 + (a mod 10 + 8) div 10 + 3276 end;
   m.page[7] := ' '; m.page[6] := chr(n + ord('0')); n := 6;
   while a > 0 do begin n := n - 1; m.page[n] := chr(a mod 10 + ord('0')); a := a div 10 end;
   gethead(i);
   blkget(sblk[lblk[i]], loff[i] + attext, m.page[8], 0, ltext);
   m.page[8 + ltext] := chr(13);
   putline := osio(140, path, m.page[0], n, 9 + ltext - n)
end;

{ which lines: a, a-b, a-, -b, or all. False if that is no range }
function range(var lo, hi: integer): boolean;
var good, one: boolean;
begin
   lo := minint; hi := maxkey; good := true; one := false;
   blanks1;
   if adigit then begin good := lineval(lo); one := true end;
   blanks1;
   if p < len then
      if m.page[p] = '-' then begin
         p := p + 1; one := false; blanks1;
         if adigit then good := lineval(hi) and good;
         blanks1
      end;
   if one then hi := lo;
   if not good or (p < len) then begin writeln(output, 'which lines?'); good := false end;
   range := good
end;

procedure list;
var i, lo, hi, n: integer; more: boolean;
begin
   if range(lo, hi) then begin
      i := lineat(lo); more := true;
      while more do
         if i > nl then more := false
         else if lkey[i] > hi then more := false
         else begin
            n := putline(i, 1); i := i + 1;
            if broken then more := false
            else if n < 0 then begin more := false; oserror(n) end
         end
   end
end;

procedure delete1;
var i, lo, hi: integer; more: boolean;
begin
   blanks1;
   if p = len then writeln(output, 'which lines?')
   else if range(lo, hi) then begin
      i := lineat(lo); more := i <= nl;
      if more then more := lkey[i] <= hi;
      if not more then writeln(output, 'there are none');
      while more do begin
         len := 0; p := 0; entered(lkey[i]);
         more := i <= nl;
         if more then more := lkey[i] <= hi
      end
   end
end;

{ SAVE }
procedure save;
var i, path, n: integer; same, good: boolean;
begin
   blanks1; good := true;
   if p < len then good := aname
   else begin good := fname[1] <> chr(13); newname := fname end;
   if not good then writeln(output, 'SAVE needs a name');
   if good then begin
      same := newname[1] = fname[1]; i := 1;
      while same and (newname[i] <> chr(13)) do begin i := i + 1; same := newname[i] = fname[i] end;
      if not same then begin              { another file is not lost unasked }
         path := fopen(0, newname[1], 0);
         if path >= 0 then begin
            closed(path);
            write(output, 'That file exists. Replace it'); good := sure
         end
      end
   end;
   if good then begin
      path := fopen(1, newname[1], 0);
      if path < 0 then oserror(path)
      else begin
         n := 0; i := 1;
         while (i <= nl) and (n >= 0) do begin n := putline(i, path); i := i + 1 end;
         closed(path);
         if n < 0 then begin oserror(n); writeln(output, 'It is not saved') end
         else begin changed := false; fname := newname end
      end
   end
end;

{ -------------------------------------------------------- RUN }

{ brunlib in memory: false if it is not to be had }
function haslib: boolean;
var i, o, path, n: integer; good: boolean;
begin
   good := true;
   if lib[0] = 0 then begin
      newname := '@brunlib                                ';
      newname[9] := chr(13);
      path := fopen(0, newname[1], 0);
      if path < 0 then begin write(output, 'brunlib: '); oserror(path); good := false end
      else begin
         for i := 0 to 3 do
            if good then begin
               lib[i] := blknew(1);
               if lib[i] = 0 then begin good := false; nospace end
               else
                  for o := 0 to 4 do begin
                     n := osio(137, path, m.page[0], 0, 1536);
                     if n = 1536 then blkput(lib[i], o * 1536, m.page[0], 0, 1536)
                     else if good then begin good := false; writeln(output, 'brunlib is not right') end
                  end
            end;
         closed(path);
         if not good then
            for i := 0 to 3 do begin
               if lib[i] > 0 then blkfree(lib[i], 1);
               lib[i] := 0
            end
      end
   end;
   haslib := good
end;

procedure pageword(i, v: integer);
var hi, lo: integer;
begin bytesof(v, hi, lo); m.page[i] := chr(hi); m.page[i + 1] := chr(lo) end;

{ what went wrong in line eline: error n }
procedure wentwrong(n: integer);
var i: integer;
begin
   efound := false; walk(2);
   if n = 255 then write(output, 'Break') else write(output, 'Error');
   if efound then begin write(output, ' in line '); wkey(eline) end;
   if n < 255 then begin
      write(output, ': ');
      if n > 76 then n := 0;
      blkget(lib[3], textplace, m.page[0], 0, 1536);
      i := 0;
      while n > 0 do begin if m.page[i] = chr(13) then n := n - 1; i := i + 1 end;
      while m.page[i] <> chr(13) do begin write(output, m.page[i]); i := i + 1 end
   end;
   writeln(output)
end;

{ the program that is there runs }
procedure launch;
var i, k, o, status: integer;
begin
   if haslib then begin
      if cb = 0 then cb := blknew(1);
      if cb = 0 then nospace
      else begin
         { a header as in a program's file, engine/bdefs.asm }
         for i := 0 to 31 do m.page[i] := chr(0);
         m.page[0] := 'b'; m.page[1] := 'c'; m.page[2] := 'P'; m.page[3] := '2';
         pageword(4, data0); pageword(8, gtop); m.page[10] := chr(lastcode + 1);
         pageword(18, ln); pageword(20, uadd(gtop, uadd(stk, 1024))); m.page[22] := chr(15);
         m.page[23] := chr(255);
         if ndata > 0 then begin datafrom(1, k, o); m.page[23] := chr(k); pageword(24, o) end;
         for i := 0 to lastcode do pageword(32 + 2 * i, jblk[i]);
         for i := 0 to 3 do pageword(152 + 2 * i, lib[i]);
         blkput(cb, 0, m.page[0], 0, 160);
         newname := 'brun *0000                              ';
         k := cb;
         for i := 10 downto 7 do begin newname[i] := chr(k mod 16 + 64); k := k div 16 end;
         newname[11] := chr(13);
         status := runit(newname);
         i := breaks;
         blkget(cb, 26, hd[0], 0, 4);
         if hd[0] <> chr(0) then begin
            epage := ord(hd[1]); eplace := hdget(2); wentwrong(ord(hd[0]))
         end
         else if (status = 2) or (status = 3) then writeln(output, 'Break')
         else if status <> 0 then begin
            write(output, 'brun: ');
            if status < 0 then status := status + 256;
            oserror(status)
         end
      end
   end
end;

{ RUN is done, or there are mistakes }
procedure finished(good: boolean);
begin
   freshline;
   running := false; quiet := false; phase := typing; okdue := true;
   fit := good;
   if good then launch
end;

procedure startrun;
begin
   if fit and (npage0 > 0) then launch
   else if nl > 0 then begin
      running := true; whole := false; li := 0; nest := 0;
      phase := checking; quiet := true;
      if dirty then restart
   end
end;

{ ---------------------------------------------------- what is typed }

{ is the word at p this one, of n letters? Then p goes behind it }
function wordis(w: text8; n: integer): boolean;
var i, j: integer; same: boolean;
begin
   i := p; j := 1; same := true;
   while same and (i < len) and (j <= n) do begin
      same := capital[m.page[i]] = w[j]; i := i + 1; j := j + 1
   end;
   if j <= n then same := false;
   if same and (i < len) then same := not (capital[m.page[i]] in ['A'..'Z']);
   if same then p := i;
   wordis := same
end;

procedure command;
var k: integer;
begin
   if loading then loadline1
   else begin
      if okdue then begin writeln(output, 'OK'); okdue := false end;
      getline(0); k := breaks;
      if len = -1 then begin
         if maygo then going := false else okdue := true
      end
      else if len = -2 then begin writeln(output); okdue := true end
      else if len = -4 then going := false
      else if len = -3 then writeln(output, 'the line is too long')
      else begin
         blanks1;
         if adigit then begin
            if lineval(k) then begin
               if p < len then if m.page[p] = ' ' then p := p + 1;
               entered(k)
            end
            else writeln(output, 'numbers of lines go up to 65529')
         end
         else if p < len then begin
            okdue := true;
            if wordis('LIST    ', 4) then list
            else if wordis('RUN     ', 3) then begin
               runafter := aname;
               if not runafter then startrun
               else if maygo then startload
            end
            else if wordis('LOAD    ', 4) then begin
               runafter := false;
               if not aname then writeln(output, 'LOAD needs a name')
               else if maygo then startload
            end
            else if wordis('SAVE    ', 4) then save
            else if wordis('DELETE  ', 6) then delete1
            else if wordis('NEW     ', 3) then begin if maygo then nothing1 end
            else if wordis('SYSTEM  ', 6) then going := not maygo
            else writeln(output, 'A line with a number, or RUN LIST DELETE LOAD SAVE NEW SYSTEM')
         end
      end
   end
end;

{ first of all }
procedure hello;
var i: integer;
begin
   i := breaks;
   writeln(output, 'BASIC for NitrOS-9');
   for i := 0 to 3 do lib[i] := 0;
   cb := 0; loading := false; okdue := true; nothing1;
   { basic name: that is loaded }
   cmdline(m.page[0], 0); p := 0; len := 0;
   while m.page[len] <> chr(13) do len := len + 1;
   while (p < len) and (m.page[p] <> ' ') do p := p + 1;
   runafter := false;
   if aname then startload
end;

{ and at the end: all memory outside goes back }
procedure goodbye;
var i: integer;
begin
   nothing1;
   if cb > 0 then blkfree(cb, 1);
   for i := 0 to 3 do if lib[i] > 0 then blkfree(lib[i], 1)
end;
