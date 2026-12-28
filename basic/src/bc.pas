{$E+}
{<program}
program bc(output, src, obj, sub);
{program>}

{ bc -- a BASIC compiler for NitrOS-9 on a 6309, in ISO 7185 Pascal, compiled
  by p7 for the CoCo and by Free Pascal for other machines.

     bc prog.bas prog.p prog.q

  The language is QBasic 1.1's (docs/design.md). The code is P-code for
  the assembler, a byte for each instruction; engine/pcode.txt lists them. That of SUBs
  goes to prog.q, so that the assembler can read it first.

  Integers here have 16 bits on the CoCo, so nothing may count on more. The code of a
  statement depends only on the table of names, so that lines can later be compiled as
  they are typed.

  An error skips the rest of its line, by a goto to label 90.

  The compiler of basic, for typed lines, is made of this file, too: tools/parts.py takes
  what stands between a name in "<" and the same in ">" from src/basic.pas instead. }

label
   90;

const
   linemax = 255;       { characters in a line, as in QBasic }
   lineend = 256;
   strmax = 255;
   namemax = 40;        { characters in a name }
{<sizes}
   poolmax = 6000;      { characters of all names }
   symmax = 700;        { names, and numbers of lines }
{sizes>}
   hashmax = 63;
   nearmax = 20480;     { bytes of arrays with places of their own in the 64K }
   boundmax = 200;      { bounds of arrays, parameters of functions }
   dimmax = 8;          { indexes of an array }
   nestmax = 24;        { statements in statements }
   litmax = 420;        { characters of a line's numbers }
   kwlen = 9;
   {codes}
{<more}
{more>}
   parbase = 20000;     { places of parameters, see address }
   shared = 30000;      { svis: for all procedures }
   actmax = 60;         { arguments of calls in calls }
   tmpmax = 24;
   lstrmax = 60;        { strings of a procedure }
   intmax = 32767;      { (Free Pascal's own maxint is larger) }
   tab = 9;             { a character }

type
   token = (tname, tint, treal, tstr, teol, tcolon, tcomma, tsemi, tlpar, trpar,
            tplus, tminus, tstar, tslash, tback, tpower, teq, tne, tlt, tle, tgt,
            tge, thash, tdot, tother,
            { reserved words, in the order of kw }
            kabs, kand, kas, kasc, katn, kbeep, kcall, kcase, kcdbl, kchrs,
            kcint, kcircle, kclng, kcls, kcolor, kconst, kcos, kcsng, kchdir, kclose, kcvd, kcvi, kcvl, kcvs, kdata, kdates, kdeclare, kdef, kdefint, kdefsng,
            kdefdbl, kdeflng, kdefstr, kdim, kdo, kdouble, kdraw, kelse, kelseif,
            kend, kendif, keqv, kerase, kerl, kerr, kerror, kexit, kexp, keof, kfix, kfor, kfunction, kfield, kfattr, kfiles, kfree, kgo, kgosub, kget, 
            kgoto, khexs, kif, kimp, kinkeys, kinput, kinputs, kinstr, kint,
            kinteger, kis, kkill, klbound, klcases, klefts, klen, klet, kline,
            klocate, klog, klong, kloop, klset, kloc, klock, klof, klprint, kltrims, kmids, kmod, kmkdir, kmkds, kmkis, kmkls, kmkss, knext, knot, kname, 
            kocts, kon, koption, kopen, kor, kpaint, kpalette, kplay, kpmap, kpoint, kpreset, kprint, kpset, kput, krandom, kread, kredim, krem,
            krestore, kresume, kreturn, krights, krnd, krset, krtrims, kreset, krmdir, kscreen, kselect, kseek, ksgn, kshared,
            ksin, ksingle, ksleep, ksound, kspaces, kspc, ksqr, kstatic, kstep, kstop, kstrs,
            kstring, kstrings, ksub, kswap, ksystem, ktab, ktan, kthen, ktimes,
            ktimer, kto, ktype, kubound, kucases, kuntil, kunlock, kusing, kval, kview, kwend, kwhile, kwidth, kwindow, kwrite, kxor);
   { tyfix: STRING * n, tyrec: a TYPE. Both need another number, sx: n, or the
     entry of the TYPE }
   typ = (tyint, tylng, tysng, tydbl, tystr, tyfix, tyrec);
   { sfixed: a CONST that the program works out as it runs }
   sort = (svar, sconst, sfixed, slabel, sarray, sfunc, sproc, srec, sfield);
   word9 = packed array [1..kwlen] of char;
   names = packed array [1..namemax] of char;
   { an expression: a constant not loaded yet, or code that leaves its value.
     A comparison is not made until its value is needed: a jump may take it. Nor
     is VAL, as it depends on what the value is for.
     An INTEGER constant is v, others are text, in lits, with a sign }
   item = record
             con: boolean;
             ty: typ;
             pend: token;       { the comparison, kval, or teol }
             wide: boolean;     { a SINGLE, but the code left a DOUBLE: see wider }
             v: integer;
             at, len: integer;
             minus: boolean
          end;
   { where a value goes: a variable's place, or its address is on the stack }
   spot = record
             g, off: integer;   { off: how far on it is, in a record }
             ty: typ; x: integer;
             onstack: boolean;
             k, a: integer      { the entry of a whole variable; of an element's array }
          end;
   block = (bif, belse, bfor, bdo, bwhile, bselect, bline);
   modes = (normal, own, mains);
{<types}
{types>}

var
{<files}
   joined: integer;             { on how many more lines the last one went on }
   src: text;
   obj, sub: file of char;       { the P-code: the program's own, and that of SUBs }
{files>}
   kw: array [kabs..kxor] of word9;
   line: packed array [1..linemax] of char;
   caps: packed array [1..lineend] of char;      { the same in capitals, and a blank }
   capital: array [char] of char;
   sign: array [char] of token;         { a token of one character, or tother }
   inword: array [char] of boolean;     { letters, digits and the point }
   blanks: word9;
   llen, lp: integer;           { its length, the next character }
   lineno: integer;             { from 1 }
   told: boolean;               { the code knows this line }
   lnobj, lnsub: integer;       { the line that each file is at }
   ended: boolean;              { no more lines }
   errors: integer;
   minint: integer;             { -32768 }

   tok: token;
   tokat: integer;              { where it begins }
   stat: integer;               { and where its statement does }
   swide: integer;              { is that one wide? 0: not looked at yet, 1, 2: yes }
   seek: boolean;               { entry makes none }
   dashed: boolean;              { the line that was read has a "_" }
   naming: boolean;             { it makes the variable of a FUNCTION's value }
   tval: integer;               { an integer's value }
   tty: typ;                    { a treal's type }
   consting: boolean;           { no variables or functions here }
   lits: packed array [1..litmax] of char;      { the line's numbers, as text }
   nlit, tat, tlen: integer;    { its end; where a treal is, and its length }
   tsuf: char;                  { a name's or number's suffix, or a blank }
   name: names;
   nlen: integer;
   dot: integer;                { the first "." in it, or 0 }
   str: packed array [1..strmax] of char;
   slen: integer;

   big: packed array [1..9] of char;    { of 2147483647 }
   first: array [char] of token;        { the first word with that letter }
   deft: array ['A'..'Z'] of typ;

   pool: packed array [1..poolmax] of char;
   npool: integer;
   sat, slong: array [1..symmax] of integer;    { the name }
   ssort: packed array [1..symmax] of sort;
   sty: packed array [1..symmax] of typ;
   sbare: packed array [1..symmax] of boolean; { without a suffix the name means this one:
                                          a constant, or DIM ... AS }
   sval: array [1..symmax] of integer;  { a variable's G, a constant's value, a
                                          label's L }
   sline: array [1..symmax] of integer; { a label: 0 if it has been seen, else the
                                          first line that goes there. A constant
                                          that is no INTEGER: its text's length,
                                          below 0 for a minus; sval is its place
                                          in pool }
                                        { An array: 0 if its size is known, or
                                          -G of its descriptor; 1 if only the
                                          program knows it; 2: known, but it is made
                                          at the start of its procedure; 3: it was
                                          only named, in a STATIC.
                                          A SUB: 0, a FUNCTION: 1; sval is the P }
   sn: packed array [1..symmax] of char;{ an array's number of indexes, 0 if not
                                          known yet; a function's of parameters.
                                          Its bounds are after low[sb], high[sb];
                                          a parameter's G and type. The parameters
                                          of a SUB or FUNCTION: type, 16 more for
                                          an array }
                                        { A TYPE: sval is its size, 0 if it is not
                                          known yet. Its field: sval is the place in
                                          it, sb the TYPE }
   sx: array [1..symmax] of integer;    { see typ }
   svis: array [1..symmax] of integer;  { a procedure's own: -1. The main program's:
                                          0, or shared, or the procedure that it is
                                          SHARED in. A procedure: has it been seen? }
   sb: array [1..symmax] of integer;
   low, high: array [1..boundmax] of integer;
   nbound: integer;
   slink: array [1..symmax] of integer;
   heads: array [0..hashmax] of integer;
   nsym: integer;

   nlab, nglob: integer;        { the last L and G given out }
   base: integer;               { OPTION BASE }
   arrays: boolean;             { is there an array? Then it is too late for that }
   nears: integer;              { bytes of arrays so far that have a place of their own }
   nest: integer;               { the statements that we are in }
   bkind: array [1..nestmax] of block;
   btop, bexit: array [1..nestmax] of integer;  { labels; 0: not needed yet }
   bvar, blim, bstep, bconst: array [1..nestmax] of integer;
   bty: array [1..nestmax] of typ;      { FOR's and SELECT's }
   bfrom: array [1..nestmax] of integer;        { the line it began in }

   pass: integer;               { 1: only what procedures there are; 2 }
   nproc: integer;
   { the procedure that we are in }
   cur: integer;                { its P; 0: the main program }
   curk: integer;               { and its name's entry }
   infn: boolean;               { it is a DEF FN: names are the main program's }
   auto: boolean;               { variables are in its frame }
   flow: integer;               { how large that is }
   cres: integer;               { the entry of a function's value }
   frec: integer;               { the TYPE whose fields entry looks at }
   intype: integer;             { the TYPE that is being defined, or 0 }
   tx: integer;                 { the other number of astype's type }
   emode: modes;                { which names entry looks at }
   lexit, lpro, lbody, pfrom, pnest: integer;
   msym, mpool, mbound: integer;        { how many there were before it }
   lstr: array [1..lstrmax] of integer; { its strings }
   nlstr: integer;
   resg: array [typ] of integer;        { where functions leave their values }
   park: integer;
   traps: boolean;              { there is ON ERROR: pasm is told of each statement }
   chg, chv: integer;           { the #n of a statement: in chg, or chv }
   litout: boolean;             { a literal may be waiting on TEMPS }
   scall: integer;              { does the statement call a function? as swide }
   { arguments: a stack }
   apl, aty, akd, ads, afx, aof: array [1..actmax] of integer;
   nact: integer;
   { variables for the values of arguments, used again in the next statement }
   tpl: array [1..tmpmax] of integer;
   ttyp: array [1..tmpmax] of typ;
   tpx: array [1..tmpmax] of integer;
   tused: array [1..tmpmax] of boolean;
   ntmp: integer;
   graphics: boolean;           { there is a statement of it }
   lone: boolean;              { see spots }
   gflags: integer;             { what a statement of graphics has, see graph }
   i: integer;
   c: char;
{<store}
{store>}

{ ------------------------------------------------------------- errors }

procedure message(n: integer);
begin
   case n of
    1: write(output, 'line longer than 255 characters');
    2: write(output, 'string not closed on its line');
    3: write(output, 'name too long');
    4: write(output, 'number too large');
    5: write(output, 'not supported yet');
    6: write(output, 'syntax error');
    8: write(output, 'type mismatch');
    9: write(output, 'end of statement expected');
   10: write(output, '")" expected');
   43: write(output, '"," expected');
   37: write(output, '"(" expected');
   38: write(output, 'expression expected');
   11: write(output, '"=" expected');
   12: write(output, 'too many names');
   13: write(output, 'statements nested too deeply');
   14: write(output, 'duplicate label');
   15: write(output, 'label not defined');
   16: write(output, 'line number or label expected');
   17: write(output, 'THEN expected');
   18: write(output, 'TO expected');
   19: write(output, 'NEXT without FOR');
   20: write(output, 'FOR without NEXT');
   21: write(output, 'WEND without WHILE');
   22: write(output, 'WHILE without WEND');
   23: write(output, 'LOOP without DO');
   24: write(output, 'DO without LOOP');
   25: write(output, 'END IF, ELSE or ELSEIF without IF');
   26: write(output, 'block IF without END IF');
   27: write(output, 'variable expected');
   28: write(output, 'duplicate definition');
   29: write(output, 'a constant cannot be given a value');
   30: write(output, 'EXIT not within a loop of that kind');
   31: write(output, 'constant expected');
   32: write(output, 'CASE or END SELECT without SELECT');
   33: write(output, 'SELECT without END SELECT');
   34: write(output, 'GOTO or GOSUB expected');
   35: write(output, 'letter expected');
   36: write(output, 'overflow');
   39: write(output, 'wrong number of indexes');
   40: write(output, 'array too large');
   41: write(output, 'function not defined');
   42: write(output, 'array not defined');
   44: write(output, 'parameter type mismatch');
   45: write(output, 'wrong number of arguments');
   46: write(output, 'SUB not defined');
   47: write(output, 'SUB, FUNCTION or DEF within another, or within a statement');
   48: write(output, 'END or EXIT without SUB, FUNCTION or DEF');
   49: write(output, 'SUB, FUNCTION or DEF without END');
   50: write(output, 'type not defined');
   51: write(output, 'element not defined');
   52: write(output, 'STRING * n expected');
   53: write(output, 'TYPE without END TYPE');
   54: write(output, 'RESUME is for the main program');
   55: write(output, 'AS expected');
   56: write(output, '";" expected');             { 57 to 59 are basic's own, in basic.pas }
   60: write(output, 'reserved word, or not supported yet');
   61: write(output, 'CASE expected')
   end
end;

{<tell}
procedure tell(n, l: integer);
begin
   if pass = 2 then begin
      write(output, 'bc: line ', l: 1, ': '); message(n); writeln(output);
      errors := errors + 1
   end
end;

procedure error(n: integer);
begin tell(n, lineno); goto 90 end;
{tell>}

{ ------------------------------------------------------------- lines, tokens }

{ does the text from there on go on in the next line? Then a "_" is in it, not in a string, a
  remark or DATA, nor behind a name, and what follows that is a remark. llen is what there is before it }
function goeson(from: integer): boolean;
var i, j: integer; on, quoted: boolean;
begin
   goeson := false; on := dashed; quoted := false; i := from;
   while on and (i <= llen) do begin
      if line[i] = '"' then quoted := not quoted
      else if quoted then
      else if line[i] = '''' then on := false
      else if inword[caps[i]] then begin       { a word: REM and DATA end it }
         j := i;
         while (j < llen) and inword[caps[j + 1]] do j := j + 1;
         if j = i + 2 then on := (caps[i] <> 'R') or (caps[i + 1] <> 'E') or (caps[j] <> 'M')
         else if j = i + 3 then on := (caps[i] <> 'D') or (caps[i + 1] <> 'A') or (caps[i + 2] <> 'T') or (caps[j] <> 'A');
         i := j
      end
      else if line[i] = '_' then begin
         on := i > 1; if on then on := inword[caps[i - 1]];
         if on then on := false else begin goeson := true; llen := i - 1 end
      end;
      i := i + 1
   end
end;

{<readline}
procedure readline;
var c: char; n, from: integer; more, long: boolean;
begin
   n := 0; lp := 1; llen := 0;
   if eof(src) then ended := true
   else begin
      lineno := lineno + joined + 1; joined := -1; told := false; nlit := 0; consting := false; long := false;
      repeat
         from := n + 1; joined := joined + 1;
         dashed := false;
         while not eoln(src) do begin
            read(src, c); if c = '_' then dashed := true;
            if n < linemax then begin
               n := n + 1; line[n] := c; caps[n] := capital[c]
            end
            else if c <> ' ' then long := true
         end;
         readln(src); llen := n; more := false;
         if not long then if goeson(from) then begin n := llen; more := not eof(src) end
      until not more;
      if long then begin llen := 0; tell(1, lineno) end;
      caps[llen + 1] := ' '
   end
end;
{readline>}

function letter(c: char): boolean;
begin letter := (c >= 'A') and (c <= 'Z') end;

function digit(c: char): boolean;
begin digit := (c >= '0') and (c <= '9') end;

{ the next character, a blank at the line's end, letters as capitals }
function look: char;
begin
   if lp > llen then look := ' ' else look := caps[lp]
end;

procedure suffix;
var c: char;
begin
   c := look; tsuf := ' ';
   if (c = '%') or (c = '&') or (c = '!') or (c = '#') or (c = '$') then begin
      tsuf := c; lp := lp + 1
   end
end;

procedure word;
var c: char; k: token; w: word9; i: integer; more: boolean;
begin
   nlen := 0; dot := 0; c := look;
   while inword[c] do begin
      if nlen = namemax then error(3);
      nlen := nlen + 1; name[nlen] := c;
      if c = '.' then if dot = 0 then dot := nlen; lp := lp + 1; c := caps[lp]
   end;
   if (nlen = 2) and (c = ' ') then if (name[1] = 'F') and (name[2] = 'N') then begin
      while (lp < llen) and (look = ' ') do lp := lp + 1;       { FN A is FNA }
      c := look;
      while inword[c] and (nlen < namemax) do begin
         nlen := nlen + 1; name[nlen] := c; lp := lp + 1; c := look
      end
   end;
   suffix; tok := tname; i := nlen; if tsuf = '$' then i := i + 1;
   if (i <= kwlen) and ((tsuf = ' ') or (tsuf = '$')) then begin
      w := blanks;
      for i := 1 to nlen do w[i] := name[i];
      if tsuf = '$' then w[nlen + 1] := '$';
      k := first[w[1]];
      if k <> tother then begin
         more := true;
         while more do
            if kw[k] = w then begin tok := k; more := false end
            else if k = kxor then more := false
            else begin
               k := succ(k); if kw[k][1] <> w[1] then more := false
            end
      end;
      if tok <> tname then tsuf := ' ';
      if tok = krem then tok := teol
   end
end;

{ a character of a number that is no INTEGER }
procedure lit(c: char);
begin
   if nlit = litmax then error(4);
   nlit := nlit + 1; lits[nlit] := c
end;

{ &H and &O: an INTEGER of 16 bits, else a LONG, whose text goes on as it is }
procedure based;
var base, d, n: integer; c: char; on, more: boolean;
begin
   lp := lp + 1; base := 8; tok := tint; tval := 0; n := 0;
   tat := nlit; lit('&');
   if look = 'H' then begin base := 16; lp := lp + 1 end
   else if look = 'O' then lp := lp + 1;
   if base = 16 then lit('H') else lit('O');
   on := true; more := false;
   while on do begin
      c := look; d := 99;
      if digit(c) then d := ord(c) - ord('0')
      else if letter(c) then d := ord(c) - ord('A') + 10;
      if d >= base then on := false
      else begin
         lit(c); lp := lp + 1; more := true;
         if (n > 0) or (d > 0) then n := n + 1;
         { the top bits must be 0 before the others move up }
         if base = 16 then begin
            if (tval < 0) or (tval > 4095) then tok := treal
            else if tval > 2047 then tval := tval - 4096;
            if n > 8 then error(4)
         end
         else begin
            if (tval < 0) or (tval > 8191) then tok := treal
            else if tval > 4095 then tval := tval - 8192;
            if (n > 11) or (n = 11) and (lits[nlit - 10] > '3') then error(4)
         end;
         if tok = tint then tval := tval * base + d
      end
   end;
   if not more then error(6);
   suffix;
   if tsuf = '&' then tok := treal
   else if tsuf = '%' then begin if tok = treal then error(36) end
   else if tsuf <> ' ' then error(6);
   tty := tylng; tlen := nlit - tat; if tok = tint then nlit := tat
end;

{ up to 32767 it is an INTEGER; its digits are also in name, for a line's number.
  A point or an exponent makes a SINGLE, but a DOUBLE with more than 7 digits,
  # or D. Other whole numbers are LONG, or DOUBLE beyond that }
procedure number;
var d, digits, point: integer; c: char; plain: boolean;
   procedure run;
   begin
      c := look;
      while digit(c) do begin lit(c); lp := lp + 1; c := look end
   end;
begin
   tok := tint; tval := 0; nlen := 0; c := look; tat := nlit; plain := true;
   digits := 0; point := 0;
   while digit(c) or (c = '.') and (point = 0) do begin
      if c = '.' then begin
         point := 1; plain := false;
         if nlit = tat then lit('0')
      end
      else begin
         d := ord(c) - ord('0'); digits := digits + 1;
         if plain then begin
            if (nlen > 0) or (d > 0) then if nlen < namemax then begin
               nlen := nlen + 1; name[nlen] := c
            end;
            if (tval > 3276) or (tval = 3276) and (d > 7) then tok := treal
            else if tok = tint then tval := tval * 10 + d
         end
      end;
      lit(c); lp := lp + 1; c := look
   end;
   if lits[nlit] = '.' then nlit := nlit - 1;
   if digits = 0 then error(6);
   if plain and (nlen = 0) then begin nlen := 1; name[1] := '0' end;
   tty := tysng; if digits > 7 then tty := tydbl;
   if (c = 'E') or (c = 'D') then begin
      if c = 'D' then tty := tydbl;
      plain := false; lit('E'); lp := lp + 1; c := look;
      if (c = '+') or (c = '-') then begin lit(c); lp := lp + 1 end;
      if digit(look) then run else lit('0')
   end
   else if plain then begin
      tty := tylng;
      if nlen > 10 then tty := tydbl
      else if nlen = 10 then begin       { 2147483647? }
         c := '0'; d := 1;
         while (d <= 9) and (c = '0') do begin
            if name[d] < big[d] then c := '-'
            else if name[d] > big[d] then c := '+';
            d := d + 1
         end;
         if (c = '+') or (c = '0') and (name[10] > '7') then tty := tydbl
      end
   end;
   suffix;
   if tsuf = '%' then begin if tok <> tint then error(36) end
   else if tsuf <> ' ' then begin
      if (tsuf = '&') and not plain then error(6);
      plain := false;
      if tsuf = '!' then tty := tysng
      else if tsuf = '#' then tty := tydbl
      else if tsuf = '&' then tty := tylng
      else error(6)
   end;
   if not plain then tok := treal;
   if tok = tint then nlit := tat else tlen := nlit - tat
end;

{ is the "." at lp followed by a letter? }
function dotted: boolean;
begin
   dotted := false;
   if lp < llen then dotted := line[lp + 1] in ['A' .. 'Z', 'a' .. 'z']
end;

procedure next;
var c: char; on: boolean; i: integer;
begin
   tokat := lp;
   if lp > llen then c := '''' else c := caps[lp];
   while (c = ' ') or (ord(c) = tab) do begin
      lp := lp + 1;
      if lp > llen then c := '''' else c := caps[lp]
   end;
   if (c >= 'A') and (c <= 'Z') then word
   else if sign[c] <> tother then begin
      tok := sign[c]; lp := lp + 1;
      if tok in [teq, tlt, tgt] then begin
         i := lp; c := look; on := true;
         while (c = ' ') and (lp < llen) do begin lp := lp + 1; c := look end;
         if tok = teq then begin
            if c = '<' then tok := tle else if c = '>' then tok := tge else on := false
         end
         else if tok = tlt then begin
            if c = '=' then tok := tle else if c = '>' then tok := tne else on := false
         end
         else if c = '=' then tok := tge else if c = '<' then tok := tne else on := false;
         if on then lp := lp + 1 else lp := i
      end
   end
   else if (c = '.') and dotted then begin
      lp := lp + 1; word; tok := tdot
   end
   else if digit(c) or (c = '.') then number
   else if c = '"' then begin
      lp := lp + 1; slen := 0; on := true;
      while on do
         if lp > llen then on := false       { QBasic closes it itself }
         else begin
            c := line[lp]; lp := lp + 1;
            if c = '"' then on := false
            else begin slen := slen + 1; str[slen] := c end
         end;
      tok := tstr
   end
   else if c = '''' then tok := teol         { a remark, or the line's end }
   else if c = '&' then based
   else error(6)
end;

{ -------------------------------------------------------------- names }

{ may the name of entry k be used here? }
function seen(k: integer): boolean;
var v: integer;
begin
   v := svis[k];
   if ssort[k] = sfield then seen := sb[k] = frec
   else if ssort[k] in [slabel, sfunc, sproc, srec] then seen := true
   else if emode = own then seen := (v = -1) or (cur = 0)
   else if emode = mains then seen := v <> -1
   else seen := (v = -1) or (cur = 0) or infn or (v = shared) or (v = cur) or
                (ssort[k] in [sconst, sfixed])
end;

{ is the name one of QBasic's words that mean nothing here? Else PEEK(5) would be an array's element }
function refused: boolean;
type run = packed array [1..60] of char;
var hit: boolean; c: char;
   procedure words(r: run);
   var i, j: integer;
   begin
      i := 1;
      while not hit and (i < 60) do begin
         if r[i] = c then begin
            j := 1;
            while (j < nlen) and (r[i + j] = name[j + 1]) do j := j + 1;
            if j >= nlen then
               if tsuf = '$' then hit := r[i + nlen] = '$' else hit := r[i + nlen] = ' '
         end;
         while r[i] <> ' ' do i := i + 1;
         while (r[i] = ' ') and (i < 60) do i := i + 1
      end
   end;
begin
   hit := false; c := name[1];
   if (nlen >= 3) and (nlen <= 7) then begin
      words('ACCESS ALIAS ANY APPEND BASE BINARY BLOAD BSAVE BYVAL CDECL ');
      words('CHAIN CLEAR COM COMMON CSRLIN CVDMBF CVSMBF ENVIRON ERDEV   ');
      words('FRE INP IOCTL KEY LIST LOCAL LPOS OFF OUT OUTPUT PCOPY PEEK ');
      words('PEN POKE POS RANDOM RUN SADD SEG SETMEM SHELL SIGNAL STICK  ');
      words('STRIG TROFF TRON UEVENT VARPTR VARSEG WAIT COMMAND$ ERDEV$  ');
      words('ENVIRON$ IOCTL$ MKDMBF$ MKSMBF$ VARPTR$ CALLS               ')
   end
   else if nlen = 2 then hit := (c = 'F') and (name[2] = 'N');
   refused := hit
end;

{ is it a SUB's or FUNCTION's, whose name nothing else may have? h: where to look }
function isproc(h: integer): boolean;
var k, i: integer; hit: boolean;
begin
   k := heads[h]; hit := false;
   while (k <> 0) and not hit do begin
      if (ssort[k] = sproc) and (slong[k] = nlen) then begin
         i := 1; hit := true;
         while hit and (i <= nlen) do
            if pool[sat[k] + i] = name[i] then i := i + 1 else hit := false
      end;
      k := slink[k]
   end;
   isproc := hit
end;

{ the entry for the name just read, of this sort and type; made if there is
  none, or 0 if seek is on. Variables and constants of one name and type are one entry; a label, an
  array and a function are others }
function entry(like: sort; t: typ): integer;
var h, i, k: integer; hit, bare: boolean; o: sort;
begin
   h := nlen; bare := tsuf = ' ';
   for i := 1 to nlen do h := (h * 7 + ord(name[i])) mod (hashmax + 1);
   k := heads[h]; hit := false;
   while (k <> 0) and not hit do begin
      o := ssort[k]; if (o = sconst) or (o = sfixed) then o := svar;
      if (slong[k] = nlen) and (o = like) then
         if (like in [slabel, srec, sfield]) or (sty[k] = t) or bare and sbare[k] or
            (t = tystr) and (sty[k] = tyfix) then if seen(k) then begin
            i := 1; hit := true;
            while hit and (i <= nlen) do
               if pool[sat[k] + i] = name[i] then i := i + 1 else hit := false
         end;
      if not hit then k := slink[k]
   end;
   if (k = 0) and not seek then begin
      if like in [svar, sconst, sfixed, sarray, sfunc, sproc] then begin
         if refused then error(60);
         if (like <> sproc) and not naming then if isproc(h) then error(28)
      end;
      if (nsym = symmax) or (npool + nlen > poolmax) then error(12);
      nsym := nsym + 1; k := nsym;
      sat[k] := npool; slong[k] := nlen;
      for i := 1 to nlen do pool[npool + i] := name[i];
      npool := npool + nlen;
      sty[k] := t; sbare[k] := false; slink[k] := heads[h]; heads[h] := k;
      if like = sarray then arrays := true;
      svis[k] := 0; sx[k] := 0; sb[k] := 0;
      if not (like in [slabel, sfunc, sproc, srec, sfield]) and (cur > 0) then
         if emode = mains then svis[k] := cur
         else if (emode = own) or not infn then svis[k] := -1;
      ssort[k] := like; sval[k] := 0; sline[k] := 0; sn[k] := chr(0);
{<made}
{made>}
      if like = slabel then begin
         nlab := nlab + 1; sval[k] := nlab; sline[k] := lineno
      end
   end;
{<found}
{found>}
   entry := k
end;

{ the type that the suffix gives, or the first letter }
function typeof: typ;
begin
   case tsuf of
      '%': typeof := tyint;
      '&': typeof := tylng;
      '!': typeof := tysng;
      '#': typeof := tydbl;
      '$': typeof := tystr;
      ' ': typeof := deft[name[1]]
   end
end;

function newlabel: integer;
begin nlab := nlab + 1; newlabel := nlab end;

{ the bytes of a t }
function sizeof(t: typ): integer;
begin
   if t = tyint then sizeof := 2 else if t = tydbl then sizeof := 8
   else sizeof := 4
end;

{ the same for all types }
function size(t: typ; x: integer): integer;
begin
   if t < tyfix then size := sizeof(t)
   else if t = tyfix then size := x
   else begin if sval[x] = 0 then error(50); size := sval[x] end
end;

function kind(n: integer): typ;
var t: typ;
begin
   n := n mod 16; t := tyint; while ord(t) < n do t := succ(t); kind := t
end;

{ Where something is, its place: the number of a G; below 0: from a procedure's U;
  from parbase on: its address is that far from U }

{<emit3}
{ both: most instructions are these three bytes }
procedure emit3(m, v: integer);
var h, l: integer;
begin
   if v < 0 then begin v := v + intmax + 1; h := v div 256 + 128 end
   else h := v div 256;
   l := v mod 256;
   if cur > 0 then write(sub, chr(m), chr(h), chr(l)) else write(obj, chr(m), chr(h), chr(l))
end;

{ what has an order of its own goes to the program's file always: a byte; }
procedure mainb(v: integer);
begin write(obj, chr(v)) end;

{ an instruction, unless it is below 0, and a word that is not negative }
procedure mainw(m, v: integer);
begin
   if m >= 0 then mainb(m);
   mainb(v div 256); mainb(v mod 256)
end;

{ n bytes of storage }
function storage(n: integer): integer;
begin
   nglob := nglob + 1; mainw(ybss, nglob); mainw(-1, n);
   storage := nglob
end;
{emit3>}

{ n bytes in the frame }
function local(n: integer): integer;
begin flow := flow + n; local := -flow end;

{ a place for a t }
function newvar(t: typ): integer;
var g: integer;
begin
   if auto then begin
      g := local(sizeof(t));
      if t = tystr then begin
         if nlstr = lstrmax then error(12);
         nlstr := nlstr + 1; lstr[nlstr] := g
      end;
      newvar := g
   end
   else newvar := storage(sizeof(t))
end;

function newplace(t: typ; x: integer): integer;
begin
   if t < tyfix then newplace := newvar(t)
   else if auto then newplace := local(size(t, x))
   else newplace := storage(size(t, x))
end;

{ the variable or constant just named; a variable gets its place }
function variable: integer;
var k: integer;
begin
   k := entry(svar, typeof);
   if (ssort[k] = svar) and (sval[k] = 0) then sval[k] := newplace(sty[k], sx[k]);
   variable := k
end;

{ is what was read a line's number or a name? 1.5 is none }
procedure isline;
var i: integer;
begin
   if not (tok in [tint, treal, tname]) then error(16);
   if tok = treal then
      for i := tat + 1 to tat + tlen do if not digit(lits[i]) then error(16)
end;

{<target}
{ a label, a name or a number, that code goes to: its L }
function target: integer;
begin
   isline;
   target := sval[entry(slabel, tyint)]; next
end;

{ the same for a jump: it must be in this procedure. sb is that procedure + 1 }
function dest: integer;
var k: integer;
begin
   isline;
   k := entry(slabel, tyint); next;
   if sb[k] = 0 then sb[k] := cur + 1
   else if sb[k] <> cur + 1 then error(15);
   dest := sval[k]
end;
{target>}

{ --------------------------------------------------------------- code }

{ The P-code is for bcasm: a byte for the instruction, x... and y..., then its operands,
  words mostly; design.md has all }

{<emit}
{ a byte of code: what is in a SUB goes to a file of its own }
procedure emit(v: integer);
begin if cur > 0 then write(sub, chr(v)) else write(obj, chr(v)) end;
{emit>}

procedure emitw(v: integer);
begin
   if v < 0 then begin
      v := v + intmax + 1; emit(v div 256 + 128)
   end
   else emit(v div 256);
   emit(v mod 256)
end;

{ an instruction without operands }
procedure op0(m: integer);
begin emit(m) end;

{ a run-time routine }
procedure rt(m: integer);
begin
   if m < 256 then emit(yrt) else begin emit(yrtl); m := m - 256 end;
   emit(m)
end;

procedure op1(m: integer; v: integer);
begin
   if (m = xconw) and (v >= 0) and (v <= 255) then begin emit(ycon8); emit(v) end
   else emit3(m, v)
end;

procedure opg(m: integer; g: integer);
begin emit3(m, g) end;

{ the address of what is o bytes on from a place }
procedure addrat(g, o: integer);
begin
   if g >= parbase then begin
      op1(xldlw, g - parbase); if o <> 0 then op1(xadpw, o)
   end
   else if g < 0 then op1(xlalw, g + o)
   else if o = 0 then opg(ylag, g)
   else begin op1(yoff, o); opg(ylag, g) end
end;

procedure address(g: integer);
begin addrat(g, 0) end;

procedure rtg(m: integer; g: integer);     { with the address of g }
begin address(g); rt(m) end;

{ is it a G? }
function global(g: integer): boolean;
begin global := (g > 0) and (g < parbase) end;

procedure opl(m: integer; l: integer);
begin emit3(m, l) end;

procedure place(l: integer);
begin emit3(ylabel, l) end;

{ a literal: the string just read }
procedure literal;
var i: integer;
begin
   emit(ylits); emit(slen);
   for i := 1 to slen do emit(ord(str[i]))
end;

{ an empty one }
procedure nostring;
begin emit(ylits); emit(0) end;

{ the same for strings; and for SINGLEs. A comparison leaves two integers, to be
  compared so }
procedure strop(t: token);
begin
   if t = tplus then rt(rscat)
   else begin
      if not (t in [teq, tne, tlt, tle, tgt, tge]) then error(8);
      rt(rscmp); op1(xconw, 0)
   end
end;

procedure fop(t: token);
begin
   case t of
      tplus: op0(xfadd);
      tminus: op0(xfsub);
      tstar: op0(xfmul);
      tslash: op0(xfdiv);
      teq, tne, tlt, tle, tgt, tge: begin
         op0(xfcmp); op1(xconw, 0)
      end
   end
end;

procedure operator(t: token);
begin
   case t of
      tplus: op0(xadd);
      tminus: op0(xsub);
      tstar: op0(xmul);
      tback: op0(xdiv);
      kmod: op0(xmod);
      teq: op0(xeq);
      tne: op0(xne);
      tlt: op0(xlt);
      tle: op0(xle);
      tgt: op0(xgt);
      tge: op0(xge);
      kand: op0(xand);
      kor: op0(xorr);
      kxor: op0(xxor);
      keqv: op0(xeqv);
      kimp: op0(ximp)
   end
end;

{ LONG's, DOUBLE's }
procedure lop(t: token);
begin
   case t of
      tplus: rt(rladd);
      tminus: rt(rlsub);
      tstar: rt(rlmul);
      tback: rt(rldiv);
      kmod: rt(rlmod);
      kand: rt(rland);
      kor: rt(rlor);
      kxor: rt(rlxor);
      keqv: rt(rleqv);
      kimp: rt(rlimp);
      teq, tne, tlt, tle, tgt, tge: begin
         rt(rlcmp); op1(xconw, 0)
      end
   end
end;

procedure dop(t: token);
begin
   case t of
      tplus: rt(rdadd);
      tminus: rt(rdsub);
      tstar: rt(rdmul);
      tslash: rt(rddiv);
      teq, tne, tlt, tle, tgt, tge: begin
         rt(rdcmp); op1(xconw, 0)
      end
   end
end;

{ of two values of a type; those of a comparison are then compared }
procedure numop(t: token; ty: typ);
begin
   case ty of
      tyint: if not (t in [teq, tne, tlt, tle, tgt, tge]) then operator(t);
      tylng: lop(t);
      tysng: fop(t);
      tydbl: dop(t)
   end
end;

function opposite(t: token): token;
begin
   case t of
      teq: opposite := tne;
      tne: opposite := teq;
      tlt: opposite := tge;
      tle: opposite := tgt;
      tgt: opposite := tle;
      tge: opposite := tlt
   end
end;

function isfn: boolean;
begin
   isfn := false;
   if nlen > 2 then isfn := (name[1] = 'F') and (name[2] = 'N')
end;

{ is a "(" next? An array's name and a variable's are different names }
function nextpar: boolean;
var i: integer;
begin
   i := lp; nextpar := false;
   while i <= llen do
      if line[i] = ' ' then i := i + 1
      else begin nextpar := (line[i] = '(') or (line[i] = '['); i := llen + 1 end
end;

{ the FUNCTION, or the SUB, that has the name just read; 0: there is none. A name of a
  procedure's own hides a FUNCTION's, but that of its value }
function procof(sub: boolean): integer;
var k, l: integer; was: boolean;
begin
   k := 0;
   if nproc > 0 then begin
      was := seek; seek := true; k := entry(sproc, typeof);
      if k <> 0 then if (sline[k] = 0) <> sub then k := 0;
      if (k <> 0) and (cur > 0) and not sub then begin
         emode := own;
         if nextpar then l := entry(sarray, typeof) else l := entry(svar, typeof);
         emode := normal;
         if (l <> 0) and (l <> cres) then k := 0
      end;
      seek := was
   end;
   procof := k
end;

{ does the statement use a FUNCTION or FNx? }
function calling: boolean;
var at, n: integer;
begin
   if scall = 0 then begin
      scall := 1; at := tokat; n := nlit; lp := stat; next;
      while not (tok in [teol, tcolon]) and (scall = 1) do begin
         if tok = tname then
            if isfn then scall := 2 else if procof(false) <> 0 then scall := 2;
         next
      end;
      lp := at; nlit := n; next
   end;
   calling := scall = 2
end;

{ ------------------------------------------------------------- records }

{ The type of what a name with dots means: from the place from on it names a field, or
  one of a field that is a record. ty, x and off of p change. If names are only looked
  for, one that is not there is a SINGLE }
procedure fields(var p: spot; from: integer);
var j, k, n: integer; full: names; sf: char; t: typ;
begin
   full := name; n := nlen; sf := tsuf;
   while from <= n do begin
      k := 0; j := 0;
      while (from <= n) and (full[from] <> '.') do begin
         j := j + 1; name[j] := full[from]; from := from + 1
      end;
      from := from + 1; nlen := j; tsuf := ' ';
      if (p.ty = tyrec) and (j > 0) then begin
         frec := p.x; t := tyint; j := ord(seek); seek := true;
         k := entry(sfield, t); seek := j = 1
      end;
      if k = 0 then begin
         if not seek then error(51);
         p.ty := tysng; from := n + 1
      end
      else begin p.off := p.off + sval[k]; p.ty := sty[k]; p.x := sx[k] end
   end;
   name := full; nlen := n; tsuf := sf;
   if (sf <> ' ') and not seek then begin
      t := typeof;
      if t <> p.ty then if (t <> tystr) or (p.ty <> tyfix) then error(51)
   end
end;

{ the record variable whose name comes before the first dot, or 0 }
function holder: integer;
var k, n: integer; sf: char; was: boolean;
begin
   k := 0;
   if dot > 1 then begin
      n := nlen; sf := tsuf; was := seek; seek := true; nlen := dot - 1; tsuf := ' ';
      k := entry(svar, typeof); seek := was; nlen := n; tsuf := sf;
      if k <> 0 then if sty[k] <> tyrec then k := 0
   end;
   holder := k
end;

{ the type of the variable or array just named, without making one; p.x too }
procedure looktype(var p: spot);
var k: integer; was: boolean;
begin
   was := seek; seek := true; p.off := 0; p.x := 0; p.ty := typeof;
   if nextpar then k := entry(sarray, typeof)
   else begin
      k := holder;
      if k = 0 then k := entry(svar, typeof)
      else begin p.ty := tyrec; p.x := sx[k]; fields(p, dot + 1); k := 0 end
   end;
   if k <> 0 then begin p.ty := sty[k]; p.x := sx[k] end;
   seek := was
end;

{ SINGLEs have 32 bits on the stack, and QBasic's 64. That is enough for what becomes
  a SINGLE, but not if a DOUBLE comes of it. So in a statement that has a LONG or a
  DOUBLE in it all of this is done with DOUBLEs. A number that a comparison comes
  before does not count, if a SINGLE can hold it.

  This looks through the statement; then the token that we have is read again }
function wider: boolean;
const deep = 12;
var at, k, d: integer; was: token; on: boolean; p: spot;
    rs: array [1..deep] of integer;     { the TYPE of the array whose "(" this is }
begin
   if swide = 0 then begin
      swide := 1; at := tokat; seek := true; lp := stat; next; was := teol; on := true;
      d := 0; p.x := 0; p.ty := tyint; p.off := 0;
      while on do begin
         if (tok in [teol, tcolon, kdata]) or (swide = 2) then on := false
         else begin
            if tok = treal then begin
               if (tty = tydbl) or (tty = tylng) and ((tlen > 7) or
                  not (was in [teq, tne, tlt, tle, tgt, tge])) then swide := 2
            end
            else if tok in [kval, kcdbl, kclng, kdouble, klong] then swide := 2
            else if tok = tname then begin
               p.ty := typeof; p.x := 0;
               k := procof(false);
               if (k = 0) and isfn then k := entry(sfunc, p.ty);
               if k <> 0 then p.ty := sty[k] else if not isfn then looktype(p)
            end
            else if tok = tlpar then begin
               d := d + 1;
               if d <= deep then begin
                  rs[d] := 0; if (was = tname) and (p.ty = tyrec) then rs[d] := p.x
               end
            end
            else if tok = trpar then begin
               p.ty := tyint;
               if (d > 0) and (d <= deep) then if rs[d] > 0 then begin
                  p.ty := tyrec; p.x := rs[d]
               end;
               d := d - 1
            end
            else if tok = tdot then fields(p, 1);
            if (tok = tname) or (tok = tdot) then
               if (p.ty = tylng) or (p.ty = tydbl) then swide := 2;
            was := tok; next
         end
      end;
      seek := false; lp := at; next
   end;
   wider := swide = 2
end;

{ what x's code leaves on the stack }
function form(var x: item): typ;
begin if x.wide then form := tydbl else form := x.ty end;

{ x's value is on the stack, unless it is a constant }
procedure settle(var x: item);
begin
   if x.pend = kval then rt(rdval)
   else if x.pend <> teol then operator(x.pend);
   x.pend := teol
end;

{ a constant as a t, which can hold it }
procedure loadas(var x: item; t: typ);
var i: integer;
begin
   if t = tyint then op1(xconw, x.v)
   else if x.ty = tyint then begin
      if t = tylng then begin op1(xconw, x.v); op1(xconw, -ord(x.v < 0)) end
      else if t = tysng then op1(yconfi, x.v)
      else op1(ycondi, x.v)
   end
   else begin
      if t = tylng then emit(yconl)
      else if t = tysng then emit(yconf)
      else if x.ty = tysng then emit(yconds)
      else emit(ycond);
      emit(x.len + ord(x.minus));
      if x.minus then emit(ord('-'));
      for i := x.at + 1 to x.at + x.len do emit(ord(lits[i]))
   end;
   x.con := false; x.ty := t
end;

procedure load(var x: item);
begin settle(x); if x.con then loadas(x, x.ty) end;

{ code that makes a t of an s }
procedure change(s, t: typ);
begin
   if s <> t then
      case s of
         tyint:
            if t = tylng then rt(ri2l)
            else if t = tysng then op0(xi2f)
            else rt(ri2d);
         tylng:
            if t = tyint then rt(rl2i)
            else if t = tysng then rt(rl2f)
            else rt(rl2d);
         tysng:
            if t = tyint then op0(xf2i)
            else if t = tylng then rt(rf2l)
            else rt(rf2d);
         tydbl:
            if t = tyint then rt(rd2i)
            else if t = tylng then rt(rd2l)
            else rt(rd2f)
      end
end;

{ -32768, a LONG, as an INTEGER }
procedure shortest(var x: item);
begin
   if x.con and (x.ty = tylng) and x.minus and (x.len = 5) then
      if (lits[x.at + 1] = '3') and (lits[x.at + 2] = '2') and
         (lits[x.at + 3] = '7') and (lits[x.at + 4] = '6') and
         (lits[x.at + 5] = '8') then begin
         x.ty := tyint; x.v := minint
      end
end;

{ x becomes a t }
procedure convert(var x: item; t: typ);
var i: integer; can: boolean;
begin
   if (x.pend = kval) and (t = tysng) then begin
      rt(rval); x.pend := teol; x.ty := tysng
   end;
   settle(x);
   if (x.ty = tystr) <> (t = tystr) then error(8);
   if t <> tystr then begin
      if x.con then begin
         if t = tyint then shortest(x);
         can := (t = x.ty) or (t = tydbl) or (x.ty = tyint) or (t = tysng);
         if (t = tysng) and (x.ty = tydbl) then begin    { a SINGLE's size? }
            if x.len > 30 then can := false;
            for i := x.at + 1 to x.at + x.len do if lits[i] = 'E' then can := false
         end;
         if can then loadas(x, t) else load(x)
      end;
      change(form(x), t); x.ty := t; x.wide := false
   end
end;

{ to be stored or printed: a wide one is a SINGLE again }
procedure narrow(var x: item);
begin load(x); if x.wide then convert(x, tysng) end;

procedure toint(var x: item);
begin convert(x, tyint) end;

{ to or from o bytes on from a G }
procedure opat(m: integer; g, o: integer);
begin
   if o <> 0 then op1(yoff, o);
   opg(m, g)
end;

{ the value whose address is on the stack. That of a STRING * n is a string which is
  where it is; a record has none }
procedure load1(t: typ; x: integer);
begin
   case t of
      tyint: op1(xldo, 0);
      tylng: rt(rldl);
      tysng: op0(xldsi);
      tydbl: rt(rldd);
      tystr: ;
      tyfix: begin op1(xconw, x); rt(rfixl) end;
      tyrec: error(8)
   end
end;

{ a value from o bytes on from a place, and what is on the stack stored there }
procedure fetchat(g, o: integer; t: typ; x: integer);
begin
   if global(g) and (t in [tyint, tylng, tysng]) then
      case t of
         tyint: opat(xldg, g, o);
         tylng: begin opat(xldg, g, o + 2); opat(xldg, g, o) end;
         tysng: opat(xldsg, g, o)
      end
   else if (t = tyint) and (g < 0) then op1(xldlw, g + o)
   else if (t = tylng) and (g < 0) then begin
      op1(xldlw, g + o + 2); op1(xldlw, g + o)
   end
   else if (t = tysng) and (g < 0) and (g + o >= -128) then op1(xldsl, g + o)
   else begin addrat(g, o); load1(t, x) end
end;

procedure fetch(g: integer; t: typ);
begin fetchat(g, 0, t, 0) end;

procedure putat(g, o: integer; t: typ);
begin
   if global(g) and (t in [tyint, tylng, tysng]) then
      case t of
         tyint: opat(xstg, g, o);
         tylng: begin opat(xstg, g, o); opat(xstg, g, o + 2) end;
         tysng: opat(xstsg, g, o)
      end
   else if (t = tyint) and (g < 0) then op1(xstlw, g + o)
   else if (t = tylng) and (g < 0) then begin
      op1(xstlw, g + o); op1(xstlw, g + o + 2)
   end
   else if (t = tysng) and (g < 0) and (g + o >= -128) then op1(xstsl, g + o)
   else begin
      addrat(g, o);
      case t of
         tyint: begin op0(xswp); op1(xsto, 0) end;
         tylng: rt(rstlt);
         tysng: rt(rstst);
         tydbl: rt(rstdt);
         tystr: begin op0(xswp); rt(rsasg) end
      end
   end
end;

procedure put(g: integer; t: typ);
begin putat(g, 0, t) end;

{ --------------------------------------------------------- expressions }

procedure expr(var x: item); forward;

function fitsadd(a, b: integer): boolean;
begin
   if b >= 0 then fitsadd := a <= intmax - b
   else fitsadd := a >= minint - b
end;

{ a op b, both constants: true if it could be done here. What would fail is
  left to the program, which may never come there }
function fold(t: token; var x: item; b: integer): boolean;
var a: integer; ok, r: boolean;
begin
   a := x.v; ok := true; r := false;
   if t in [tplus, tminus, tstar, tback, kmod] then begin
      if (a = minint) or (b = minint) then ok := false
      else if t = tplus then begin
         ok := fitsadd(a, b); if ok then a := a + b
      end
      else if t = tminus then begin
         ok := fitsadd(a, -b); if ok then a := a - b
      end
      else if t = tstar then begin
         if a <> 0 then ok := abs(b) <= intmax div abs(a);
         if ok then a := a * b
      end
      else if b = 0 then ok := false
      else if t = tback then a := a div b
      else a := a - a div b * b
   end
   else if t in [teq, tne, tlt, tle, tgt, tge] then begin
      case t of
         teq: r := a = b;
         tne: r := a <> b;
         tlt: r := a < b;
         tle: r := a <= b;
         tgt: r := a > b;
         tge: r := a >= b
      end;
      if r then a := -1 else a := 0
   end
   else ok := false;
   if ok then x.v := a;
   fold := ok
end;

{ a whole LONG that a SINGLE holds exactly }
function exact(var x: item): boolean;
begin exact := x.con and (x.ty = tylng) and (x.len <= 7) end;

{ x, whose value is under one of type t, becomes one }
procedure under(var x: item; t: typ);
var s: typ;
begin
   s := form(x);
   if s <> t then
      if t = tysng then op0(xi2f2)
      else if (t = tylng) and (s = tyint) then rt(ri2lu)
      else if t = tylng then begin
         rt(rsav4); change(s, t); rt(rrst4)
      end
      else begin rt(rsav10); change(s, t); rt(rrst10) end
end;

{ x op y; if only y has code, x is loaded over it }
procedure binary(t: token; var x, y: item);
var comparing: boolean; u, r: typ;
begin
   comparing := t in [teq, tne, tlt, tle, tgt, tge];
   if (x.ty = tystr) <> (y.ty = tystr) then error(8);
   if x.ty = tystr then begin
      strop(t); if comparing then begin x.pend := t; x.ty := tyint end
   end
   else begin
      if comparing and (x.ty = tysng) and exact(y) then y.ty := tysng;
      if comparing and (y.ty = tysng) and exact(x) then x.ty := tysng;
      { u: the type, r: that of the code }
      if not (t in [tplus, tminus, tstar, tslash]) and not comparing then begin
         if (x.ty = tyint) and (y.ty = tyint) then u := tyint else u := tylng
      end
      else if x.ty = y.ty then u := x.ty
      else if (x.ty = tydbl) or (y.ty = tydbl) then u := tydbl
      else if (x.ty = tysng) or (y.ty = tysng) then begin
         if (x.ty = tylng) or (y.ty = tylng) then u := tydbl else u := tysng
      end
      else u := tylng;
      if t = tslash then
         if u = tyint then u := tysng else if u = tylng then u := tydbl;
      r := u;
      if u = tysng then
         if x.wide or y.wide then r := tydbl
         else if not comparing then if wider then r := tydbl;
      if x.con and y.con then begin
         if u = tyint then if fold(t, x, y.v) then t := teol;
         if t <> teol then begin convert(x, r); convert(y, r) end
      end
      else if x.con then begin
         convert(y, r); convert(x, r);
         if comparing then begin           { turned round }
            if t = tlt then t := tgt
            else if t = tgt then t := tlt
            else if t = tle then t := tge
            else if t = tge then t := tle
         end
         else if (t = tminus) and (r = tysng) then begin        { -(y - x) }
            fop(t); op0(xfneg); t := teol
         end
         else if (t = tminus) and (r = tydbl) then begin
            dop(t); rt(rdneg); t := teol
         end
         else if not (t in [tplus, tstar, kand, kor, kxor, keqv]) then
            if r = tyint then op0(xswp)
            else if r = tylng then rt(rlswp)
            else rt(rdswp)
      end
      else begin
         if y.con then convert(x, r);
         convert(y, r);
         if form(x) <> r then under(x, r)
      end;
      if t <> teol then numop(t, r);
      if not x.con then begin
         x.ty := u; x.wide := r <> u;
         if comparing then begin x.pend := t; x.ty := tyint; x.wide := false end
      end
   end
end;

{ x is a number, and what comes next may be more code }
procedure numeric(var x: item);
begin settle(x); if x.ty = tystr then error(8) end;

{ x is a DOUBLE, and a SINGLE still by its type }
procedure widen(var x: item);
var t: typ;
begin
   t := x.ty; convert(x, tydbl);
   if (t = tyint) or (t = tysng) then begin x.ty := tysng; x.wide := true end
end;

{ the same as numeric before + - * /. x's code is there, and y's is not }
procedure ready(t: token; var x: item);
begin
   settle(x);
   if x.ty = tystr then begin if t <> tplus then error(8) end
   else if t = tslash then begin
      if (x.ty = tylng) or (x.ty = tydbl) then convert(x, tydbl)
      else if wider then widen(x)
      else convert(x, tysng)
   end
   else if (x.ty = tysng) and not x.con and not x.wide then if wider then widen(x)
end;

procedure open;
begin if tok <> tlpar then error(37); next end;

procedure close;
begin if tok <> trpar then error(10); next end;

procedure comma;
begin if tok <> tcomma then error(43); next end;

{ (expression) }
procedure argument(var x: item);
begin open; expr(x); settle(x); close end;

{ an expression's code, as a t }
procedure valued(t: typ);
var x: item;
begin expr(x); convert(x, t) end;

procedure integral;
begin valued(tyint) end;

{ a function of a SINGLE, m, or of a DOUBLE, d }
procedure realarg(var x: item; m, d: integer);
begin
   argument(x);
   if x.ty = tystr then error(8);
   if x.wide or (x.ty = tylng) or (x.ty = tydbl) then begin
      widen(x); rt(d)
   end
   else if wider then begin widen(x); rt(d) end
   else begin convert(x, tysng); rt(m) end
end;

procedure sngarg(var x: item; m: integer);
begin argument(x); convert(x, tysng); rt(m) end;

procedure length(var x: item); forward;
function temp(t: typ; x: integer): integer; forward;

{ the string on the stack is one of its own: what it is made from may go }
procedure mine;
begin nostring; rt(rscat) end;

{ a comma, that is passed }
function more: boolean;
begin more := tok = tcomma; if tok = tcomma then next end;

{ graph.asm's routine n; from 6 on graph2.asm's. The flags of all but 0 are gflags, those of points, and hi * 256 }
procedure graph(n, hi: integer);
begin
   if n > 0 then op1(xconw, hi * 256 + gflags);
   op1(xconw, n); if n < 6 then rt(rgraf) else rt(rgraf2); graphics := true
end;

{ [STEP] (x, y). In gflags: b if y is a SINGLE, 2 b if x is, 4 b for STEP. Others are INTEGERs.
  lone: it can be (x), and stays so if it is }
procedure spots(b: integer);
   procedure coordinate(b: integer);
   var x: item;
   begin
      expr(x); settle(x);
      if x.con and (x.ty = tyint) or not x.con and (form(x) = tyint) then toint(x)
      else begin convert(x, tysng); gflags := gflags + b end
   end;
begin
   if tok = kstep then begin next; gflags := gflags + 4 * b end;
   open; coordinate(2 * b);
   if (tok = trpar) and lone then next
   else begin lone := false; comma; coordinate(b); close end
end;

{ [#]n }
procedure filenum;
begin if tok = thash then next; integral end;

{ a function of strings, or that makes one: what follows its name }
procedure strfunc(t: token; var x: item);
var y: item; g: integer;
   { from a string, by routine m }
   procedure onstr(m: integer; u: typ);
   begin open; valued(tystr); close; rt(m); x.ty := u end;
begin
   x.con := false; x.pend := teol; x.ty := tystr;
   case t of
      klen: length(x);
      kasc: onstr(rasc, tyint);
      kval: begin
         open; valued(tystr); close; x.pend := kval; x.ty := tydbl
      end;
      kucases: onstr(rucase, tystr);
      klcases: onstr(rlcase, tystr);
      kltrims: onstr(rltrim, tystr);
      krtrims: onstr(rrtrim, tystr);
      kchrs: begin open; integral; close; rt(rchr) end;
      kspaces: begin open; integral; close; rt(rspace) end;
      kinputs: begin
         open; integral;
         if tok = tcomma then begin next; filenum; rt(rfinch) end else rt(rinch);
         close
      end;
      kmkis, kmkls, kmkss, kmkds: begin        { the bytes of a variable, copied }
         open;
         case t of kmkis: x.ty := tyint; kmkls: x.ty := tylng; kmkss: x.ty := tysng; kmkds: x.ty := tydbl end;
         valued(x.ty); close; g := temp(x.ty, 0); put(g, x.ty); address(g);
         op1(xconw, sizeof(x.ty)); rt(rfixl); mine; x.ty := tystr
      end;
      khexs, kocts: begin
         argument(y);
         if y.ty = tyint then begin
            load(y); if t = khexs then rt(rhex) else rt(roct)
         end
         else begin
            convert(y, tylng);
            if t = khexs then rt(rhexl) else rt(roctl)
         end
      end;
      kstrs: begin
         argument(y); if exact(y) then y.ty := tysng;
         narrow(y);
         case y.ty of
            tyint: rt(rstri);
            tylng: rt(rstrl);
            tysng: rt(rstrf);
            tydbl: rt(rstrd);
            tystr: error(8)
         end
      end;
      kstrings: begin
         open; integral; comma; expr(y); settle(y);
         if y.ty = tystr then rt(rstrna)
         else begin toint(y); rt(rstrng) end;
         close
      end;
      klefts, krights: begin
         open; valued(tystr); comma; integral; close;
         if t = klefts then rt(rleft) else rt(rright)
      end;
      kmids: begin
         open; valued(tystr); comma; integral;
         if tok = tcomma then begin next; integral; rt(rmid) end
         else rt(rmid2);
         close
      end;
      kinstr: begin
         open; expr(y); settle(y);
         if y.ty = tystr then begin op1(xconw, 1); op0(xswp) end
         else begin toint(y); comma; valued(tystr) end;
         comma; valued(tystr); close; rt(rinstr); x.ty := tyint
      end;
      kinkeys: rt(rinkey);
      kdates, ktimes: begin op1(xconw, 4 + ord(t = ktimes)); rt(rmusic) end
   end
end;

{ -------------------------------------------------------------- arrays }

{ a times b, both above 0: an array has at most 32767 bytes }
function times(a, b: integer): integer;
begin if a > intmax div b then error(40); times := a * b end;

procedure newbound(l, h: integer);
begin
   if nbound = boundmax then error(12);
   nbound := nbound + 1; low[nbound] := l; high[nbound] := h
end;

{ the bytes of an array whose bounds are known }
function bytes(k: integer): integer;
var i, n: integer;
begin
   n := size(sty[k], sx[k]);
   for i := sb[k] + 1 to sb[k] + ord(sn[k]) do begin
      if (low[i] <= 0) and (high[i] >= intmax + low[i]) then error(40);
      n := times(n, high[i] - low[i] + 1)
   end;
   bytes := n
end;

{ Its bounds and more on the stack, for a descriptor }
procedure shape(k: integer);
var i, m: integer;
begin
   m := ord(sn[k]);
   for i := sb[k] + 1 to sb[k] + m do begin
      op1(xconw, low[i]); op1(xconw, high[i])
   end;
   op1(xconw, m);
   if sty[k] = tystr then op1(xconw, minint + 4)
   else op1(xconw, size(sty[k], sx[k]))
end;

{ Can it be outside the 64K? Then no more than two elements can be waited for: values come first }
function far(k: integer): boolean;
begin far := false; if k > 0 then far := (sline[k] > 0) and (sty[k] <> tystr) end;

{ array k has a descriptor, and gets its memory. how: 2 now, 3 if it has none yet }
procedure make(k, how: integer);
begin
   if far(k) then begin address(sval[k]); op1(xconw, how); rt(rmusic) end else rtg(radim, sval[k])
end;

{ with those that there are, has this one no place of its own? }
function large(k: integer): boolean;
var i, n, room: integer; yes: boolean;
begin
   n := size(sty[k], sx[k]); room := nearmax - nears; yes := false;
   for i := sb[k] + 1 to sb[k] + ord(sn[k]) do begin
      if (low[i] <= 0) and (high[i] >= intmax + low[i]) then error(40);
      if not yes then
         if n > room div (high[i] - low[i] + 1) then yes := true else n := n * (high[i] - low[i] + 1)
   end;
   if not yes then nears := nears + n;
   large := yes and (sty[k] <> tystr)
end;

{ the place of array k, new, with bounds for all time: in the frame there is only its
  descriptor, and it is made when the procedure starts }
procedure room(k: integer; inframe: boolean);
begin
   if inframe then begin sline[k] := 2; sval[k] := local(6 + 6 * ord(sn[k])) end
   else begin sline[k] := 0; sval[k] := storage(bytes(k)) end
end;

{ indexes, from the "(" on: the element's address. An array that was not in a DIM
  has indexes to 10. reading: what is there is only read, at once }
procedure element(k: integer; reading: boolean);
var n, m, step: integer; more, fresh, fixed: boolean;
begin
   fresh := sval[k] = 0; m := ord(sn[k]);
   if fresh then begin
      sb[k] := nbound; if auto and (sline[k] <> 3) then sline[k] := 2 else sline[k] := 0
   end;
   fixed := sline[k] <= 0;
   next; n := 0; step := size(sty[k], sx[k]); more := true;
   while more do begin
      n := n + 1;
      if fresh then begin
         if n > dimmax then error(39);
         newbound(base, 10)
      end
      else if (n > m) and (m > 0) then error(39);
      integral;
      if fixed then begin
         op1(xidxw, low[sb[k] + n]); emitw(high[sb[k] + n]); emitw(step);
         if n > 1 then op0(xaddp);
         step := times(step, high[sb[k] + n] - low[sb[k] + n] + 1)
      end;
      more := tok = tcomma; if more then next
   end;
   close; if not fresh and (m > 0) and (n <> m) then error(39);
{<fresh}
   if fresh then begin sn[k] := chr(n); room(k, sline[k] = 2) end;
{fresh>}
   if fixed then opg(yadpg, sval[k])
   else if m + ord(fresh) = 0 then begin        { a parameter }
      op1(xconw, n); if reading then rtg(raixnl, sval[k]) else rtg(raixn, sval[k])
   end
   else if reading then rtg(raixl, sval[k])
   else rtg(raix, sval[k])
end;

{ LBOUND(a), LBOUND(a, n), UBOUND the same }
procedure bounds(upper: boolean; var x: item);
var k: integer; y: item; fixed: boolean;
begin
   open; if tok <> tname then error(27);
   k := entry(sarray, typeof); if sval[k] = 0 then error(42);
   next; if tok = tlpar then begin next; close end;
   y.con := true; y.ty := tyint; y.v := 1; y.pend := teol; y.wide := false;
   fixed := sline[k] <= 0;
   if not fixed then address(sval[k]);
   if tok = tcomma then begin next; expr(y); settle(y) end;
   close; x.ty := tyint;
   if fixed then begin
      if not y.con or (y.ty <> tyint) then error(5);
      if (y.v < 1) or (y.v > ord(sn[k])) then error(39);
      if upper then x.v := high[sb[k] + y.v] else x.v := low[sb[k] + y.v]
   end
   else begin
      x.con := false; toint(y); op1(xconw, ord(upper)); rt(rbound)
   end
end;

{ --------------------------------------------------------------- calls }

{ where a function leaves a value of type t, if the stack will not do }
function result(t: typ): integer;
begin
   if resg[t] = 0 then resg[t] := storage(sizeof(t));
   result := resg[t]
end;

{ a variable for an argument's value }
function temp;
var i, k: integer;
begin
   k := 0;
   for i := 1 to ntmp do
      if not tused[i] and (ttyp[i] = t) and (tpx[i] = x) then k := i;
   if k > 0 then begin tused[k] := true; temp := tpl[k] end
   else begin
      i := newplace(t, x); temp := i;
      if ntmp < tmpmax then begin
         ntmp := ntmp + 1; tpl[ntmp] := i; ttyp[ntmp] := t; tpx[ntmp] := x; tused[ntmp] := true
      end
   end
end;

{ A variable, an element of an array, or a field of one of them: where it is. An
  element's address is on the stack, and off still to be added }
procedure locate(var p: spot; reading: boolean);
var k: integer;
begin
   if tok <> tname then error(27);
   p.off := 0; p.k := 0; p.a := 0;
   if nextpar then begin
      k := entry(sarray, typeof); next; element(k, reading); p.onstack := true; p.g := 0; p.a := k;
      p.ty := sty[k]; p.x := sx[k];
      if tok = tdot then begin fields(p, 1); next end
   end
   else begin
      p.onstack := false; k := holder;
      if k = 0 then begin
         k := variable; p.k := k; p.ty := sty[k]; p.x := sx[k]
      end
      else begin
         if sval[k] = 0 then error(50);
         p.ty := tyrec; p.x := sx[k]; fields(p, dot + 1)
      end;
      p.g := sval[k]; next
   end
end;

{ its address on the stack }
procedure pushed(var p: spot);
begin
   if not p.onstack then addrat(p.g, p.off)
   else if p.off <> 0 then op1(xadpw, p.off);
   p.onstack := true; p.off := 0
end;

{ its value }
procedure value(var p: spot; var x: item);
begin
   x.con := false; x.ty := p.ty; if p.ty = tyfix then x.ty := tystr;
   if not p.onstack then fetchat(p.g, p.off, p.ty, p.x)
   else if (p.ty = tyint) and (p.off >= 0) and (p.off <= 255) then op1(xldo, p.off)   { (one byte) }
   else begin pushed(p); load1(p.ty, p.x) end;
   if (p.ty = tyfix) or p.onstack and (p.ty = tystr) then
      if calling or far(p.a) then mine    { it may change }
end;

{ to the address under it }
procedure storeto(t: typ; x: integer);
begin
   case t of
      tyint: op1(xsto, 0);
      tylng: rt(rstl);
      tysng: op0(xstsi);
      tydbl: rt(rstd);
      tystr: rt(rsasg);
      tyfix: begin op1(xconw, x); rt(rsfix) end;
      tyrec: op1(xmov, size(t, x))
   end
end;

{ is the argument that comes a variable or an element, and nothing else? }
function plain: boolean;
var at, n, d, k: integer; yes: boolean;
begin
   yes := false;
   if tok = tname then if not isfn then if procof(false) = 0 then begin
      at := tokat; n := nlit; yes := true;
      if nextpar then begin
         next; d := 0;
         repeat
            if tok = tlpar then d := d + 1 else if tok = trpar then d := d - 1;
            next
         until (d = 0) or (tok = teol);
         if tok = tdot then next
      end
      else begin
         seek := true; k := entry(svar, typeof); seek := false;
         if k <> 0 then yes := ssort[k] = svar;
         next
      end;
      yes := yes and (tok in [tcomma, trpar, teol, tcolon, kelse]);
      lp := at; nlit := n; next
   end;
   plain := yes
end;

{ LEN(string), LEN(variable): its bytes }
procedure length;
var p: spot;
begin
   open; x.ty := tyint; p.ty := tystr;
   if plain then looktype(p);
   if p.ty <> tystr then begin
      locate(p, true); if p.onstack then op0(xdrop);
      x.con := true; x.v := size(p.ty, p.x); close
   end
   else begin valued(tystr); close; rt(rlen) end
end;

{ may the memory of array k move? }
function moves(k: integer): boolean;
begin moves := false; if k > 0 then moves := sline[k] > 0 end;

procedure act(place, t, kind, desc, x: integer);
begin
   if nact = actmax then error(12);
   nact := nact + 1; apl[nact] := place; aty[nact] := t; akd[nact] := kind;
   ads[nact] := desc; afx[nact] := x; aof[nact] := 0
end;

{ An argument for a parameter of kind c, and x. A variable, a field of one, and any
  record goes by its address; one that can be far away stays in a buffer meanwhile. An element, a field of one, and a STRING * n go by way of a variable, and come
  back after the call: the address waits on the stack, or how far it is in an array that
  may move. Others are values, each in a variable }
procedure actual(c, x: integer);
var g: integer; t: typ; p: spot;
   procedure whole;
   var k: integer;
   begin

      if tok <> tname then error(27);
      seek := true; k := entry(sarray, typeof); seek := false;
      if k = 0 then error(42);
      if sval[k] = 0 then error(42);
      if (sty[k] <> t) or (sx[k] <> x) then error(44);
      next; if tok = tlpar then begin next; if tok = tint then next; close end;
      act(k, c, 3, 0, 0)
   end;
begin
   t := kind(c);
   if c >= 16 then whole
   else if plain then begin
      locate(p, true);
      if p.ty <> t then begin if (p.ty <> tyfix) or (t <> tystr) then error(44) end
      else if p.x <> x then error(44);
      if (p.a = 0) and (p.ty <> tyfix) then act(p.g, c, 0, p.off, 0)
      else if moves(p.a) and (t = tyrec) then begin
         rtg(raoff, sval[p.a]); rtg(rapin, sval[p.a]);
         op1(xpick, 0); if p.off <> 0 then op1(xadpw, p.off);
         g := temp(tyint, 0); put(g, tyint); act(g, c, 5, 0, 0)
      end
      else if moves(p.a) then begin         { it may move: which element that is waits on the stack }
         g := temp(t, x); op1(xpick, 0);
         if p.off <> 0 then op1(xadpw, p.off);
         load1(p.ty, p.x); put(g, t); if p.ty < tyfix then p.x := 0;
         rtg(raoff, sval[p.a]); act(g, c, 2, sval[p.a], p.x); aof[nact] := p.off
      end
      else if t = tyrec then begin
         pushed(p); g := temp(tyint, 0); put(g, tyint); act(g, c, 4, 0, 0)
      end
      else begin
         pushed(p); g := temp(t, x); op1(xpick, 0);
         load1(p.ty, p.x); put(g, t); if p.ty < tyfix then p.x := 0;
         act(g, c, 1, 0, p.x)
      end
   end
   else begin
      if t = tyrec then error(44);
      valued(t); g := temp(t, 0); put(g, t); act(g, c, 0, 0, 0)
   end
end;

{ literals that wait in an expression are in a page that may go }
procedure farcall(p: integer);
begin
   if litout then rt(rfixs);
   op1(xcall, p)
end;

{ SUB or FUNCTION k with its arguments, which are what comes. In parentheses, if
  paren }
procedure invoke(k: integer; paren: boolean);
var i, n, first: integer; parked: boolean;
begin
   first := nact; n := ord(sn[k]);
   if paren then begin
      open;
      if (n = 0) and (tok <> trpar) then error(45)
   end;
   for i := 1 to n do begin
      if i > 1 then begin if tok <> tcomma then error(45); next end;
      if tok in [trpar, teol, tcolon, tcomma] then error(45);
      actual(low[sb[k] + i], high[sb[k] + i])
   end;
   if (tok = tcomma) and (paren or (sline[k] = 0)) then error(45);
   if paren then close;
   for i := first + 1 to nact do
      if akd[i] = 0 then addrat(apl[i], ads[i])
      else if akd[i] > 3 then fetch(apl[i], tyint)
      else if akd[i] < 3 then address(apl[i])
      else if sline[apl[i]] > 0 then address(sval[apl[i]])
      else begin
         if sline[apl[i]] = 0 then
            sline[apl[i]] := -storage(6 + 6 * ord(sn[apl[i]]));
         shape(apl[i]); opg(ylag, -sline[apl[i]]);
         rtg(radst, sval[apl[i]]); opg(ylag, -sline[apl[i]])
      end;
   farcall(sval[k]);
   parked := false;
   for i := nact downto first + 1 do
      if akd[i] in [1, 2, 5] then begin
         if not parked and (sline[k] = 1) and (sty[k] in [tyint, tystr]) then begin
            if park = 0 then park := storage(2);
            opg(xstg, park); parked := true
         end;
         if akd[i] = 2 then begin rtg(raref, ads[i]); if aof[i] <> 0 then op1(xadpw, aof[i]) end;
         if akd[i] = 5 then rt(raunp)
         else begin
            fetch(apl[i], kind(aty[i]));
            if kind(aty[i]) = tystr then rt(rsmov);
            if afx[i] > 0 then storeto(tyfix, afx[i]) else storeto(kind(aty[i]), 0)
         end
      end;
   if parked then opg(xldg, park);
   nact := first
end;

{ the value of a function of type t is there }
procedure gotten(t: typ; var x: item);
begin
   x.con := false; x.pend := teol; x.ty := t; x.wide := false;
   if not (t in [tyint, tystr]) then fetch(result(t), t)
end;

{ FNx(...): the arguments go to the parameters when all have been worked out, as one
  may use the function too }
procedure called(k: integer; var x: item);
var n: integer;
begin
   if sval[k] = 0 then error(41);
   if ord(sn[k]) > 0 then begin
      open;
      for n := 1 to ord(sn[k]) do begin
         if n > 1 then comma;
         valued(kind(high[sb[k] + n]))
      end;
      close;
      for n := ord(sn[k]) downto 1 do
         put(low[sb[k] + n], kind(high[sb[k] + n]))
   end;
   farcall(sval[k]); gotten(sty[k], x)
end;

{ a FUNCTION }
procedure funcall(k: integer; var x: item);
begin
   next; invoke(k, (tok = tlpar) and (ord(sn[k]) > 0) or (tok = tlpar) and (look = ')'));
   gotten(sty[k], x)
end;

procedure func(var x: item);
var t: token;
begin
   if consting then error(31);
   t := tok; next;
   case t of
      ksin: realarg(x, rsin, rdsin);
      kcos: realarg(x, rcos, rdcos);
      ktan: realarg(x, rtan, rdtan);
      katn: realarg(x, ratn, rdatn);
      kexp: realarg(x, rexp, rdexp);
      klog: realarg(x, rlog, rdlog);
      ksqr: realarg(x, rsqr, rdsqr);
      kcsng: sngarg(x, rcsng);
      kcint: begin argument(x); toint(x) end;
      kclng: begin argument(x); convert(x, tylng) end;
      kcdbl: begin argument(x); convert(x, tydbl) end;
      kint, kfix, kabs: begin
         argument(x); load(x);
         if x.ty = tystr then error(8);
         case form(x) of
            tyint: if t = kabs then op0(xabs);
            tylng: if t = kabs then rt(rlabs);
            tysng:
               if t = kabs then rt(rabsf)
               else if t = kint then rt(rint)
               else rt(rfix);
            tydbl:
               if t = kabs then rt(rdabs)
               else if t = kint then rt(rdint)
               else rt(rdfix)
         end
      end;
      ksgn: begin
         argument(x); load(x);
         case form(x) of
            tyint: rt(rsgn);
            tylng: rt(rlsgn);
            tysng: begin op0(xftst); rt(rsgn) end;
            tydbl: rt(rdsgn);
            tystr: error(8)
         end;
         x.ty := tyint; x.wide := false
      end;
      krnd:
         if tok = tlpar then sngarg(x, rrndx)
         else begin x.con := false; x.ty := tysng; rt(rrnd) end;
      ktimer: begin x.con := false; x.ty := tysng; rt(rtimer) end;
      kerl: begin x.con := false; x.ty := tysng; rt(rerl) end;
      kerr: begin x.con := false; x.ty := tyint; rt(rerr) end;
      kfree: begin x.con := false; x.ty := tyint; rt(rfree) end;
      keof, kloc, klof, kseek: begin
         open; filenum; close; x.con := false; x.pend := teol; x.wide := false; x.ty := tylng;
         case t of
            keof: begin x.ty := tyint; rt(reof) end;
            kloc: rt(rloc);
            klof: rt(rlof);
            kseek: rt(rseek)
         end
      end;
      kpoint: begin
         if tok <> tlpar then error(6);
         gflags := 0; lone := true; spots(1);
         x.con := false; x.pend := teol; x.wide := false; x.ty := tyint;
         if lone then begin
            if gflags > 0 then op0(xf2i);
            gflags := 0; op1(xconw, 9); rt(rgraf2); graphics := true; x.ty := tysng
         end
         else begin op1(xconw, 0); graph(3, 0) end;
         lone := false
      end;
      kplay: begin                                  { nothing waits: it plays while the program does }
         open; integral; close; op1(xconw, 0); op0(xand); x.con := false; x.pend := teol; x.wide := false; x.ty := tyint
      end;
      kpmap: begin
         open; valued(tysng); comma; integral; close; op1(xconw, 8); rt(rgraf2); graphics := true;
         x.con := false; x.pend := teol; x.wide := false; x.ty := tysng
      end;
      kfattr: begin
         open; filenum; comma; integral; close;
         x.con := false; x.pend := teol; x.wide := false; x.ty := tyint; rt(rfattr)
      end;
      kcvi, kcvl, kcvs, kcvd: begin
         open; valued(tystr); close;
         x.con := false; x.pend := teol; x.wide := false;
         case t of kcvi: x.ty := tyint; kcvl: x.ty := tylng; kcvs: x.ty := tysng; kcvd: x.ty := tydbl end;
         op1(xconw, sizeof(x.ty)); rt(rsadr); load1(x.ty, 0)
      end
   end
end;

procedure primary(var x: item);
var k, i: integer; t: token; p: spot;
begin
   x.con := true; x.ty := tyint; x.v := 0; x.pend := teol; x.minus := false;
   x.wide := false;
   if tok = tint then begin x.v := tval; next end
   else if tok = treal then begin
      x.ty := tty; x.at := tat; x.len := tlen; next
   end
   else if tok = tstr then begin
      literal; litout := true; x.con := false; x.ty := tystr; next
   end
   else if tok = tlpar then begin next; expr(x); close end
   else if (tok = tname) and not isfn and (procof(false) <> 0) then begin
      if consting then error(31);
      funcall(procof(false), x)
   end
   else if (tok = tname) and isfn then begin
      if consting then error(31);
      k := entry(sfunc, typeof); next; called(k, x)
   end
   else if tok = tname then begin
      if consting and nextpar then error(31);
      locate(p, true); k := p.k;
      if consting then
         if k = 0 then error(31) else if ssort[k] = svar then error(31);
      if k <> 0 then if ssort[k] <> sconst then k := 0;
      if k = 0 then value(p, x)
      else begin
         x.ty := sty[k];
         if x.ty = tyint then x.v := sval[k]
         else begin
            x.at := nlit; x.len := abs(sline[k]); x.minus := sline[k] < 0;
            for i := 1 to x.len do lit(pool[sval[k] + i])
         end
      end
   end
   else if tok in [kabs, katn, kcdbl, kclng, kcint, kcos, kcsng, kexp, kfix, kint, klog, krnd,
                   ksgn, ksin, ksqr, ktan, ktimer, kerr, kerl, kfree, keof, kloc, klof, kseek, kpoint, kpmap, kplay,
                   kfattr, kcvi, kcvl, kcvs, kcvd] then func(x)
   else if tok in [kasc, kchrs, kdates, khexs, kinkeys, kinputs, kinstr, klcases,
                   klefts, klen, kltrims, kmids, kocts, krights, krtrims,
                   kspaces, kstrs, kstrings, ktimes, kucases, kval, kmkis, kmkls, kmkss, kmkds] then begin
      if consting then error(31);
      t := tok; next; strfunc(t, x)
   end
   else if tok in [klbound, kubound] then begin
      t := tok; next; bounds(t = kubound, x)
   end
   else error(38)
end;

procedure signed(var x: item); forward;

{ x is there, and a ^ comes next }
procedure powers(var x: item);
var y: item;
begin
   while tok = tpower do begin
      next; numeric(x);
      if (x.ty = tylng) or (x.ty = tydbl) or x.wide then widen(x)
      else if wider then widen(x)
      else convert(x, tysng);
      if (tok = tminus) or (tok = tplus) then signed(y) else primary(y);
      numeric(y);
      { a LONG or a DOUBLE in it makes it wide, so x is too }
      if x.wide or (x.ty = tydbl) then begin
         if (y.ty = tylng) or (y.ty = tydbl) then x.ty := tydbl;
         convert(y, tydbl); rt(rdpow); x.wide := x.ty <> tydbl
      end
      else begin convert(y, tysng); rt(rpow) end
   end
end;

{ a sign binds less than ^ and more than * }
procedure signed;
begin
   if tok = tplus then begin next; signed(x) end
   else if tok = tminus then begin
      next; signed(x); settle(x);
      if x.ty = tystr then error(8);
      if x.con and (x.ty <> tyint) then begin
         x.minus := not x.minus
      end
      else if x.con and (x.v <> minint) then x.v := -x.v
      else begin
         load(x);
         case form(x) of
            tyint: op0(xneg);
            tylng: rt(rlneg);
            tysng: op0(xfneg);
            tydbl: rt(rdneg)
         end
      end
   end
   else begin primary(x); if tok = tpower then powers(x) end
end;

{ how strongly an operator binds; 0: it is none }
function binding(t: token): integer;
begin
   if t in [tplus, tminus] then binding := 8
   else if t in [tstar, tslash] then binding := 11
   else if t in [teq, tne, tlt, tle, tgt, tge] then binding := 7
   else if t = kand then binding := 5
   else if t = kor then binding := 4
   else if t = tback then binding := 10
   else if t = kmod then binding := 9
   else if t = kxor then binding := 3
   else if t = keqv then binding := 2
   else if t = kimp then binding := 1
   else binding := 0
end;

{ an expression whose operators bind at least as strongly as least. NOT is between AND
  and the comparisons. (One procedure for all: the CoCo's stack is small) }
procedure level(least: integer; var x: item);
var y: item; t: token; b: integer;
begin
{<level}
{level>}
   if (tok = knot) and (least <= 6) then begin
      next; level(6, x);
      if (x.pend <> teol) and (x.pend <> kval) then x.pend := opposite(x.pend)
      else begin
         numeric(x);
         if x.ty <> tyint then begin convert(x, tylng); rt(rlnot) end
         else if x.con then x.v := -1 - x.v else op0(xinv)
      end
   end
   else signed(x);
   b := binding(tok);
   while (b >= least) and (b > 0) do begin
      t := tok; next;
      if (b = 8) or (b = 11) then ready(t, x)
      else if b = 7 then settle(x)
      else numeric(x);
      level(b + 1, y);
      if b in [7, 8] then settle(y) else numeric(y);
      binary(t, x, y); b := binding(tok)
   end
end;

procedure expr;
begin level(1, x) end;

{ a condition, and a jump if it is false (or true) }
procedure condition(l: integer; iftrue: boolean);
var x: item;
begin
   expr(x);
   if (x.pend = teol) or (x.pend = kval) then begin
      numeric(x); load(x);
      case form(x) of
         tyint: ;
         tylng: op0(xorr);
         tysng: op0(xftst);
         tydbl: rt(rdsgn)
      end;
      op1(xconw, 0); x.pend := tne
   end;
   if iftrue then x.pend := opposite(x.pend);
   settle(x); opl(xjfw, l)
end;

{ --------------------------------------------------------- statements }

procedure enter(b: block);
begin
   if nest = nestmax then error(13);
   nest := nest + 1; bkind[nest] := b; btop[nest] := 0; bexit[nest] := 0;
   bfrom[nest] := lineno
end;

{ the innermost statement must be of kind b, or that is error n }
procedure inside(b: block; n: integer);
begin
   if nest <= pnest then error(n);
{<inside}
   if bkind[nest] <> b then error(n)
end;
{inside>}

{ the statement nest was not ended }
procedure unended;
begin
{<unended}
{unended>}
   case bkind[nest] of
      bif, belse: tell(26, bfrom[nest]);
      bfor: tell(20, bfrom[nest]);
      bdo: tell(24, bfrom[nest]);
      bwhile: tell(22, bfrom[nest]);
      bselect: tell(33, bfrom[nest]);
      bline:
   end;
   nest := nest - 1
end;

function ending: boolean;
begin ending := tok in [teol, tcolon, kelse] end;

procedure statements; forward;

procedure equals;
begin if tok <> teq then error(11); next end;

{ what gets a value: its G, or its address on the stack. With always it is the
  address }
procedure goal(var p: spot; always: boolean);
begin
   if tok = tname then if isfn and not nextpar then
      if cres = 0 then error(41) else if entry(svar, typeof) <> cres then error(41);
   locate(p, false);
   if p.k <> 0 then if ssort[p.k] <> svar then error(29);
   if always or p.onstack or (p.ty >= tystr) or (p.g >= parbase) then pushed(p)
end;

{ what a value is taken from, at once: its address }
procedure source(var q: spot);
begin locate(q, true); if q.k <> 0 then if ssort[q.k] <> svar then error(8); pushed(q) end;

{ the same for a record, before the place that it goes to: that may need the buffer that it is in }
procedure lifted(var q: spot);
var n: integer;
begin
   source(q); if q.ty <> tyrec then error(8);
   if far(q.a) then begin
      n := temp(tyrec, q.x); address(n); op0(xswp); op1(xmov, size(tyrec, q.x)); address(n)
   end
end;

{ Something else comes before p, on the stack, gets its value. If it can be far away, only which
  element it is is kept, in g, and found again then }
procedure hold(var p: spot; var g: integer);
begin
   g := 0;
   if far(p.a) then begin
      rtg(raoff, sval[p.a]); g := temp(tylng, 0); put(g, tylng)
   end
end;

procedure regain(var p: spot; g: integer);
begin fetch(g, tylng); rtg(raref, sval[p.a]); if p.off <> 0 then op1(xadpw, p.off) end;

{ goal(p, true), but p can wait so; and when what came next is there, it is put under that }
procedure waiting(var p: spot; var g: integer);
begin
   g := 0;
   if nextpar then begin
      locate(p, true); if far(p.a) then hold(p, g) else pushed(p)
   end
   else goal(p, true)
end;

procedure below(var p: spot; g: integer);
begin if g <> 0 then begin regain(p, g); op0(xswp) end end;

{ of one TYPE? }
procedure alike(var p, q: spot);
begin if (p.ty <> q.ty) or (p.x <> q.x) then error(8) end;

{ an expression's value for a t }
procedure valuefor(t: typ);
begin if t = tyfix then valued(tystr) else valued(t) end;

procedure assign;
var p, q: spot; at, n, back, d: integer; first, lc: boolean;
   function distant: boolean;
   var k: integer;
   begin
      seek := true; k := entry(sarray, typeof); seek := false;
      distant := far(k) or auto and (k = 0)
   end;
begin
   first := false;
   if tok = tname then if nextpar then if traps or calling or distant then begin
      { an element, and a function that may change its subscripts, or that they change
        something with, or both may be an error, or it can be far away: the value comes first }
      at := tokat; n := nlit; d := 0; lc := false; looktype(p); next;
      repeat
         if tok = tlpar then d := d + 1 else if tok = trpar then d := d - 1
         else if tok = tname then if isfn or (procof(false) <> 0) then lc := true;
         next
      until (d = 0) or (tok = teol);
      if (tok = tdot) and (p.ty = tyrec) then begin
         seek := true; fields(p, 1); seek := false; next
      end;
      first := tok = teq;
      if first then begin
         nlit := n; next;
         if p.ty = tyrec then lifted(q)
         else begin
            valuefor(p.ty);
            if lc and (p.ty in [tystr, tyfix]) then begin
               nostring; rt(rscat)           { it may change }
            end
         end;
         back := tokat; lp := at; next; goal(p, true);
         case p.ty of
            tyint, tystr, tyfix, tyrec: begin
               op0(xswp); if p.ty = tyrec then alike(p, q); storeto(p.ty, p.x)
            end;
            tylng: rt(rstlt);
            tysng: rt(rstst);
            tydbl: rt(rstdt)
         end;
         lp := back; next
      end
      else begin lp := at; nlit := n; next end
   end;
   if not first then begin
      goal(p, false); equals;
      if p.ty = tyrec then begin source(q); alike(p, q) end else valuefor(p.ty);
      if not p.onstack then putat(p.g, p.off, p.ty) else storeto(p.ty, p.x)
   end
end;

{ LSET a = b, RSET a = b: a string to the left or right in the room there is; or a
  record's bytes, whatever they mean }
procedure justify(right: boolean);
var p, q: spot; n, g: integer;
begin
   next; waiting(p, g); equals;
   if p.ty = tyrec then begin
      if right then error(8);
      lifted(q);
      n := size(tyrec, p.x); if size(tyrec, q.x) < n then n := size(tyrec, q.x);
      below(p, g); op1(xmov, n)
   end
   else begin
      if p.ty < tystr then error(8);
      valued(tystr); below(p, g);
      if p.ty = tyfix then begin
         op1(xconw, p.x);
         if right then rt(rrfix) else rt(rsfix)
      end
      else if right then rt(rrset) else rt(rlset)
   end
end;

{ [#]n of a statement that needs it more than once: chan loads it }
procedure channel;
var x: item;
begin
   if tok = thash then next;
   expr(x); toint(x);
   chg := 0; chv := x.v;
   if not x.con then begin chg := temp(tyint, 0); put(chg, tyint) end
end;

procedure chan;
begin if chg = 0 then op1(xconw, chv) else fetch(chg, tyint) end;

{ PRINT, LPRINT, and PRINT #. If the statement calls a procedure, that may print too: then
  the output goes to the file only for each item, once it is known. After USING two hidden
  variables have the format, and how far it is used; an item is a string, or a number as
  STR$ writes it }
procedure printed;
var x: item; more, tab, each: boolean; how: integer;       { how: 0 no file, 1 #n, 2 LPRINT }
    fmt, at, items, g: integer;                            { fmt: 0 without USING }

   procedure towards;
   begin
      if how = 1 then begin chan; rt(rfout) end
      else if how = 2 then rt(rlpout)
   end;

   procedure out(m: integer);
   begin
      if each then towards; rt(m); if each then rt(rfend)
   end;

   { the item on the stack, of kind k, by the format }
   procedure byformat(k: integer);
   begin
      if (k = 0) and litout then mine;      { extra.asm can take the place of a literal's page }
      op1(xconw, k); address(fmt); address(at); out(ruse)
   end;

   procedure formatted;
   var k: integer;
   begin
      expr(x); if exact(x) then x.ty := tysng;
      narrow(x); k := ord('E');
      case x.ty of
         tyint: rt(rstri);
         tylng: rt(rstrl);
         tysng: begin                      { as memory has it, 24 bits }
               g := temp(tysng, 0); put(g, tysng); fetch(g, tysng);
               x.wide := false; convert(x, tydbl); rt(rstrd)
            end;
         tydbl: begin k := ord('D'); rt(rstrd) end;
         tystr: k := 0
      end;
      byformat(k); more := (tok = tcomma) or (tok = tsemi); if more then next
   end;

begin
   how := 2 * ord(tok = klprint); next; more := false; fmt := 0; items := 0;
   if tok = thash then begin
      how := 1; channel; if tok <> tcomma then error(43); next
   end;
   each := how > 0; if each then each := calling;
   if how > 0 then towards;                { the file is looked at before the items are }
   if each then rt(rfend);
   while not ending do begin
      if (tok = kusing) and (fmt = 0) then begin
         next; valued(tystr); if tok <> tsemi then error(56); next;
         fmt := temp(tystr, 0); put(fmt, tystr);
         op1(xconw, 0); at := temp(tyint, 0); put(at, tyint);
         if ending then
            if items = 0 then begin op1(xconw, 0); byformat(-1) end
            else more := true
      end
      else items := 1;
      if ending then
      else if (fmt <> 0) and (tok <> ktab) and (tok <> kspc) then formatted
      else if tok = tcomma then begin out(rprz); more := true; next end
      else if tok = tsemi then begin more := true; next end
      else begin
         more := false;
         begin
            if (tok = ktab) or (tok = kspc) then begin
               tab := tok = ktab; next; argument(x); toint(x);
               if tab then out(rtab) else out(rspc);
               more := true;
               if fmt <> 0 then if (tok = tcomma) or (tok = tsemi) then next
            end
            else begin
               expr(x); if exact(x) then x.ty := tysng;
               narrow(x);
               case x.ty of
                  tyint: out(rpri);
                  tylng: out(rprl);
                  tysng: out(rprf);
                  tydbl: out(rprd);
                  tystr: out(rprs)
               end
            end
         end
      end
   end;
   if more then out(rpre) else out(rprnl);
   if (how > 0) and not each then rt(rfend)
end;

{ WRITE, WRITE # }
procedure written;
var x: item; first, each, tofile: boolean;

   procedure towards;
   begin chan; rt(rfoutw) end;

begin
   next; tofile := tok = thash;
   if tofile then begin channel; if tok <> tcomma then error(43); next end;
   each := tofile; if each then each := calling;
   if tofile then towards;
   if each then rt(rfend);
   first := true;
   while not ending do begin
      if not first then begin
         if (tok <> tcomma) and (tok <> tsemi) then error(43); next
      end;
      expr(x); if exact(x) then x.ty := tysng;
      narrow(x);
      case x.ty of
         tyint: rt(rstri);
         tylng: rt(rstrl);
         tysng: rt(rstrf);
         tydbl: rt(rstrd);
         tystr:
      end;
      if each then towards;
      if not first then rt(rwrc);
      if x.ty = tystr then rt(rwrs) else rt(rwrn);
      if each then rt(rfend);
      first := false
   end;
   if each then towards;
   if tofile then rt(rfwend) else rt(rprnl)
end;

procedure jump(m: integer);
begin next; opl(m, dest) end;

{ GO TO, GO SUB }
procedure go;
begin
   next;
   if tok = kto then jump(xjmpw)
   else if tok = ksub then jump(xgosub)
   else error(34)
end;

procedure returned;
begin
   next;
   if ending then op0(xretsub)
   else begin op0(xrdrop); opl(xjmpw, dest) end
end;

{ ON ERROR GOTO a line of the main program's, or 0 }
procedure onerror;
var k: integer;
begin
   next; if tok <> kgoto then error(34);
   next; isline;
   if tok = tint then k := tval else k := 1;
   if k = 0 then begin next; rt(ronoff) end
   else begin
{<onerror}
      k := entry(slabel, tyint); next;
      if sb[k] = 0 then sb[k] := 1 else if sb[k] <> 1 then error(15);
      opl(yonerr, sval[k])
{onerror>}
   end
end;

{ RESUME, RESUME 0, RESUME NEXT, or to a line }
procedure resumes;
var k: integer;
begin
{<resumes}
{resumes>}
   if cur > 0 then error(54);
   next; k := 0;
   if not ending then
      if tok = knext then begin k := -1; next end
      else if tok <> tint then k := 1
      else if tval <> 0 then k := 1
      else next;
   if k = 0 then rt(rres)
   else if k < 0 then rt(rresn)
   else begin rt(rresl); opl(xjmpw, dest) end
end;

{ a place for RESUME and RESUME NEXT: a statement begins. If from > 0, RESUME goes to
  that label instead; if on > 0, RESUME NEXT to that one }
procedure stm(from, on: integer);
begin
   if traps then begin
      if (from > 0) or (on > 0) then begin op1(ystml, from); emitw(on) end
      else emit(ystm)
   end
end;

procedure ongo;
var k, after, l: integer; sub: boolean;
begin
   next;
   if tok = kerror then onerror
   else begin
   integral; rt(ronck);
   sub := tok = kgosub;
   if not sub and (tok <> kgoto) then error(34);
   k := 0; after := newlabel;
   { a target finds the number still on the stack: it is dropped there }
   repeat
      next; k := k + 1; l := newlabel;
      op1(xpick, 0); op1(xconw, k); op0(xeq);
      opl(xjfw, l); op0(xdrop);
      if sub then begin
         opl(xgosub, dest); opl(xjmpw, after)
      end
      else opl(xjmpw, dest);
      place(l)
   until tok <> tcomma;
   op0(xdrop); place(after)
   end
end;

{ IF c THEN or IF c GOTO: a line, or a block that ends at END IF }
procedure ifs;
var no, done: integer;
begin
   next; no := newlabel; condition(no, false);
   if tok = kgoto then begin
      enter(bline); jump(xjmpw); stm(0, 0)
   end
   else begin
      if tok <> kthen then error(17);
      next;
      if tok = teol then begin
         enter(bif); btop[nest] := no
      end
      else begin
         enter(bline);
         if tok in [tint, treal] then begin opl(xjmpw, dest); stm(0, 0) end
      end
   end;
   if bkind[nest] = bline then begin
      statements;
      if tok = kelse then begin
         stm(0, 0); done := newlabel; opl(xjmpw, done); place(no); no := done;
         next;
         if tok in [tint, treal] then opl(xjmpw, dest);
         statements
      end;
      while bkind[nest] <> bline do unended;
      nest := nest - 1; place(no)
   end
end;

{ ELSE, ELSEIF and END IF of a block }
procedure otherwise;
begin
   inside(bif, 25);
   if bexit[nest] = 0 then bexit[nest] := newlabel;
   opl(xjmpw, bexit[nest]); place(btop[nest]);
   if tok = kelse then begin next; bkind[nest] := belse end
   else begin
      next; stm(0, 0); btop[nest] := newlabel; condition(btop[nest], false);
      if tok <> kthen then error(17);
      next
   end
end;

procedure endif;
begin
   if nest <= pnest then error(25);
{<endif}
{endif>}
   if bkind[nest] = bif then place(btop[nest])
   else if bkind[nest] <> belse then error(25);
   if bexit[nest] <> 0 then place(bexit[nest]);
   nest := nest - 1; next
end;

{ past(variable, limit, step)? }
procedure passed(v, l, s: integer; t: typ);
begin
   fetch(v, t); fetch(l, t); fetch(s, t);
   if t = tyint then op0(xpast)
   else if t = tylng then rt(rlpast) else rt(rdpast)
end;

{ are the variable and the limit of the innermost FOR where nxti, nxtf reach them? }
function near(frame: boolean): boolean;
var v, l: integer;
begin
   v := bvar[nest]; l := blim[nest];
   if frame then near := (v < 0) and (v >= -128) and (l < 0) and (l >= -128)
   else near := global(v) and global(l)
end;

{ the addresses of step, limit and variable }
procedure three;
begin address(bstep[nest]); address(blim[nest]); address(bvar[nest]) end;

{ An INTEGER's step is a constant, bconst, or it is kept: bstep. Others' is
  kept always }
procedure fors;
var k, s: integer; x: item; stepped: boolean; t: typ;
begin
   next;
   if tok <> tname then error(27);
   if holder <> 0 then error(27);
   k := variable; next;
   if ssort[k] <> svar then error(29);
   t := sty[k]; if t >= tystr then error(8);
   equals; valued(t);
   if tok <> kto then error(18);
   next; valued(t);
   stepped := t <> tyint; s := 1;
   if tok = kstep then begin
      next; expr(x); numeric(x);
      if x.con and (x.ty = tyint) and not stepped then s := x.v
      else begin convert(x, t); stepped := true; s := newvar(t); put(s, t) end
   end
   else if stepped then begin
      s := newvar(t); x.con := true; x.ty := tyint; x.v := 1; x.pend := teol;
      x.wide := false; convert(x, t); put(s, t)
   end;
   enter(bfor);
   bvar[nest] := sval[k]; blim[nest] := newvar(t); bty[nest] := t;
   if stepped then begin bstep[nest] := s; bconst[nest] := 0 end
   else begin bstep[nest] := 0; bconst[nest] := s end;
   put(blim[nest], t); put(bvar[nest], t);
   btop[nest] := newlabel; bexit[nest] := newlabel;
   if (t = tysng) and not near(false) then begin
      three; rt(rfpst); op1(xconw, 0); op0(xeq)
   end
   else if t = tysng then begin
      opg(xpastf, bvar[nest]); emitw(blim[nest]); emitw(s); op1(xconw, 0); op0(xeq)
   end
   else if stepped then begin
      passed(bvar[nest], blim[nest], s, t); op1(xconw, 0); op0(xeq)
   end
   else begin
      fetch(bvar[nest], t); fetch(blim[nest], t);
      if s >= 0 then op0(xle) else op0(xge)
   end;
   opl(xjfw, bexit[nest]); place(btop[nest])
end;

{ NEXT, or its next variable }
procedure nexts;
var k: integer; more: boolean;
begin
   next; more := true;
   while more do begin
      inside(bfor, 19); more := false;
      if tok = tname then begin
         k := variable; next;
         if sval[k] <> bvar[nest] then error(19);
         more := tok = tcomma
      end;
      if (bty[nest] = tysng) and not near(false) then begin
         three; rt(rfnxt); opl(xjfw, btop[nest])
      end
      else if bty[nest] = tysng then begin
         opg(xnxtf, bvar[nest]); emitw(blim[nest]); emitw(bstep[nest]);
         emitw(btop[nest])
      end
      else if (bstep[nest] = 0) and (bconst[nest] = 1) and near(true) then begin
         op1(xnxtl, bvar[nest]); emitw(blim[nest]); emitw(btop[nest])
      end
      else if (bstep[nest] = 0) and (bconst[nest] = 1) and near(false) then begin
         opg(xnxti, bvar[nest]); emitw(blim[nest]); emitw(btop[nest])
      end
      else if bty[nest] = tydbl then begin
         address(bvar[nest]); address(blim[nest]);
         rtg(rdnxt, bstep[nest]); opl(xjfw, btop[nest])
      end
      else begin
         fetch(bvar[nest], bty[nest]);
         if bstep[nest] = 0 then op1(xadiw, bconst[nest])
         else begin fetch(bstep[nest], bty[nest]); numop(tplus, bty[nest]) end;
         put(bvar[nest], bty[nest]);
         if bstep[nest] <> 0 then
            passed(bvar[nest], blim[nest], bstep[nest], bty[nest])
         else begin
            fetch(bvar[nest], tyint); fetch(blim[nest], tyint);
            if bconst[nest] >= 0 then op0(xgt)
            else op0(xlt)
         end;
         opl(xjfw, btop[nest])
      end;
      place(bexit[nest]); nest := nest - 1;
      if more then begin next; if tok <> tname then error(27) end
   end
end;

procedure whiles;
begin
   next; enter(bwhile); btop[nest] := newlabel; bexit[nest] := newlabel;
   place(btop[nest]); condition(bexit[nest], false)
end;

procedure wend;
begin
   inside(bwhile, 21); next;
   opl(xjmpw, btop[nest]); place(bexit[nest]); nest := nest - 1
end;

procedure dos;
begin
   next; enter(bdo); btop[nest] := newlabel; bexit[nest] := newlabel; bconst[nest] := ord(tok in [kwhile, kuntil]);
   place(btop[nest]);
   if tok = kwhile then begin next; condition(bexit[nest], false) end
   else if tok = kuntil then begin next; condition(bexit[nest], true) end
end;

procedure loops;
begin
   inside(bdo, 23); next;
   if tok in [kwhile, kuntil] then if bconst[nest] = 1 then error(23);     { DO has one }
   if tok = kwhile then begin next; condition(btop[nest], true) end
   else if tok = kuntil then begin next; condition(btop[nest], false) end
   else opl(xjmpw, btop[nest]);
   place(bexit[nest]); nest := nest - 1
end;

procedure exits;
var b: block; k: integer;
begin
   next; b := bdo; k := nest;
   if tok in [ksub, kfunction, kdef] then begin
      if cur = 0 then error(48);
      opl(xjmpw, lexit); k := -1
   end
   else if tok = kfor then b := bfor
   else if tok = kwhile then b := bwhile
   else if tok <> kdo then error(6);
   next;
{<exits}
   while k > pnest do
      if bkind[k] = b then begin
{exits>}
         opl(xjmpw, bexit[k]); k := -1
      end
      else k := k - 1;
   if k = pnest then error(30)
end;

{ SELECT CASE: the value is kept in a variable of its own. btop is the label of
  the next CASE }
procedure selects;
var x: item;
begin
   next; if tok <> kcase then error(6);
   next; enter(bselect); bexit[nest] := newlabel;
   if traps then begin                  { blim: where it begins }
      blim[nest] := newlabel; place(blim[nest]); stm(blim[nest], bexit[nest])
   end;
   expr(x); narrow(x);
   bty[nest] := x.ty; bvar[nest] := newvar(x.ty); put(bvar[nest], x.ty);
   bconst[nest] := 0
end;

procedure cases;
var yes, no, g: integer; t: token; more: boolean; ty: typ;
   procedure compare(t: token);
   begin
      if ty = tystr then strop(t) else numop(t, ty);
      operator(t)
   end;
begin
   inside(bselect, 32); next; g := bvar[nest]; ty := bty[nest];
   if bconst[nest] <> 0 then opl(xjmpw, bexit[nest]);
   if btop[nest] <> 0 then place(btop[nest]);
   bconst[nest] := 1; btop[nest] := 0;
   if tok = kelse then next
   else begin
      yes := newlabel; no := newlabel; btop[nest] := no; more := true;
      if traps then stm(blim[nest], yes);
      while more do begin
         t := teq;
         if tok = kis then begin
            next; if not (tok in [teq, tne, tlt, tle, tgt, tge]) then error(6)
         end;
         if tok in [teq, tne, tlt, tle, tgt, tge] then begin t := tok; next end;
         fetch(g, ty); valued(ty);
         if tok = kto then begin
            next; compare(tge); fetch(g, ty); valued(ty); compare(tle);
            op0(xand)
         end
         else compare(t);
         { a match goes to the statements, by way of the opposite }
         op1(xconw, 0); op0(xeq); opl(xjfw, yes);
         more := tok = tcomma; if more then next
      end;
      opl(xjmpw, no); place(yes)
   end
end;

procedure endselect;
begin
   inside(bselect, 32); next;
   if btop[nest] <> 0 then place(btop[nest]);
   place(bexit[nest]); nest := nest - 1
end;

{ DEFINT A-C, X }
procedure defs(t: typ);
var a, b, c: char;
begin
   repeat
      next;
      if tok <> tname then error(35);
      if nlen <> 1 then error(35);
      a := name[1]; b := a; next;
      if tok = tminus then begin
         next; if tok <> tname then error(35);
         if nlen <> 1 then error(35);
         b := name[1]; next
      end;
      if b < a then begin c := a; a := b; b := c end;
{<defs}
      for c := a to b do deft[c] := t
{defs>}
   until tok <> tcomma
end;

{ are the bounds from here on constants? The caller has the "(" }
function known: boolean;
var l, n, depth, k: integer; yes: boolean;
begin
   l := lp; n := nlit; depth := 1; yes := true; next;
   while (depth > 0) and (tok <> teol) do begin
      if tok = tlpar then depth := depth + 1
      else if tok = trpar then depth := depth - 1
      else if tok = tname then begin
         k := entry(svar, typeof);
         if ssort[k] <> sconst then yes := false
         else if sty[k] <> tyint then yes := false
      end
      else if not (tok in [tint, tcomma, kto, tplus, tminus, tstar]) then yes := false;
      next
   end;
   lp := l; nlit := n; tok := tlpar; known := yes
end;

{ the type after an AS; tx: how long a STRING * n is, or which TYPE }
function astype: typ;
var x: item; t: typ;
begin
   next; t := tyint; tx := 0;
   if tsuf <> ' ' then error(6);
   if tok = tname then begin
      t := tyrec; seek := pass = 2; tx := entry(srec, tyint); seek := false;
      if tx = 0 then error(50)
   end
   else if tok = ksingle then t := tysng
   else if tok = kstring then t := tystr
   else if tok = klong then t := tylng
   else if tok = kdouble then t := tydbl
   else if tok <> kinteger then error(6);
   next;
   if tok = tstar then begin
      if t <> tystr then error(6);
      next; consting := true; primary(x); consting := false;
      if not x.con or (x.ty <> tyint) then error(31);
      if x.v < 1 then error(31);
      t := tyfix; tx := x.v
   end;
   astype := t
end;

{ TYPE name: up to END TYPE its fields come, instead of statements }
procedure typed;
var k: integer;
begin
   if (cur > 0) or (nest > 0) then error(47);
   next; if tok <> tname then error(27);
   k := entry(srec, tyint); if (sval[k] <> 0) or (svis[k] <> 0) then error(28);
{<typed}
   svis[k] := 1; intype := k; next
{typed>}
end;

{ name AS type }
procedure afield;
var k, j, n: integer; nm: names; t: typ;
begin
   if tok = kend then begin
      next; if tok <> ktype then error(53);
      next; if sval[intype] = 0 then error(50);
      intype := 0
   end
   else begin
      if (tok <> tname) and (tok <= tother) or (tsuf <> ' ') or (dot > 0) then
         error(6);
      nm := name; n := nlen; next; if tok <> kas then error(6);
      j := intype; intype := 0; t := astype; if t = tystr then error(52);
      intype := j; if t = tyrec then if tx = j then error(50);
      name := nm; nlen := n; tsuf := ' '; frec := intype;
      k := entry(sfield, t); if sb[k] <> 0 then error(28);
      sb[k] := intype; sx[k] := tx; sval[k] := sval[intype];
      if intmax - size(t, tx) < sval[intype] then error(40);
      sval[intype] := sval[intype] + size(t, tx)
   end
end;

{ DIM, REDIM and STATIC (which has only a "()"). Bounds that are constants make an array whose place is known,
  but for REDIM }
procedure dims(how: char);
var t: typ; k, n, m, i, l: integer; bare, fixed, isarray, all, inframe: boolean; kept: names;
    x: item; lo, hi: array [1..dimmax] of integer;
   { a bound, as a number or as code }
   function bound: integer;
   begin
      expr(x); settle(x);
      if fixed then begin
         if not x.con or (x.ty <> tyint) then error(36);
         bound := x.v
      end
      else begin toint(x); bound := 0 end
   end;
begin
   next; all := tok = kshared;
   if all then begin if (cur > 0) or (how = 'S') then error(6); next end;
   repeat
      if tok = tcomma then next;
      if tok <> tname then error(27); inframe := auto and (how <> 'S');
      t := typeof; bare := false; fixed := false; m := 0;
      kept := name; n := nlen; next;            { the type's word comes in name }
      isarray := tok = tlpar;
      if (how = 'R') and not isarray then error(37);
      if isarray and (how = 'S') then begin next; close end
      else if isarray then begin
         fixed := known and (how <> 'R');
         next;
         repeat
            if tok = tcomma then next;
            if m = dimmax then error(39);
            m := m + 1;
            if fixed then begin
               hi[m] := bound; lo[m] := base;
               if tok = kto then begin next; lo[m] := hi[m]; hi[m] := bound end;
               if hi[m] < lo[m] then error(40)
            end
            else begin
               l := bound;
               if tok = kto then begin next; l := bound end
               else begin op1(xconw, base); op0(xswp) end
            end
         until tok <> tcomma;
         close
      end;
      tx := 0; if tok = kas then begin t := astype; bare := true end;
      name := kept; nlen := n; if bare then tsuf := ' ' else tsuf := '?';
      if (how = 'S') or (how = 'D') and not infn then emode := own;
      if isarray then k := entry(sarray, t) else k := entry(svar, t);
      emode := normal;
{<dims}
{dims>}
      if all then svis[k] := shared;
      if sval[k] = 0 then sx[k] := tx else if sx[k] <> tx then error(28);
      if not isarray then begin
         if ssort[k] <> svar then error(28);
         if bare then sbare[k] := true;
         if sval[k] = 0 then
            if inframe then sval[k] := newplace(t, tx) else sval[k] := storage(size(t, tx))
         else if how = 'S' then error(28)
      end
      else if how = 'S' then begin
         if sval[k] <> 0 then error(28);
         sline[k] := 3; if bare then sbare[k] := true
      end
      else begin
         inframe := inframe and (sline[k] <> 3);
         if sval[k] <> 0 then begin
            if how <> 'R' then error(28);
            if (sline[k] <= 0) or (sline[k] = 2) and (sval[k] >= 0) or (sn[k] <> chr(0)) and (ord(sn[k]) <> m) then error(28)
         end
         else begin
            if bare then sbare[k] := true;
            sn[k] := chr(m); sb[k] := nbound;
            if fixed then begin
               for i := 1 to m do newbound(lo[i], hi[i]);
               if inframe then begin
                  if t = tystr then i := bytes(k) else i := size(t, tx);     { not too large? }
                  room(k, true)
               end
               else if large(k) then begin
                  sline[k] := 2; sval[k] := storage(6 + 6 * m); shape(k); make(k, 3)
               end
               else room(k, false)
            end
            else begin
               sline[k] := 1;
               if inframe then sval[k] := local(6 + 6 * m)
               else sval[k] := storage(6 + 6 * m)
            end
         end;
         if not fixed then begin
            if how = 'R' then rtg(raeras, sval[k]);
            op1(xconw, m);
            if t = tystr then op1(xconw, minint + 4)
            else op1(xconw, size(t, tx));
            make(k, 2)
         end
      end
   until tok <> tcomma
end;

{ CONST. One of an operation on SINGLEs is worked out where it stands, and kept }
procedure consts;
var k, n, i: integer; x: item; t: typ; bare: boolean; kept: names;
begin
   repeat
      next;
      if tok <> tname then error(27);
      t := typeof; bare := tsuf = ' '; kept := name; n := nlen;
      next; equals; consting := true; expr(x); settle(x); consting := false;
      if bare then t := x.ty                    { the value's own }
      else if x.con and (x.ty <> t) then convert(x, t);
      name := kept; nlen := n; tsuf := ' ';
      emode := own; k := entry(svar, t); emode := normal;
      if (ssort[k] <> svar) or (sval[k] <> 0) then error(28);
{<consts}
{consts>}
      sbare[k] := true;
      if not x.con then begin
         convert(x, t); ssort[k] := sfixed; sval[k] := newvar(t);
         put(sval[k], t)
      end
      else if t = tyint then begin ssort[k] := sconst; sval[k] := x.v end
      else begin
         if npool + x.len > poolmax then error(12);
         ssort[k] := sconst; sval[k] := npool; sline[k] := x.len;
         if x.minus then sline[k] := -x.len;
         for i := 1 to x.len do pool[npool + i] := lits[x.at + i];
         npool := npool + x.len
      end
   until tok <> tcomma
end;

procedure swaps;
var a, b: spot; g: integer;
begin
   next; g := 0; if calling then waiting(a, g) else goal(a, true);
   comma; goal(b, true); below(a, g);
   if (a.ty >= tystr) and (b.ty >= tystr) and (a.ty < tyrec) and (b.ty < tyrec) and
      ((a.ty <> b.ty) or (a.x <> b.x)) then begin       { strings of two kinds }
      g := temp(tystr, 0);
      op1(xpick, 0); load1(b.ty, b.x); put(g, tystr);
      op1(xpick, 1); load1(a.ty, a.x); storeto(b.ty, b.x);
      address(g); rt(rsmov); storeto(a.ty, a.x)
   end
   else begin
      alike(a, b);
      if a.ty = tystr then rt(rsswap)
      else begin op1(xconw, size(a.ty, a.x)); rt(rnswap) end
   end
end;

{ -------------------------------------------------- DATA, READ, INPUT }

{ the kinds of the variables that come, as a literal: $ for a string. Nothing else is
  done yet }
procedure kinds;
var at, n, depth: integer; p: spot;
   procedure one;
   begin if p.ty >= tystr then str[slen] := '$' else str[slen] := '#' end;
begin
   at := tokat; n := nlit; depth := 0; slen := 0;
   repeat
      if (tok = tname) and (depth = 0) then begin
         looktype(p); slen := slen + 1; one
      end
      else if (tok = tdot) and (depth = 0) then begin
         seek := true; fields(p, 1); seek := false; one
      end;
      if tok = tlpar then depth := depth + 1
      else if tok = trpar then depth := depth - 1;
      if not (tok in [teol, tcolon]) then next
   until tok in [teol, tcolon, kelse];
   lp := at; nlit := n; next
end;

{ a string read by m, to the address on the stack }
procedure stringto(m: integer; var p: spot);
var g: integer;
begin
   if p.ty = tystr then rt(m)
   else begin
      g := temp(tystr, 0); address(g); rt(m); address(g); rt(rsmov);
      storeto(p.ty, p.x)
   end
end;

{ a value read by routine 1, 2 or 3 of READ or INPUT into each variable }
procedure values(input: boolean);
var p: spot; more: boolean;
begin
   more := true;
   while more do begin
      goal(p, true);
      case p.ty of
         tylng, tydbl: begin
            if input then rt(rinn) else rt(rrdn);
            rt(rdnum); change(tydbl, p.ty); storeto(p.ty, 0)
         end;
         tyint: if input then rt(rini) else rt(rrdi);
         tysng: if input then rt(rinf) else rt(rrdf);
         tystr, tyfix:
            if input then stringto(rins, p) else stringto(rrds, p);
         tyrec: error(8)
      end;
      more := tok = tcomma; if more then next
   end
end;

{ INPUT #n, a, b and LINE INPUT #n, a$ }
procedure filein(whole: boolean);
var p: spot; more: boolean;
begin
   channel; more := true;
   while more do begin
      comma; goal(p, true); chan;
      if whole then begin
         if not (p.ty in [tystr, tyfix]) then error(8);
         rt(rfline)
      end
      else begin op1(xconw, ord(p.ty in [tystr, tyfix])); rt(rffld) end;
      case p.ty of                      { a number is what VAL says }
         tyint: begin rt(rval); change(tysng, tyint) end;
         tysng: rt(rval);
         tylng, tydbl: begin rt(rdval); change(tydbl, p.ty) end;
         tystr, tyfix: ;
         tyrec: error(8)
      end;
      storeto(p.ty, p.x);
      more := (tok = tcomma) and not whole
   end
end;

{ INPUT ; "prompt" ; a, b }
procedure inputs(whole: boolean);
var mark: boolean; p: spot;
begin
   next; mark := not whole;
   if tok = thash then filein(whole) else begin
   if tok = tsemi then next;
   if tok = tstr then begin
      literal; next;
      if (tok <> tsemi) and (tok <> tcomma) then error(6);
      if tok = tcomma then mark := false;
      next
   end
   else nostring;
   if tok <> tname then error(27);
   if whole then begin
      goal(p, true); if not (p.ty in [tystr, tyfix]) then error(8);
      stringto(rinln, p)
   end
   else begin
      kinds; literal;
      op1(xconw, ord(mark)); rt(rinput); values(true)
   end
   end
end;

{ LINE INPUT, or LINE [[STEP] (x, y)] - [STEP] (x, y) [, [colour] [, [B[F]] [, style]]] }
procedure lines;
var hi: integer; x: item;
begin
   next;
   if tok = kinput then inputs(true)
   else begin
      gflags := 0; hi := 0;
      if tok <> tminus then begin spots(8); hi := 16 end;
      if tok <> tminus then error(6);
      next; spots(1);
      if more then
         if tok <> tcomma then begin integral; hi := hi + 8 end
         else op1(xconw, 0)
      else op1(xconw, 0);
      if more then
         if tok = tname then begin
            if name[1] <> 'B' then error(6);
            if nlen = 1 then hi := hi + 1
            else if (nlen = 2) and (name[2] = 'F') then hi := hi + 2
            else error(6);
            next
         end;
      if more then begin
         hi := hi + 4; expr(x); settle(x);
         if form(x) = tyint then toint(x) else begin convert(x, tylng); gflags := gflags + 64 end
      end
      else op1(xconw, 0);
      graph(2, hi)
   end
end;

{ DATA: items as they are, but for the blanks around them; or in quotes }
procedure datas;
var c: char; more, quoted: boolean; i, n: integer;
begin
   more := true;
   while more do begin
      slen := 0; n := 0; quoted := false; c := ' ';
      while (lp <= llen) and (c = ' ') do begin
         c := line[lp]; if c = ' ' then lp := lp + 1
      end;
      if lp <= llen then if line[lp] = '"' then begin
         quoted := true; lp := lp + 1; c := ' ';
         while (lp <= llen) and (c <> '"') do begin
            c := line[lp]; lp := lp + 1;
            if c <> '"' then begin slen := slen + 1; str[slen] := c end
         end;
         n := slen
      end;
      c := ' '; more := false;
      while (lp <= llen) and (c <> ',') and (c <> ':') do begin
         c := line[lp];
         if c <> ':' then lp := lp + 1;
         if quoted and not (c in [' ', ',', ':']) then error(6);
         if (c <> ',') and (c <> ':') and not quoted then begin
            slen := slen + 1; str[slen] := c; if c <> ' ' then n := slen
         end
      end;
      more := c = ',';
      if n + ord(quoted) > 255 then error(1);
      mainb(ydat); mainb(n + ord(quoted));
      if quoted then mainb(34);               { the quote: READ takes it for no number }
      for i := 1 to n do mainb(ord(str[i]))
   end;
   next
end;

{ is the name just read this word? }
function isword(w: word9): boolean;
var i: integer; yes: boolean;
begin
   yes := (tok = tname) and (nlen < kwlen);
   for i := 1 to kwlen do
      if yes then
         if i <= nlen then yes := name[i] = w[i] else yes := w[i] = ' ';
   isword := yes
end;

{ READ, WRITE or READ WRITE: 1, 2, 3 }
function access: integer;
var k: integer;
begin
   k := 0; if tok = kread then begin k := 1; next end;
   if tok = kwrite then begin k := k + 2; next end;
   if k = 0 then error(6);
   access := k
end;

{ a name of a file }
procedure filename;
begin valued(tystr); mine end;

{ OPEN name FOR mode ACCESS a LOCK l AS #n LEN = l; or OPEN "O", #n, name, l }
procedure opens;
var mode, k: integer;
begin
   next; filename;
   if tok = tcomma then begin
      rt(rfmode); next; filenum; comma; filename;
      if tok = tcomma then begin next; integral end else op1(xconw, 128);
      rt(ropn2)
   end
   else begin
      mode := 5;
      if tok = kfor then begin
         next;
         if tok = kinput then mode := 1
         else if isword('OUTPUT   ') then mode := 2
         else if isword('APPEND   ') then mode := 3
         else if isword('BINARY   ') then mode := 4
         else if not isword('RANDOM   ') then error(6);
         next
      end;
      if isword('ACCESS   ') then begin next; mode := mode + 16 * access end;
      if tok = klock then begin next; k := access end
      else if tok = kshared then next;
      if tok <> kas then error(55);
      next; filenum;
      if tok = klen then begin next; equals; integral end
      else op1(xconw, 128);
      op1(xconw, mode); rt(ropen)
   end
end;

procedure closes;
begin
   next;
   if ending then rt(rclosa)
   else begin
      filenum; rt(rclose);
      while tok = tcomma do begin next; filenum; rt(rclose) end
   end
end;

{ a place in a file: its value, and what kind it is }
function where: integer;
var x: item;
begin
   expr(x); settle(x);
   if x.ty = tyint then begin load(x); where := 1 end
   else if (x.ty = tysng) and not x.con and not x.wide then where := 3
   else begin convert(x, tylng); where := 2 end
end;

{ GET #n, place, variable; PUT }
{ an array of numbers, or from one of its elements on: where that is, and its end. hi has more: see
  graph2.asm }
procedure pixels(var hi: integer);
var k: integer; whole: boolean;
begin
   if tok <> tname then error(27);
   k := entry(sarray, typeof); next; whole := tok <> tlpar;
   if whole and (sval[k] = 0) then error(42);
   if not (sty[k] in [tyint, tylng, tysng, tydbl]) then error(8);
   if not whole then element(k, true);
   if sline[k] <= 0 then begin
      if whole then address(sval[k]);
      address(sval[k]); op1(xadiw, bytes(k))
   end
   else begin
      if whole then op1(xconw, 0);
      address(sval[k]); hi := hi + 8
   end;
   if sty[k] = tyint then hi := hi + 32
   else if sty[k] = tylng then hi := hi + 96
end;

{ GET [STEP] (x, y)-[STEP] (x, y), array; PUT [STEP] (x, y), array [, how] }
procedure picture(out: boolean);
var hi: integer;
begin
   gflags := 0; hi := 0;
   if not out then begin
      hi := 16; spots(8); if tok <> tminus then error(6); next
   end;
   spots(1); comma; pixels(hi);
   if out then
      if more then begin
         if tok = kpset then hi := hi + 1
         else if tok = kpreset then hi := hi + 2
         else if tok = kand then hi := hi + 3
         else if tok = kor then hi := hi + 4
         else if tok <> kxor then error(6);
         next
      end;
   graph(12 + ord(out), hi)
end;

procedure getput(out: boolean);
var how, len: integer; p: spot;
begin
   next;
   if tok in [tlpar, kstep] then picture(out)
   else begin
   filenum; how := 0; len := 0;
   p.ty := tyint;
   if tok = tcomma then begin
      next; if (tok <> tcomma) and not ending then how := 2 * where
   end;
   if tok = tcomma then begin
      next; goal(p, true);
      if p.ty = tystr then how := how + 8 else len := size(p.ty, p.x)
   end
   else begin op1(xconw, 0); how := how + 16 end;
   op1(xconw, len); op1(xconw, how + ord(out)); rt(rfgp)
   end
end;

procedure seeks;
var k: integer;
begin next; filenum; comma; k := where; op1(xconw, k); rt(rfseek) end;

{ FIELD #n, width AS a$, ... }
procedure fielded;
var p: spot;
begin
   next; filenum; rt(rfield0);
   repeat
      comma; integral; if tok <> kas then error(55);
      next; goal(p, true); if p.ty <> tystr then error(8);
      rt(rfielda)
   until tok <> tcomma
end;

{ LOCK #n, from TO last: there is only the check that n is open }
procedure locked;
begin
   next; filenum; rt(rfchk);
   if tok = tcomma then begin
      next; if tok <> kto then begin valued(tylng); op0(xdrop); op0(xdrop) end;
      if tok = kto then begin next; valued(tylng); op0(xdrop); op0(xdrop) end
   end
end;

procedure widths;
begin
   next; if tok <> thash then error(5);
   filenum; comma; integral; rt(rfwid)
end;

{ NAME a AS b }
procedure renames;
begin
   next; filename; if tok <> kas then error(55);
   next; filename; rt(rfname)
end;

{ KILL and those like it }
procedure named(m: integer);
begin next; filename; rt(m) end;

procedure restores;
begin
   next;
   if ending then emit(yrest0) else opl(yrest, target)
end;

{ MID$(s, from, n) = t }
procedure midset;
var p: spot; g, h: integer;
begin
   next; open; g := 0;
   if nextpar then locate(p, false) else goal(p, true);
   if not (p.ty in [tystr, tyfix]) then error(8);
   if far(p.a) then begin                { it is done in a copy }
      h := temp(tyfix, p.x); address(h); op1(xpick, 1); if p.off <> 0 then op1(xadpw, p.off);
      op1(xmov, p.x); hold(p, g); address(h)
   end
   else pushed(p);
   if p.ty = tyfix then load1(p.ty, p.x);
   comma; integral;
   if tok = tcomma then begin next; integral end
   else op1(xconw, intmax);
   close; equals; valued(tystr); rt(rmids);
   if g <> 0 then begin regain(p, g); address(h); op1(xmov, p.x) end
end;

procedure options;
begin
   next; if tok <> tname then error(6);
   if (name[1] <> 'B') or (nlen <> 4) then error(6);
   next; if tok <> tint then error(6);
   if arrays then error(28);
   if tval > 1 then error(6);
{<options}
   base := tval; arrays := true; next
{options>}
end;

procedure erases;
var k: integer;
begin
   repeat
      next; if tok <> tname then error(27);
      k := entry(sarray, typeof); if sval[k] = 0 then error(42);
      address(sval[k]);
      if sline[k] > 0 then rt(raeras)
      else begin
         op1(xconw, bytes(k)); op1(xconw, ord(sty[k] = tystr));
         rt(raclr)
      end;
      next
   until tok <> tcomma
end;

{ an INTEGER from 1 to hi, or it is error 5 }
procedure upto(hi: integer);
var x: item; g, l: integer; known: boolean;
begin
   expr(x); toint(x); known := x.con;
   if known then known := (x.v >= 1) and (x.v <= hi);
   load(x);
   if not known then begin
      g := temp(tyint, 0); put(g, tyint); l := newlabel;
      fetch(g, tyint); op1(xconw, 1); op0(xlt); fetch(g, tyint); op1(xconw, hi); op0(xgt); op0(xorr);
      opl(xjfw, l); op1(xconw, 5); rt(rerror); place(l);
      fetch(g, tyint)
   end
end;

procedure locates;
begin
   next;
   if tok = tcomma then op1(xconw, 0) else upto(25);
   if tok = tcomma then begin next; upto(80) end
   else op1(xconw, 1);
   if tok = tcomma then error(5);
   rt(rlocat)
end;

{ SCREEN mode [, [colours] [, [page] [, page]]]: there is one page, 0 }
procedure screens;
begin
   next; integral; op1(xconw, 0);
   if more then begin
      if tok <> tcomma then begin integral; op0(xdrop) end;
      while more do if tok <> tcomma then begin integral; op0(xorr) end
   end;
   graph(0, 0)
end;

{ COLOR [a] [, [b] [, c]] }
procedure colours;
var i, b, hi: integer;
begin
   next; hi := 0; b := 1;
   for i := 1 to 3 do begin
      if ending or (tok = tcomma) then op1(xconw, 0)
      else begin integral; hi := hi + b end;
      b := b + b;
      if i < 3 then if tok = tcomma then next
   end;
   gflags := hi; graph(4, 0)
end;

{ PALETTE [colour, value] }
procedure palettes;
var x: item; hi: integer;
begin
   next; gflags := 0;
   if tok = kusing then begin
      next; hi := 0; pixels(hi); if hi < 32 then error(8);
      graph(15, hi)
   end
   else begin
   if ending then begin op1(xconw, 0); op1(xconw, 0) end
   else begin
      integral; comma; gflags := 1; expr(x); settle(x);
      if form(x) = tyint then toint(x) else begin convert(x, tylng); gflags := 3 end
   end;
   graph(5, 0)
   end
end;

{ PSET, 64, or PRESET, 32: [STEP] (x, y) [, colour] }
procedure plot(hi: integer);
begin
   next; gflags := 0; spots(1);
   if more then begin integral; hi := hi + 8 end else op1(xconw, 0);
   graph(1, hi)
end;

{ CIRCLE [STEP] (x, y), radius [, [colour] [, [start] [, [end] [, aspect]]]]. An angle is
  given with its sine and cosine }
procedure circles;
var hi: integer;
   procedure angle(b: integer);
   var g: integer;
   begin
      if more then
         if not ending and (tok <> tcomma) then begin
            valued(tysng); g := temp(tysng, 0); put(g, tysng);
            fetch(g, tysng); fetch(g, tysng); rt(rsin); fetch(g, tysng); rt(rcos); hi := hi + b
         end
   end;
begin
   next; gflags := 0; hi := 0; spots(1); comma; valued(tysng);
   if more then
      if ending or (tok = tcomma) then op1(xconw, 0) else begin integral; hi := 8 end
   else op1(xconw, 0);
   angle(1); angle(2);
   if more then begin valued(tysng); hi := hi + 4 end;
   graph(10, hi)
end;

{ PAINT [STEP] (x, y) [, [colour] [, border]] }
procedure paints;
var hi: integer; x: item;
begin
   next; gflags := 0; hi := 0; spots(1);
   if more then
      if ending or (tok = tcomma) then op1(xconw, 0)
      else begin
         expr(x); settle(x); if x.ty = tystr then error(5);     { no tiles yet }
         toint(x); hi := 8
      end
   else op1(xconw, 0);
   if more then begin
      if tok = tcomma then error(5);
      integral; hi := hi + 16
   end
   else op1(xconw, 0);
   graph(11, hi)
end;

{ VIEW, or WINDOW: [[SCREEN] (x, y)-(x, y) [, [colour] [, border]]] }
procedure views(world: boolean);
var i: integer; t: typ;
   procedure corner;
   begin open; valued(t); comma; valued(t); close end;
begin
   next; gflags := 0; t := tyint; if world then t := tysng;
   if ending then begin if not world then for i := 1 to 6 do op1(xconw, 0) end
   else begin
      if (tok = kprint) and not world then error(5);           { not yet }
      gflags := 1; if tok = kscreen then begin next; gflags := 3 end;
      corner; if tok <> tminus then error(6);
      next; corner;
      if not world then
         for i := 1 to 2 do
            if not more then op1(xconw, 0)
            else if (i = 1) and (tok = tcomma) then op1(xconw, 0)
            else begin integral; gflags := gflags + 4 * i end
   end;
   graph(6 + ord(world), 0)
end;

{ CLS n: it is 0, 1 or 2 }
procedure clears;
var g, l: integer;
begin
   integral; g := temp(tyint, 0); put(g, tyint); l := newlabel;
   fetch(g, tyint); op1(xconw, 0); op0(xlt); fetch(g, tyint); op1(xconw, 2); op0(xgt); op0(xorr);
   opl(xjfw, l); op1(xconw, 5); rt(rerror); place(l);
   fetch(g, tyint)
end;

procedure randomize;
var g: integer; ask: packed array [1..38] of char;
begin
   next;
   if ending then begin                 { it asks }
      ask := 'Random-number seed (-32768 to 32767)? ';
      for g := 1 to 38 do str[g] := ask[g];
      slen := 38; literal;
      g := newvar(tystr); address(g); rt(rinln);
      address(g); rt(rval)
   end
   else valued(tysng);
   rt(rseed)
end;

{ ----------------------------------------------- SUB, FUNCTION, DEF FN }

{ the code of procedure k begins. Its name is still there }
procedure begins(k, p: integer; def: boolean);
var i: integer;
begin
   if (cur > 0) or (nest > 0) and not def then error(47);
   cur := p; curk := k; infn := def; auto := false; cres := 0; nlstr := 0; ntmp := 0;
   msym := nsym; mpool := npool; mbound := nbound; pnest := nest; pfrom := lineno;
   flow := 8;                           { a function's value is at -8 }
   lexit := newlabel; lpro := newlabel; lbody := newlabel;
   op1(yproc, p); emit(nlen);
   for i := 1 to nlen do emit(ord(name[i]));
   lnsub := lineno; op1(yline, lineno); rt(renter); opl(xjmpw, lpro); place(lbody)
end;

{ the place of a function's value: the name is a variable's too, in its procedure }
procedure valueof(t: typ);
begin
   emode := own; naming := true; cres := entry(svar, t); naming := false; emode := normal; sbare[cres] := true;
   if t = tyint then sval[cres] := -8 else sval[cres] := local(sizeof(t))
end;

{ the symbols from msym on that were a procedure's go; labels, and what is the main
  program's, move down }
procedure forget;
var k, h, i, j, n: integer; kept: boolean;
begin
   for h := 0 to hashmax do while heads[h] > msym do heads[h] := slink[heads[h]];
   n := nsym; nsym := msym; npool := mpool; kept := false;
   for k := msym + 1 to n do
      if svis[k] >= 0 then begin
         nsym := nsym + 1; j := nsym;
         h := slong[k];
         for i := 1 to slong[k] do begin
            pool[npool + i] := pool[sat[k] + i];
            h := (h * 7 + ord(pool[npool + i])) mod (hashmax + 1)
         end;
         sat[j] := npool; slong[j] := slong[k]; npool := npool + slong[k];
         ssort[j] := ssort[k]; sty[j] := sty[k]; sbare[j] := sbare[k];
         sval[j] := sval[k]; svis[j] := svis[k]; sline[j] := sline[k]; sn[j] := sn[k];
         sb[j] := sb[k]; sx[j] := sx[k]; slink[j] := heads[h]; heads[h] := j;
         if ssort[j] in [sarray, sfunc] then kept := true
      end;
   if not kept then nbound := mbound
end;

{ END SUB and the like. The value is moved, strings and arrays are given back }
procedure finish;
var k, i, g: integer; t: typ;
begin
   while nest > pnest do unended;
   t := tyint; place(lexit);
   if cres > 0 then begin
      t := sty[cres]; g := sval[cres];
      if t = tystr then begin address(g); rt(rsmov); op1(xstlw, -8) end
      else if t = tysng then begin             { as it is, 4 bytes }
         fetch(g, tylng); put(result(t), tylng)
      end
      else if t <> tyint then begin fetch(g, t); put(result(t), t) end
   end;
   for i := 1 to nlstr do rtg(rsfre, lstr[i]);
   for k := msym + 1 to nsym do
      if (svis[k] = -1) and (ssort[k] = sarray) and (sval[k] < 0) then
         rtg(raeras, sval[k]);
   if infn then i := 0 else i := 2 * ord(sn[curk]);
   if (cres > 0) and (t in [tyint, tystr]) then op1(xretfw, i)
   else op1(xretw, i);
   lnsub := pfrom; op1(yline, pfrom); told := false; place(lpro);
   if traps then emit(ystmn);
   for k := msym + 1 to nsym do
      if (svis[k] = -1) and (ssort[k] = sarray) and (sline[k] = 2) and (sval[k] < 0) and (errors = 0) then begin
         shape(k); make(k, 2)
      end;
   opl(xjmpw, lbody); op1(yendp, flow);
   if infn then begin sval[curk] := cur; mbound := nbound end;
   cur := 0; pnest := 0; infn := false; auto := false; cres := 0; ntmp := 0; forget
end;

{ (a, b$, c() AS INTEGER) of a SUB or FUNCTION: in pass 1 the types are noted, in
  pass 2 they become names, whose places hold addresses }
procedure params(k: integer);
var i, n, c: integer; t: typ; bare: boolean; kept: names; nl: integer; sf: char;
begin
   n := 0;
   if tok = tlpar then begin
      next;
      if tok = trpar then next
      else begin
         repeat
            if n > 0 then next;
            if tok <> tname then error(27);
            n := n + 1; t := typeof; c := 0; tx := 0; kept := name; nl := nlen; sf := tsuf; next;
            if tok = tlpar then begin
               c := 16; next; if tok = tint then next; close
            end;
            bare := tok = kas; if bare then t := astype;
            if t = tyfix then error(6);
            c := c + ord(t);
            if pass = 1 then newbound(c, tx)
            else begin
               name := kept; nlen := nl; tsuf := '?'; emode := own;
               if c >= 16 then i := entry(sarray, t) else i := entry(svar, t);
               emode := normal;
               if (sval[i] <> 0) or (n > ord(sn[k])) then error(28);
               sbare[i] := bare; sx[i] := tx; sval[i] := parbase + 7 + 2 * (ord(sn[k]) - n);
               if c >= 16 then sline[i] := 1
            end
         until tok <> tcomma;
         close
      end
   end;
   if pass = 1 then sn[k] := chr(n)
end;

procedure procedures;
var k: integer; isf: boolean; t: typ;
begin
{<proc0}
{proc0>}
   isf := tok = kfunction; next; if tok <> tname then error(27);
   if isfn then error(6);
   t := typeof; if not isf and (tsuf <> ' ') then error(6);
   if pass = 1 then begin
      seek := true; k := entry(sproc, t); seek := false; if k <> 0 then error(28);
      k := entry(sproc, t); sbare[k] := true; sb[k] := nbound;
      sline[k] := ord(isf); nproc := nproc + 1; sval[k] := nproc; next; params(k)
   end
   else begin
      k := entry(sproc, t); if (svis[k] <> 0) or (sval[k] = 0) then error(28);
{<procs}
{procs>}
      svis[k] := lineno; begins(k, sval[k], false);
      if isf then valueof(t);
      next; params(k); auto := true;
      if tok = kstatic then begin next; auto := false end;
      if not ending then error(9)
   end
end;

{ DEF FNx(a, b) = expression, or lines to END DEF }
procedure deffn;
var k, i, n: integer; t, u: typ; more, bare: boolean; nm: names; nl: integer;
begin
   next; if tok <> tname then error(5);
   if not isfn then error(5);
   t := typeof; k := entry(sfunc, t); sbare[k] := true;
{<deffn}
{deffn>}
   if sval[k] <> 0 then error(28);
   nproc := nproc + 1; begins(k, nproc, true); sb[k] := nbound; valueof(t);
   next; n := 0;
   if tok = tlpar then begin
      more := true;
      while more do begin
         next; if tok <> tname then error(27);
         u := typeof; nm := name; nl := nlen; next;
         bare := tok = kas; if bare then u := astype;
         if u > tystr then error(8);
         name := nm; nlen := nl; tsuf := '?'; emode := own; i := entry(svar, u);
         emode := normal; if sval[i] <> 0 then error(28);
         sbare[i] := bare; sval[i] := storage(sizeof(u));
         n := n + 1; newbound(sval[i], ord(u)); more := tok = tcomma
      end;
      close
   end;
   sn[k] := chr(n);
   if tok = teq then begin
      next; valued(t);
      if t in [tyint, tystr] then put(sval[cres], t)
      else begin put(result(t), t); cres := 0 end;
      finish
   end
   else if not ending then error(6)
end;

procedure endproc;
begin
   if cur = 0 then error(48);
   next; finish
end;

procedure ends;
begin
   next;
   if tok = kif then endif
   else if tok = kselect then endselect
   else if tok in [ksub, kfunction, kdef] then endproc
   else begin
      if not ending then error(5);
      rt(rdone)
   end
end;

{ the main program's names, in a procedure }
procedure shares;
var k, nl: integer; t: typ; arr: boolean; nm: names; sf: char;
begin
   if (cur = 0) or infn then error(6);
   repeat
      next; if tok <> tname then error(27);
      t := typeof; nm := name; nl := nlen; sf := tsuf; next;
      arr := tok = tlpar; if arr then begin next; close end;
      tx := 0; if tok = kas then begin t := astype; sf := ' ' end;
      name := nm; nlen := nl; tsuf := sf; emode := mains;
      if arr then k := entry(sarray, t) else k := entry(svar, t);
      emode := normal;
      if svis[k] <> shared then svis[k] := cur;
      if sval[k] = 0 then
         if arr then error(42)
         else if ssort[k] = svar then begin
            sx[k] := tx; sval[k] := storage(size(t, tx))
         end
   until tok <> tcomma
end;

{ SUB name(...) again: its arguments }
procedure calls;
var k: integer;
begin
   next; if tok <> tname then error(27);
   k := procof(true); if k = 0 then error(46);
   next; invoke(k, tok = tlpar)
end;

{ a line with its number not told yet }
{<mark}
procedure mark;
begin
   if not told then begin
      told := true;
      if cur > 0 then begin
         if lineno = lnsub + 1 then emit(ynext) else op1(yline, lineno); lnsub := lineno
      end
      else begin
         if lineno = lnobj + 1 then emit(ynext) else op1(yline, lineno); lnobj := lineno
      end
   end
end;

{ a label where it stands }
procedure labelled;
var k, i, hi, lo: integer; ok, less: boolean; most: packed array [1..5] of char;
begin
   most := '65529';
   k := entry(slabel, tyint);
   if sline[k] = 0 then error(14);
   if sb[k] = 0 then sb[k] := cur + 1 else if sb[k] <> cur + 1 then error(15);
   sline[k] := 0; place(sval[k]);
   if cur > 0 then mainw(ymark, sval[k]);    { for RESTORE }
   if traps and (tok <> tname) then begin       { for ERL, up to 65529 }
      ok := nlen <= 5; less := nlen < 5;
      for i := 1 to nlen do
         if ok and not less then
            if name[i] < most[i] then less := true else ok := name[i] = most[i];
      if ok then begin
         hi := 0; lo := 0;
         for i := 1 to nlen do begin
            lo := lo * 10 + ord(name[i]) - ord('0');
            hi := hi * 10 + lo div 256; lo := lo mod 256
         end;
         emit(yerl); emit(hi); emit(lo)
      end
   end
end;
{mark>}

{ statements up to the line's end or an ELSE }
procedure statements;
var more, free, again: boolean;      { free: no colon is wanted }
    k, i: integer;
begin
   more := true; again := true;
   while more do begin
      free := false;
      if not ending then begin
         mark;
         if not (tok in [ksub, kfunction]) then stm(0, 0)
      end;
      stat := tokat; swide := 0; scall := 0; litout := false;
      { the handler may run while such a statement waits for its function: what they
        need for arguments must not be the same }
      if traps and not auto then begin
         if again then ntmp := 0; again := tok = kcall;
         if tok = tname then again := procof(true) <> 0;
         if not again then if not (tok in [teol, tcolon, ksub, kfunction, kdata, kdef, kdeclare, ktype]) then again := calling;
         if again then ntmp := 0
      end;
      for i := 1 to ntmp do tused[i] := false;
      if intype > 0 then begin if not ending then afield end
      else begin
      if (nest > 0) and not (tok in [teol, tcolon, kcase, kend]) then
         if bkind[nest] = bselect then if bconst[nest] = 0 then error(61);
      if (tok = kelse) and (nest > 0) then begin
         if bkind[nest] = bif then begin stm(0, 0); otherwise; free := true end
      end
      else if ending then
      else if tok = tname then begin
         k := procof(true);
         if k = 0 then assign else begin next; invoke(k, false) end
      end
      else if tok in [kprint, klprint, kif, kfor, knext, kgoto, kgosub, kreturn, klet,
                      kdo, kloop, kwhile, kwend] then
         case tok of
            kprint, klprint: printed;
            kif: ifs;
            kfor: fors;
            knext: nexts;
            kgoto: jump(xjmpw);
            kgosub: jump(xgosub);
            kreturn: returned;
            klet: begin next; assign end;
            kdo: dos;
            kloop: loops;
            kwhile: whiles;
            kwend: wend
         end
      else if tok in [kelseif, kend, kendif, kexit, kselect, kcase, kgo, kon,
                      kstop, ksystem, kdim, kconst, kswap, kdefint, kdefsng,
                      kdeflng, kdefdbl, kdefstr, krandom, kbeep, kcls,
                      kdata, kdef, kerase, kinput, kline, klocate, kmids, koption, kcall, kdeclare,
                      kerror, kresume, kopen, kclose, kreset, kget, kput, kseek, kfield, klock,
                      kunlock, kwidth, kname, kkill, kmkdir, krmdir, kchdir, kfiles, kwrite,
                      ksub, kfunction, kshared, kstatic, ktype, klset, krset, kread, kredim, krestore, ksleep,
                      kscreen, kcolor, kpalette, kpset, kpreset, kcircle, kpaint, kview, kwindow, kdraw, kplay, ksound] then
         case tok of
            kelseif: begin otherwise; free := true end;
            kend: ends;
            kendif: endif;
            kexit: exits;
            kselect: selects;
            kcase: cases;
            kgo: go;
            kon: ongo;
            kstop: begin next; rt(rstop) end;
            ksystem: begin next; rt(rdone) end;
            kdim: dims('D');
            kredim: dims('R');
            kstatic: begin if cur = 0 then error(6); dims('S') end;
            kshared: shares;
            ktype: typed;
            klset: justify(false);
            krset: justify(true);
            kcall: calls;
            kresume: resumes;
            kerror: begin next; integral; rt(rerror) end;
            ksub, kfunction: procedures;
            kdeclare: while not (tok in [teol, tcolon]) do next;
            kbeep: begin
               next; slen := 1; str[1] := chr(7); literal; rt(rprs)
            end;
            kcls: begin
               next; if ending then op1(xconw, -1) else clears;
               rt(rcls)
            end;
            kopen: opens;
            kclose: closes;
            kreset: begin next; rt(rclosa) end;
            kget: getput(false);
            kput: getput(true);
            kseek: seeks;
            kfield: fielded;
            klock, kunlock: locked;
            kwidth: widths;
            kname: renames;
            kkill: named(rkill);
            kmkdir: named(rmkdir);
            krmdir: named(rrmdir);
            kchdir: named(rchdir);
            kfiles: begin
               next; if ending then nostring else filename; rt(rfiles)
            end;
            kwrite: written;
            kdata: datas;
            kdef: deffn;
            kerase: erases;
            kinput: inputs(false);
            kline: lines;
            klocate: locates;
            kscreen: screens;
            kcolor: colours;
            kpalette: palettes;
            kcircle: circles;
            kpaint: paints;
            kplay: begin next; valued(tystr); mine; op1(xconw, 1); rt(rmusic) end;
            ksound: begin next; integral; comma; valued(tysng); op1(xconw, 0); rt(rmusic) end;
            kdraw: begin next; valued(tystr); mine; gflags := 0; graph(14, 0) end;
            kview: views(false);
            kwindow: views(true);
            kpset: plot(64);
            kpreset: plot(32);
            kmids: midset;
            koption: options;
            kread: begin next; values(false) end;
            krestore: restores;
            ksleep: begin
               next; if ending then error(5); integral; rt(rsleep)
            end;
            kconst: consts;
            kswap: swaps;
            krandom: randomize;
            kdefint: defs(tyint);
            kdeflng: defs(tylng);
            kdefsng: defs(tysng);
            kdefdbl: defs(tydbl);
            kdefstr: defs(tystr)
         end
      else error(6)
      end;
      if tok = tcolon then next
      else if tok = teol then more := false
      else if not free then begin
         if tok <> kelse then error(9);          { it is for a line's IF }
         more := false;
         if nest = 0 then error(25);
         if bkind[nest] <> bline then error(25)
      end
   end
end;

{<line}
procedure compileline;
var c: char;
begin
   next;
   if tok in [tint, treal] then begin   { its number }
      labelled; next
   end;
   if tok = tname then if tsuf = ' ' then begin
      c := look;
      if c = ':' then begin labelled; lp := lp + 1; next end
   end;
   statements;
   if tok <> teol then error(9)
end;
{line>}

{ pass 1: only SUB, FUNCTION, and the DEFINTs that say what types they have }
procedure prescan;
var i: integer; yes: boolean; c: char;
begin
   yes := false; c := ' '; i := 1;
   while (i < llen) and (c = ' ') do begin c := line[i]; i := i + 1 end;
   if c in ['S', 's', 'F', 'f', '0' .. '9'] then yes := true;
   while not yes and (i < llen) do begin
      if line[i] in ['F', 'f'] then
         if (line[i - 1] in ['E', 'e']) and (i > 2) then yes := line[i - 2] in ['D', 'd'];
      i := i + 1
   end;
   for i := 3 to llen - 2 do            { ERROR: perhaps ON ERROR }
      if line[i] in ['R', 'r'] then if line[i - 1] in ['R', 'r'] then
         if (line[i + 1] in ['O', 'o']) and (line[i - 2] in ['E', 'e']) and
            (line[i + 2] in ['R', 'r']) then traps := true;
   if yes then begin
      next; if tok in [tint, treal] then next;
      if tok in [ksub, kfunction] then procedures
      else
         while tok <> teol do
            if tok = kdefint then defs(tyint)
            else if tok = kdeflng then defs(tylng)
            else if tok = kdefsng then defs(tysng)
            else if tok = kdefdbl then defs(tydbl)
            else if tok = kdefstr then defs(tystr)
            else if tok = kdata then tok := teol
            else next
   end
end;

{ ------------------------------------------------------------ the start }

{ the reserved words, in the order of their tokens, with a blank behind each }
procedure tables;
type run = packed array [1..60] of char;
var c: char; k, t: token; at: integer;
   procedure words(r: run);
   var i: integer;
   begin
      for i := 1 to 60 do
         if at < 99 then
            if r[i] <> ' ' then begin kw[t][at] := r[i]; at := at + 1 end
            else begin
               while at <= kwlen do begin kw[t][at] := ' '; at := at + 1 end;
               if t < kxor then begin t := succ(t); at := 1 end else at := 99
            end
   end;
begin
   t := kabs; at := 1;
   words('ABS AND AS ASC ATN BEEP CALL CASE CDBL CHR$ CINT CIRCLE CLNG');
   words(' CLS COLOR CONST COS CSNG CHDIR CLOSE CVD CVI CVL CVS DATA D');
   words('ATE$ DECLARE DEF DEFINT DEFSNG DEFDBL DEFLNG DEFSTR DIM DO D');
   words('OUBLE DRAW ELSE ELSEIF END ENDIF EQV ERASE ERL ERR ERROR EXI');
   words('T EXP EOF FIX FOR FUNCTION FIELD FILEATTR FILES FREEFILE GO ');
   words('GOSUB GET GOTO HEX$ IF IMP INKEY$ INPUT INPUT$ INSTR INT INT');
   words('EGER IS KILL LBOUND LCASE$ LEFT$ LEN LET LINE LOCATE LOG LON');
   words('G LOOP LSET LOC LOCK LOF LPRINT LTRIM$ MID$ MOD MKDIR MKD$ M');
   words('KI$ MKL$ MKS$ NEXT NOT NAME OCT$ ON OPTION OPEN OR PAINT PAL');
   words('ETTE PLAY PMAP POINT PRESET PRINT PSET PUT RANDOMIZE READ RE');
   words('DIM REM RESTORE RESUME RETURN RIGHT$ RND RSET RTRIM$ RESET R');
   words('MDIR SCREEN SELECT SEEK SGN SHARED SIN SINGLE SLEEP SOUND SP');
   words('ACE$ SPC SQR STATIC STEP STOP STR$ STRING STRING$ SUB SWAP S');
   words('YSTEM TAB TAN THEN TIME$ TIMER TO TYPE UBOUND UCASE$ UNTIL U');
   words('NLOCK USING VAL VIEW WEND WHILE WIDTH WINDOW WRITE XOR      ');
   for c := 'A' to 'Z' do begin first[c] := tother; deft[c] := tysng end;
   for k := kxor downto kabs do first[kw[k][1]] := k
end;

{ no names yet, and no statements }
procedure clear;
var i: integer; c: char;
begin
   npool := 0; nsym := 0; nlab := 0; nglob := 0; nest := 0; errors := 0;
   base := 0; nbound := 0; arrays := false; nears := 0; lineno := 0;
   for i := 0 to hashmax do heads[i] := 0;
   for c := 'A' to 'Z' do deft[c] := tysng;
   pass := 1; traps := false; nproc := 0; cur := 0; curk := 0; pnest := 0; infn := false; auto := false; cres := 0;
   emode := normal; intype := 0; frec := 0; nact := 0; ntmp := 0; park := 0; litout := false; scall := 0;
   resg[tyint] := 0; resg[tylng] := 0; resg[tysng] := 0; resg[tydbl] := 0;
   resg[tystr] := 0
end;

{ what a character is }
procedure characters;
var i: integer; c: char;
begin
   blanks := '         '; big := '214748364'; minint := -intmax - 1;
   for i := 0 to 255 do begin
      capital[chr(i)] := chr(i); inword[chr(i)] := false; sign[chr(i)] := tother
   end;
   sign['?'] := kprint; sign[':'] := tcolon; sign[','] := tcomma; sign[';'] := tsemi;
   sign['('] := tlpar; sign['['] := tlpar; sign[')'] := trpar; sign[']'] := trpar;
   sign['+'] := tplus; sign['-'] := tminus; sign['*'] := tstar; sign['/'] := tslash;
   sign['\'] := tback; sign['^'] := tpower; sign['#'] := thash;
   sign['='] := teq; sign['<'] := tlt; sign['>'] := tgt;
   for c := '0' to '9' do inword[c] := true;
   inword['.'] := true;
   for c := 'A' to 'Z' do begin
      inword[c] := true; capital[chr(ord(c) + 32)] := c
   end;
end;

{ after an error: the statement that was left }
procedure recover;
var i: integer;
begin
   for i := nest downto 1 do            { an error in a line's IF }
      if bkind[i] = bline then nest := i - 1;
   emode := normal; seek := false; naming := false; nact := 0;
   if intype > 0 then begin             { and one before its END TYPE }
      i := intype; intype := 0;
      while tok <> teol do
         if tok = kend then begin next; if tok = ktype then i := 0 end else next;
      intype := i
   end
end;

{<main}
begin
   tables; characters; clear;
   ended := false; joined := 0; naming := false; seek := false; swide := 0; stat := 1;
   reset(src); rewrite(obj); rewrite(sub);
   emit(codes); lnobj := 1; lnsub := 0;
   op1(yproc, 0); emit(0); op1(yline, 1); rt(rinit);
90:
   recover;
   readline;
   if not ended then begin
      if pass = 1 then prescan else compileline;
      goto 90
   end;
   if pass = 1 then begin
      pass := 2; reset(src); lineno := 0; joined := 0; ended := false;
      for c := 'A' to 'Z' do deft[c] := tysng;
      goto 90
   end;
   if cur > 0 then begin tell(49, pfrom); finish end;
   if intype > 0 then tell(53, lineno);
   lineno := lineno + 1;
   while nest > 0 do unended;
   for i := 1 to nsym do
      if ssort[i] = slabel then if sline[i] <> 0 then tell(15, sline[i]);
   stm(0, 0); rt(rdone); op1(yendp, 6); emit(yend); write(sub, chr(yend));
   if errors > 0 then begin
      writeln(output, 'bc: ', errors: 1, ' error(s)');
      rewrite(obj); rewrite(sub);
      halt(8)
   end
end.
{main>}
