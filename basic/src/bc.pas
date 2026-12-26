program bc(output, src, obj);

{ bc -- a BASIC compiler for NitrOS-9 on a 6309, in ISO 7185 Pascal, compiled
  by p7 for the CoCo and by Free Pascal for other machines.

     bc prog.bas prog.p

  The language is QBasic 1.1's (docs/design.md). The code is text, P-code for
  the assembler; engine/pcode.txt lists the instructions.

  Integers here have 16 bits on the CoCo, so nothing may count on more. The code of a statement depends only on the
  table of names, so that lines can later be compiled as they are typed.

  An error skips the rest of its line, by a goto to label 90. }

var
   src, obj: text;

procedure compiler;

label
   90;

const
   linemax = 255;       { characters in a line, as in QBasic }
   strmax = 255;
   namemax = 40;        { characters in a name }
   poolmax = 4000;      { characters of all names }
   symmax = 400;        { names, and numbers of lines }
   hashmax = 63;
   nestmax = 24;        { statements in statements }
   litmax = 300;        { characters of a line's numbers }
   kwlen = 9;
   intmax = 32767;      { (Free Pascal's own maxint is larger) }
   tab = 9;             { a character }

type
   token = (tname, tint, treal, tstr, teol, tcolon, tcomma, tsemi, tlpar, trpar,
            tplus, tminus, tstar, tslash, tback, tpower, teq, tne, tlt, tle, tgt,
            tge, thash, tother,
            { reserved words, in the order of kw }
            kabs, kand, kas, katn, kcall, kcase, kcint, kconst, kcos, kcsng,
            kdefint, kdefsng, kdefdbl, kdeflng, kdefstr, kdim, kdo, kdouble,
            kelse, kelseif, kend, kendif, keqv, kexit, kexp, kfix, kfor, kgo,
            kgosub, kgoto, kif, kimp, kint, kinteger, kis, klet, klog, klong,
            kloop, kmod, knext, knot, kon, kor, kprint, krandom, krem, kreturn,
            krnd, kselect, ksgn, ksin, ksingle, kspc, ksqr, kstep, kstop,
            kstring, kswap, ksystem, ktab, ktan, kthen, ktimer, kto, kuntil,
            kwend, kwhile, kxor);
   typ = (tyint, tylng, tysng, tydbl, tystr);
   { sfixed: a CONST that the program works out as it runs }
   sort = (svar, sconst, sfixed, slabel);
   word9 = packed array [1..kwlen] of char;
   names = packed array [1..namemax] of char;
   { an expression: a constant not loaded yet, or code that leaves its value.
     A comparison is not made until its value is needed: a jump may take it.
     An INTEGER constant is v, others are text, in lits, with a sign }
   item = record
             con: boolean;
             ty: typ;
             pend: token;       { the comparison, or teol }
             v: integer;
             at, len: integer;
             minus: boolean
          end;
   block = (bif, belse, bfor, bdo, bwhile, bselect, bline);

var
   line: packed array [1..linemax] of char;
   llen, lp: integer;           { its length, the next character }
   lineno: integer;             { from 1 }
   told: boolean;               { the code knows this line }
   ended: boolean;              { no more lines }
   errors: integer;
   minint: integer;             { -32768 }

   tok: token;
   tval: integer;               { an integer's value }
   tty: typ;                    { a treal's type }
   consting: boolean;           { no variables or functions here }
   lits: packed array [1..litmax] of char;      { the line's numbers, as text }
   nlit, tat, tlen: integer;    { its end; where a treal is, and its length }
   tsuf: char;                  { a name's or number's suffix, or a blank }
   name: names;
   nlen: integer;
   str: packed array [1..strmax] of char;
   slen: integer;

   big: packed array [1..9] of char;    { of 2147483647 }
   kw: array [kabs..kxor] of word9;
   first: array [char] of token;        { the first word with that letter }
   deft: array ['A'..'Z'] of typ;

   pool: packed array [1..poolmax] of char;
   npool: integer;
   sat, slong: array [1..symmax] of integer;    { the name }
   ssort: array [1..symmax] of sort;
   sty: array [1..symmax] of typ;
   sbare: array [1..symmax] of boolean; { without a suffix the name means this one:
                                          a constant, or DIM ... AS }
   sval: array [1..symmax] of integer;  { a variable's G, a constant's value, a
                                          label's L }
   sline: array [1..symmax] of integer; { a label: 0 if it has been seen, else the
                                          first line that goes there. A constant
                                          that is no INTEGER: its text's length,
                                          below 0 for a minus; sval is its place
                                          in pool }
   slink: array [1..symmax] of integer;
   heads: array [0..hashmax] of integer;
   nsym: integer;

   nlab, nglob: integer;        { the last L and G given out }
   nest: integer;               { the statements that we are in }
   bkind: array [1..nestmax] of block;
   btop, bexit: array [1..nestmax] of integer;  { labels; 0: not needed yet }
   bvar, blim, bstep, bconst: array [1..nestmax] of integer;
   bty: array [1..nestmax] of typ;      { FOR's and SELECT's }
   bfrom: array [1..nestmax] of integer;        { the line it began in }
   i: integer;
   c: char;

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
   36: write(output, 'overflow')
   end
end;

procedure tell(n, l: integer);
begin
   write(output, 'bc: line ', l: 1, ': '); message(n); writeln(output);
   errors := errors + 1
end;

procedure error(n: integer);
begin tell(n, lineno); goto 90 end;

{ ------------------------------------------------------------- lines, tokens }

procedure readline;
var c: char;
begin
   llen := 0; lp := 1;
   if eof(src) then ended := true
   else begin
      lineno := lineno + 1; told := false; nlit := 0; consting := false;
      while not eoln(src) do begin
         read(src, c);
         if llen < linemax then begin
            llen := llen + 1; line[llen] := c
         end
         else if c <> ' ' then ended := true    { for a moment: too long }
      end;
      readln(src);
      if ended then begin
         ended := false; llen := 0; tell(1, lineno)
      end
   end
end;

function letter(c: char): boolean;
begin letter := (c >= 'A') and (c <= 'Z') end;

function digit(c: char): boolean;
begin digit := (c >= '0') and (c <= '9') end;

{ the next character, a blank at the line's end, letters as capitals }
function look: char;
var c: char;
begin
   if lp > llen then look := ' '
   else begin
      c := line[lp];
      if (c >= 'a') and (c <= 'z') then c := chr(ord(c) - 32);
      look := c
   end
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
   nlen := 0; c := look;
   while letter(c) or digit(c) or (c = '.') do begin
      if nlen = namemax then error(3);
      nlen := nlen + 1; name[nlen] := c; lp := lp + 1; c := look
   end;
   suffix; tok := tname;
   if (nlen <= kwlen) and (tsuf = ' ') then begin
      for i := 1 to kwlen do if i <= nlen then w[i] := name[i] else w[i] := ' ';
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
      if tok = krem then tok := teol
   end
end;

{ &H and &O: 16 bits, or too large for now }
procedure based;
var base, d, n: integer; c: char; on: boolean;
begin
   lp := lp + 1; base := 8; tok := tint; tval := 0; n := 0;
   if look = 'H' then begin base := 16; lp := lp + 1 end
   else if look = 'O' then lp := lp + 1;
   on := true;
   while on do begin
      c := look; d := 99;
      if digit(c) then d := ord(c) - ord('0')
      else if letter(c) then d := ord(c) - ord('A') + 10;
      if d >= base then on := false
      else begin
         n := n + 1; lp := lp + 1;
         { the top bits must be 0 before the others move up }
         if base = 16 then begin
            if (tval < 0) or (tval > 4095) then error(5);
            if tval > 2047 then tval := tval - 4096
         end
         else begin
            if (tval < 0) or (tval > 8191) then error(5);
            if tval > 4095 then tval := tval - 8192
         end;
         tval := tval * base + d
      end
   end;
   if n = 0 then error(6);
   suffix; if (tsuf <> ' ') and (tsuf <> '%') then error(5)
end;

{ a character of a number that is no INTEGER }
procedure lit(c: char);
begin
   if nlit = litmax then error(4);
   nlit := nlit + 1; lits[nlit] := c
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
      plain := false;
      if tsuf = '!' then tty := tysng
      else if tsuf = '#' then tty := tydbl
      else if tsuf = '&' then tty := tylng
      else error(6)
   end;
   if not plain then tok := treal;
   if tok = tint then nlit := tat else tlen := nlit - tat
end;

procedure next;
var c: char; on: boolean;
   procedure one(t: token);
   begin tok := t; lp := lp + 1 end;
begin
   on := lp <= llen;
   while on do
      if (line[lp] = ' ') or (ord(line[lp]) = tab) then begin
         lp := lp + 1; on := lp <= llen
      end
      else on := false;
   if lp > llen then tok := teol
   else begin
      c := look;
      if letter(c) then word
      else if digit(c) or (c = '.') then number
      else if c = '"' then begin
         lp := lp + 1; slen := 0; on := true;
         while on do
            if lp > llen then on := false       { QBasic closes it itself }
            else if line[lp] = '"' then begin on := false; lp := lp + 1 end
            else begin
               slen := slen + 1; str[slen] := line[lp]; lp := lp + 1
            end;
         tok := tstr
      end
      else if c = '''' then tok := teol
      else if c = '?' then one(kprint)
      else if c = '&' then based
      else if c = ':' then one(tcolon)
      else if c = ',' then one(tcomma)
      else if c = ';' then one(tsemi)
      else if (c = '(') or (c = '[') then one(tlpar)
      else if (c = ')') or (c = ']') then one(trpar)
      else if c = '+' then one(tplus)
      else if c = '-' then one(tminus)
      else if c = '*' then one(tstar)
      else if c = '/' then one(tslash)
      else if c = '\' then one(tback)
      else if c = '^' then one(tpower)
      else if c = '#' then one(thash)
      else if c = '=' then begin
         one(teq);
         if look = '<' then one(tle) else if look = '>' then one(tge)
      end
      else if c = '<' then begin
         one(tlt);
         if look = '=' then one(tle) else if look = '>' then one(tne)
      end
      else if c = '>' then begin
         one(tgt);
         if look = '=' then one(tge) else if look = '<' then one(tne)
      end
      else error(6)
   end
end;

{ -------------------------------------------------------------- names }

{ the entry for the name just read, of this sort and type; made if there is
  none. Variables and constants of one name and type are one entry, a label
  is another }
function entry(lab: boolean; t: typ): integer;
var h, i, k: integer; hit, bare: boolean;
begin
   h := nlen; bare := tsuf = ' ';
   for i := 1 to nlen do h := (h * 7 + ord(name[i])) mod (hashmax + 1);
   k := heads[h]; hit := false;
   while (k <> 0) and not hit do begin
      if (slong[k] = nlen) and ((ssort[k] = slabel) = lab) then
         if lab or (sty[k] = t) or bare and sbare[k] then begin
            i := 1; hit := true;
            while hit and (i <= nlen) do
               if pool[sat[k] + i] = name[i] then i := i + 1 else hit := false
         end;
      if not hit then k := slink[k]
   end;
   if k = 0 then begin
      if (nsym = symmax) or (npool + nlen > poolmax) then error(12);
      nsym := nsym + 1; k := nsym;
      sat[k] := npool; slong[k] := nlen;
      for i := 1 to nlen do pool[npool + i] := name[i];
      npool := npool + nlen;
      sty[k] := t; sbare[k] := false; slink[k] := heads[h]; heads[h] := k;
      if lab then begin
         ssort[k] := slabel; nlab := nlab + 1; sval[k] := nlab;
         sline[k] := lineno
      end
      else begin ssort[k] := svar; sval[k] := 0 end
   end;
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

{ storage for a t }
function newvar(t: typ): integer;
var n: integer;
begin
   if t = tyint then n := 2 else n := 4;
   nglob := nglob + 1; writeln(obj, ' bss G', nglob: 1, ',', n: 1);
   newvar := nglob
end;

{ the variable or constant just named; a variable gets its place }
function variable: integer;
var k: integer;
begin
   k := entry(false, typeof);
   if (ssort[k] = svar) and not (sty[k] in [tyint, tysng]) then error(5);
   if (ssort[k] = svar) and (sval[k] = 0) then sval[k] := newvar(sty[k]);
   variable := k
end;

{ a label, a name or a number, that code goes to: its L }
function target: integer;
begin
   if not (tok in [tint, treal, tname]) then error(16);
   target := sval[entry(true, tyint)]; next
end;

{ --------------------------------------------------------------- code }

procedure op(m: word9);
var i: integer;
begin
   write(obj, ' '); i := 1;
   while i <= kwlen do
      if m[i] = ' ' then i := kwlen + 1
      else begin write(obj, m[i]); i := i + 1 end
end;

procedure op0(m: word9);
begin op(m); writeln(obj) end;

{ a run-time routine }
procedure rt(m: word9);
begin write(obj, ' rt'); op0(m) end;

procedure op1(m: word9; v: integer);
begin op(m); writeln(obj, ' ', v: 1) end;

procedure opg(m: word9; g: integer);
begin op(m); writeln(obj, ' G', g: 1) end;

procedure opl(m: word9; l: integer);
begin op(m); writeln(obj, ' L', l: 1) end;

procedure place(l: integer);
begin writeln(obj, 'L', l: 1, ':') end;

{ the same for SINGLEs; a comparison leaves two integers, to be compared so }
procedure fop(t: token);
begin
   case t of
      tplus: op0('fadd     ');
      tminus: op0('fsub     ');
      tstar: op0('fmul     ');
      tslash: op0('fdiv     ');
      teq, tne, tlt, tle, tgt, tge: begin
         op0('fcmp     '); op1('con      ', 0)
      end
   end
end;

procedure operator(t: token);
begin
   case t of
      tplus: op0('add      ');
      tminus: op0('sub      ');
      tstar: op0('mul      ');
      tback: op0('div      ');
      kmod: op0('mod      ');
      teq: op0('eq       ');
      tne: op0('ne       ');
      tlt: op0('lt       ');
      tle: op0('le       ');
      tgt: op0('gt       ');
      tge: op0('ge       ');
      kand: op0('and      ');
      kor: op0('or       ');
      kxor: op0('xor      ');
      keqv: op0('eqv      ');
      kimp: op0('imp      ')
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

{ x's value is on the stack, unless it is a constant }
procedure settle(var x: item);
begin
   if x.pend <> teol then begin operator(x.pend); x.pend := teol end
end;

{ a constant as a SINGLE }
procedure loadsng(var x: item);
var i: integer;
begin
   write(obj, ' conf ');
   if x.ty = tyint then write(obj, x.v: 1)
   else begin
      if x.minus then write(obj, '-');
      for i := x.at + 1 to x.at + x.len do write(obj, lits[i])
   end;
   writeln(obj); x.con := false; x.ty := tysng
end;

procedure load(var x: item);
begin
   settle(x);
   if x.con then
      if x.ty = tyint then begin op1('con      ', x.v); x.con := false end
      else if x.ty = tysng then loadsng(x)
      else error(5)
end;

{ x's code, or its constant, becomes a SINGLE; one stored at once may be a LONG
  or a DOUBLE before that }
procedure tosng(var x: item; stored: boolean);
begin
   settle(x);
   if x.ty = tystr then error(8);
   if x.con then begin
      if (x.ty > tyint) and (x.ty <> tysng) and not stored then error(5);
      loadsng(x)
   end
   else if x.ty = tyint then begin op0('i2f      '); x.ty := tysng end
end;

procedure toint(var x: item);
begin
   load(x);
   if x.ty = tystr then error(8);
   if x.ty = tysng then begin op0('f2i      '); x.ty := tyint end
end;

{ a variable's value, by its G; and what is on the stack stored there }
procedure fetch(g: integer; t: typ);
begin if t = tyint then opg('ldg      ', g) else opg('ldsg     ', g) end;

procedure put(g: integer; t: typ);
begin if t = tyint then opg('stg      ', g) else opg('stsg     ', g) end;

procedure convert(var x: item; t: typ);
begin
   if x.ty = tystr then error(8);
   if t = tyint then toint(x) else tosng(x, true)
end;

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

{ x op y; if only y has code, x is loaded over it }
procedure binary(t: token; var x, y: item);
var comparing, sng: boolean;
begin
   comparing := t in [teq, tne, tlt, tle, tgt, tge];
   if (x.ty = tystr) or (y.ty = tystr) then error(8);
   sng := (x.ty <> tyint) or (y.ty <> tyint) or (t = tslash);
   if sng then begin
      if not (t in [tplus, tminus, tstar, tslash]) and not comparing then
         error(5);                      { a LONG's }
      if comparing and (x.ty = tysng) and exact(y) then y.ty := tysng;
      if comparing and (y.ty = tysng) and exact(x) then x.ty := tysng
   end;
   if x.con and y.con then begin
      if sng then begin tosng(x, false); tosng(y, false); fop(t) end
      else if not fold(t, x, y.v) then begin load(x); load(y); operator(t) end;
      if comparing and not x.con then begin x.pend := t; x.ty := tyint end
   end
   else begin
      if x.con then begin
         if sng then begin tosng(y, false); tosng(x, false) end
         else load(x);
         if comparing then begin           { turned round }
            if t = tlt then t := tgt
            else if t = tgt then t := tlt
            else if t = tle then t := tge
            else if t = tge then t := tle
         end
         else if sng and (t = tminus) then begin        { -(y - x) }
            fop(t); op0('fneg     '); t := teol
         end
         else if not (t in [tplus, tstar, kand, kor, kxor, keqv]) then
            op0('swp      ')
      end
      else if sng then begin
         if (x.ty = tyint) and not y.con then begin
            tosng(y, false); op0('i2f2     '); x.ty := tysng
         end
         else begin
            tosng(x, false); tosng(y, false)
         end
      end
      else load(y);
      if comparing then begin
         if sng then fop(t);
         x.pend := t; x.ty := tyint
      end
      else if sng then begin if t <> teol then fop(t) end
      else operator(t)
   end
end;

{ x is a number, and what comes next may be more code }
procedure numeric(var x: item);
begin settle(x); if x.ty = tystr then error(8) end;

{ (expression) }
procedure argument(var x: item);
begin
   if tok <> tlpar then error(37);
   next; expr(x); settle(x);
   if tok <> trpar then error(10);
   next
end;

procedure sngarg(var x: item; m: word9);
begin argument(x); tosng(x, false); rt(m) end;

procedure func(var x: item);
var t: token;
begin
   if consting then error(31);
   t := tok; next;
   case t of
      ksin: sngarg(x, 'sin      ');
      kcos: sngarg(x, 'cos      ');
      ktan: sngarg(x, 'tan      ');
      katn: sngarg(x, 'atn      ');
      kexp: sngarg(x, 'exp      ');
      klog: sngarg(x, 'log      ');
      ksqr: sngarg(x, 'sqr      ');
      kcsng: sngarg(x, 'csng     ');
      kcint: begin argument(x); toint(x) end;
      kint, kfix, kabs: begin
         argument(x); load(x);
         if x.ty = tystr then error(8);
         if x.ty = tyint then begin
            if t = kabs then op0('abs      ')
         end
         else if t = kabs then rt('absf     ')
         else if t = kint then rt('int      ')
         else rt('fix      ')
      end;
      ksgn: begin
         argument(x); load(x);
         if x.ty = tystr then error(8);
         if x.ty = tysng then op0('ftst     ');
         rt('sgn      '); x.ty := tyint
      end;
      krnd:
         if tok = tlpar then sngarg(x, 'rndx     ')
         else begin x.con := false; x.ty := tysng; rt('rnd      ') end;
      ktimer: begin x.con := false; x.ty := tysng; rt('timer    ') end
   end
end;

procedure primary(var x: item);
var k, i: integer;
begin
   x.con := true; x.ty := tyint; x.v := 0; x.pend := teol; x.minus := false;
   if tok = tint then begin x.v := tval; next end
   else if tok = treal then begin
      x.ty := tty; x.at := tat; x.len := tlen; next
   end
   else if tok = tstr then error(5)
   else if tok = tlpar then begin
      next; expr(x);
      if tok <> trpar then error(10);
      next
   end
   else if tok = tname then begin
      k := variable; if consting and (ssort[k] = svar) then error(31);
      next;
      if tok = tlpar then error(5);
      x.ty := sty[k];
      if ssort[k] <> sconst then begin
         x.con := false; fetch(sval[k], x.ty)
      end
      else if x.ty = tyint then x.v := sval[k]
      else begin
         x.at := nlit; x.len := abs(sline[k]); x.minus := sline[k] < 0;
         for i := 1 to x.len do lit(pool[sval[k] + i])
      end
   end
   else if tok in [kabs, katn, kcint, kcos, kcsng, kexp, kfix, kint, klog, krnd,
                   ksgn, ksin, ksqr, ktan, ktimer] then func(x)
   else error(38)
end;

procedure signed(var x: item); forward;

procedure powers(var x: item);
var y: item;
begin
   primary(x);
   while tok = tpower do begin
      next; tosng(x, false);
      if (tok = tminus) or (tok = tplus) then signed(y) else primary(y);
      tosng(y, false); rt('pow      ')
   end
end;

{ a sign binds less than ^ and more than * }
procedure signed;
var small: boolean;
begin
   if tok = tplus then begin next; signed(x) end
   else if tok = tminus then begin
      next; signed(x); settle(x);
      if x.ty = tystr then error(8);
      if x.con and (x.ty <> tyint) then begin
         x.minus := not x.minus;
         if x.minus and (x.ty = tylng) and (x.len = 5) then begin
            small := (lits[x.at + 1] = '3') and (lits[x.at + 2] = '2') and
                     (lits[x.at + 3] = '7') and (lits[x.at + 4] = '6') and
                     (lits[x.at + 5] = '8');
            if small then begin x.ty := tyint; x.v := minint end
         end
      end
      else if x.con and (x.v <> minint) then x.v := -x.v
      else begin
         load(x);
         if x.ty = tyint then op0('neg      ') else op0('fneg     ')
      end
   end
   else powers(x)
end;

procedure factors(var x: item);         { * and / }
var y: item; t: token;
begin
   signed(x);
   while (tok = tstar) or (tok = tslash) do begin
      t := tok; next; numeric(x);
      if (t = tslash) and x.con then tosng(x, false);
      signed(y); numeric(y); binary(t, x, y)
   end
end;

procedure quotients(var x: item);       { \ }
var y: item;
begin
   factors(x);
   while tok = tback do begin
      next; numeric(x); factors(y); numeric(y); binary(tback, x, y)
   end
end;

procedure remainders(var x: item);      { MOD }
var y: item;
begin
   quotients(x);
   while tok = kmod do begin
      next; numeric(x); quotients(y); numeric(y); binary(kmod, x, y)
   end
end;

procedure sums(var x: item);
var y: item; t: token;
begin
   remainders(x);
   while (tok = tplus) or (tok = tminus) do begin
      t := tok; next; numeric(x); remainders(y); numeric(y); binary(t, x, y)
   end
end;

procedure relation(var x: item);
var y: item; t: token;
begin
   sums(x);
   while tok in [teq, tne, tlt, tle, tgt, tge] do begin
      settle(x); t := tok; next; sums(y); settle(y); binary(t, x, y)
   end
end;

procedure nots(var x: item);
begin
   if tok = knot then begin
      next; nots(x);
      if x.pend <> teol then x.pend := opposite(x.pend)
      else begin
         numeric(x);
         if x.con then x.v := -1 - x.v else op0('inv      ')
      end
   end
   else relation(x)
end;

procedure ands(var x: item);
var y: item;
begin
   nots(x);
   while tok = kand do begin
      next; numeric(x); nots(y); numeric(y); binary(kand, x, y)
   end
end;

procedure ors(var x: item);
var y: item;
begin
   ands(x);
   while tok = kor do begin
      next; numeric(x); ands(y); numeric(y); binary(kor, x, y)
   end
end;

procedure xors(var x: item);
var y: item;
begin
   ors(x);
   while tok = kxor do begin
      next; numeric(x); ors(y); numeric(y); binary(kxor, x, y)
   end
end;

procedure eqvs(var x: item);
var y: item;
begin
   xors(x);
   while tok = keqv do begin
      next; numeric(x); xors(y); numeric(y); binary(keqv, x, y)
   end
end;

procedure expr;
var y: item;
begin
   eqvs(x);
   while tok = kimp do begin
      next; numeric(x); eqvs(y); numeric(y); binary(kimp, x, y)
   end
end;

{ an expression's code, as an INTEGER; and as a t }
procedure integral;
var x: item;
begin expr(x); toint(x) end;

procedure valued(t: typ);
var x: item;
begin expr(x); convert(x, t) end;

{ a condition, and a jump if it is false (or true) }
procedure condition(l: integer; iftrue: boolean);
var x: item;
begin
   expr(x);
   if x.pend = teol then begin
      numeric(x); load(x); if x.ty = tysng then op0('ftst     ');
      op1('con      ', 0); x.pend := tne
   end;
   if iftrue then x.pend := opposite(x.pend);
   settle(x); opl('jf       ', l)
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
   if nest = 0 then error(n);
   if bkind[nest] <> b then error(n)
end;

{ the statement nest was not ended }
procedure unended;
begin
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

procedure assign;
var k: integer;
begin
   if tok <> tname then error(27);
   k := variable; next;
   if tok = tlpar then error(5);
   if ssort[k] <> svar then error(29);
   equals; valued(sty[k]); put(sval[k], sty[k])
end;

procedure printed;
var x: item; i: integer; more, tab: boolean;
begin
   next; more := false;
   if tok = thash then error(5);
   while not ending do begin
      if tok = tcomma then begin rt('prz      '); more := true; next end
      else if tok = tsemi then begin more := true; next end
      else begin
         more := false;
         if tok = tstr then begin
            next;
            if slen > 0 then begin
               nglob := nglob + 1; writeln(obj, ' data G', nglob: 1);
               for i := 1 to slen do begin
                  if i mod 16 = 1 then write(obj, ' byte ')
                  else write(obj, ',');
                  write(obj, ord(str[i]): 1);
                  if (i mod 16 = 0) or (i = slen) then writeln(obj)
               end;
               opg('lag      ', nglob); op1('con      ', slen);
               rt('prs      ')
            end;
            if tok in [tplus, teq, tne, tlt, tle, tgt, tge] then error(5)
         end
         else begin
            if (tok = ktab) or (tok = kspc) then begin
               tab := tok = ktab; next; argument(x); toint(x);
               if tab then rt('tab      ') else rt('spc      ');
               more := true
            end
            else begin
               expr(x); if exact(x) then x.ty := tysng;
               load(x);
               if x.ty = tyint then rt('pri      ') else rt('prf      ')
            end
         end
      end
   end;
   if more then rt('pre      ') else rt('prnl     ')
end;

procedure jump(m: word9);
begin next; opl(m, target) end;

{ GO TO, GO SUB }
procedure go;
begin
   next;
   if tok = kto then jump('jmp      ')
   else begin
      if tok <> tname then error(34);
      if nlen <> 3 then error(34);
      if (name[1] <> 'S') or (name[2] <> 'U') or (name[3] <> 'B') then
         error(34);
      jump('gosub    ')
   end
end;

procedure returned;
begin
   next;
   if ending then op0('retsub   ')
   else begin op0('rdrop    '); opl('jmp      ', target) end
end;

procedure ongo;
var k, after, l: integer; sub: boolean;
begin
   next;
   if tok = tname then if nlen = 5 then
      if name[1] = 'E' then if name[2] = 'R' then error(5);
   integral; rt('onck     ');
   sub := tok = kgosub;
   if not sub and (tok <> kgoto) then error(34);
   k := 0; after := newlabel;
   { a target finds the number still on the stack: it is dropped there }
   repeat
      next; k := k + 1; l := newlabel;
      op1('pick     ', 0); op1('con      ', k); op0('eq       ');
      opl('jf       ', l); op0('drop     ');
      if sub then begin
         opl('gosub    ', target); opl('jmp      ', after)
      end
      else opl('jmp      ', target);
      place(l)
   until tok <> tcomma;
   op0('drop     '); place(after)
end;

{ IF c THEN or IF c GOTO: a line, or a block that ends at END IF }
procedure ifs;
var no, done: integer;
begin
   next; no := newlabel; condition(no, false);
   if tok = kgoto then begin
      enter(bline); jump('jmp      ')
   end
   else begin
      if tok <> kthen then error(17);
      next;
      if tok = teol then begin
         enter(bif); btop[nest] := no
      end
      else begin
         enter(bline);
         if tok in [tint, treal] then opl('jmp      ', target)
      end
   end;
   if bkind[nest] = bline then begin
      statements;
      if tok = kelse then begin
         done := newlabel; opl('jmp      ', done); place(no); no := done;
         next;
         if tok in [tint, treal] then opl('jmp      ', target);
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
   opl('jmp      ', bexit[nest]); place(btop[nest]);
   if tok = kelse then begin next; bkind[nest] := belse end
   else begin
      next; btop[nest] := newlabel; condition(btop[nest], false);
      if tok <> kthen then error(17);
      next
   end
end;

procedure endif;
begin
   if nest = 0 then error(25);
   if bkind[nest] = bif then place(btop[nest])
   else if bkind[nest] <> belse then error(25);
   if bexit[nest] <> 0 then place(bexit[nest]);
   nest := nest - 1; next
end;

{ An INTEGER's step is a constant, bconst, or it is kept: bstep. A SINGLE's is
  kept always }
procedure fors;
var k, s: integer; x: item; stepped: boolean; t: typ;
begin
   next;
   if tok <> tname then error(27);
   k := variable; next;
   if ssort[k] <> svar then error(29);
   t := sty[k]; equals; valued(t);
   if tok <> kto then error(18);
   next; valued(t);
   stepped := t = tysng; s := 1;
   if tok = kstep then begin
      next; expr(x); numeric(x);
      if x.con and (x.ty = tyint) and not stepped then s := x.v
      else begin convert(x, t); stepped := true; s := newvar(t); put(s, t) end
   end
   else if stepped then begin
      s := newvar(t); op1('conf     ', 1); put(s, t)
   end;
   enter(bfor);
   bvar[nest] := sval[k]; blim[nest] := newvar(t); bty[nest] := t;
   if stepped then begin bstep[nest] := s; bconst[nest] := 0 end
   else begin bstep[nest] := 0; bconst[nest] := s end;
   put(blim[nest], t); put(bvar[nest], t);
   btop[nest] := newlabel; bexit[nest] := newlabel;
   if t = tysng then begin
      write(obj, ' pastf G', bvar[nest]: 1, ',G', blim[nest]: 1);
      writeln(obj, ',G', s: 1); op1('con      ', 0); op0('eq       ')
   end
   else begin
      opg('ldg      ', bvar[nest]); opg('ldg      ', blim[nest]);
      if stepped then begin
         opg('ldg      ', s); op0('past     '); op1('con      ', 0);
         op0('eq       ')
      end
      else if s >= 0 then op0('le       ') else op0('ge       ')
   end;
   opl('jf       ', bexit[nest]); place(btop[nest])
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
      if bty[nest] = tysng then begin
         write(obj, ' nxtf G', bvar[nest]: 1, ',G', blim[nest]: 1);
         writeln(obj, ',G', bstep[nest]: 1, ',L', btop[nest]: 1)
      end
      else if (bstep[nest] = 0) and (bconst[nest] = 1) then
         writeln(obj, ' nxti G', bvar[nest]: 1, ',G', blim[nest]: 1, ',L',
                 btop[nest]: 1)
      else begin
         opg('ldg      ', bvar[nest]);
         if bstep[nest] = 0 then op1('adi      ', bconst[nest])
         else begin opg('ldg      ', bstep[nest]); op0('add      ') end;
         opg('stg      ', bvar[nest]);
         opg('ldg      ', bvar[nest]); opg('ldg      ', blim[nest]);
         if bstep[nest] <> 0 then begin
            opg('ldg      ', bstep[nest]); op0('past     ')
         end
         else if bconst[nest] >= 0 then op0('gt       ')
         else op0('lt       ');
         opl('jf       ', btop[nest])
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
   opl('jmp      ', btop[nest]); place(bexit[nest]); nest := nest - 1
end;

procedure dos;
begin
   next; enter(bdo); btop[nest] := newlabel; bexit[nest] := newlabel;
   place(btop[nest]);
   if tok = kwhile then begin next; condition(bexit[nest], false) end
   else if tok = kuntil then begin next; condition(bexit[nest], true) end
end;

procedure loops;
begin
   inside(bdo, 23); next;
   if tok = kwhile then begin next; condition(btop[nest], true) end
   else if tok = kuntil then begin next; condition(btop[nest], false) end
   else opl('jmp      ', btop[nest]);
   place(bexit[nest]); nest := nest - 1
end;

procedure exits;
var b: block; k: integer;
begin
   next; b := bdo;
   if tok = kfor then b := bfor
   else if tok = kwhile then b := bwhile
   else if tok <> kdo then error(5);
   next; k := nest;
   while k > 0 do
      if bkind[k] = b then begin
         opl('jmp      ', bexit[k]); k := -1
      end
      else k := k - 1;
   if k = 0 then error(30)
end;

{ SELECT CASE: the value is kept in a variable of its own. btop is the label of
  the next CASE }
procedure selects;
var x: item;
begin
   next; if tok <> kcase then error(6);
   next; enter(bselect); expr(x); load(x);
   if x.ty = tystr then error(5);
   bty[nest] := x.ty; bvar[nest] := newvar(x.ty); put(bvar[nest], x.ty);
   bexit[nest] := newlabel; bconst[nest] := 0
end;

procedure cases;
var yes, no, g: integer; t: token; more: boolean; ty: typ;
   procedure compare(t: token);
   begin
      if ty = tysng then fop(t);
      operator(t)
   end;
begin
   inside(bselect, 32); next; g := bvar[nest]; ty := bty[nest];
   if bconst[nest] <> 0 then opl('jmp      ', bexit[nest]);
   if btop[nest] <> 0 then place(btop[nest]);
   bconst[nest] := 1; btop[nest] := 0;
   if tok = kelse then next
   else begin
      yes := newlabel; no := newlabel; btop[nest] := no; more := true;
      while more do begin
         t := teq;
         if tok = kis then begin
            next; if not (tok in [teq, tne, tlt, tle, tgt, tge]) then error(6)
         end;
         if tok in [teq, tne, tlt, tle, tgt, tge] then begin t := tok; next end;
         fetch(g, ty); valued(ty);
         if tok = kto then begin
            next; compare(tge); fetch(g, ty); valued(ty); compare(tle);
            op0('and      ')
         end
         else compare(t);
         { a match goes to the statements, by way of the opposite }
         op1('con      ', 0); op0('eq       '); opl('jf       ', yes);
         more := tok = tcomma; if more then next
      end;
      opl('jmp      ', no); place(yes)
   end
end;

procedure endselect;
begin
   inside(bselect, 32); next;
   if btop[nest] <> 0 then place(btop[nest]);
   place(bexit[nest]); nest := nest - 1
end;

procedure ends;
begin
   next;
   if tok = kif then endif
   else if tok = kselect then endselect
   else begin
      if not ending then error(5);
      rt('done     ')
   end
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
      for c := a to b do deft[c] := t
   until tok <> tcomma
end;

{ DIM of variables that are no arrays }
procedure dims;
var t: typ; k, n: integer; bare: boolean; kept: names;
begin
   repeat
      next;
      if tok <> tname then error(27);
      t := typeof; bare := false;
      kept := name; n := nlen; next;            { the type's word comes in name }
      if tok = tlpar then error(5);
      if tok = kas then begin
         next;
         if not (tok in [kinteger, klong, ksingle, kdouble, kstring]) then error(5);
         if tsuf <> ' ' then error(6);
         if tok = kinteger then t := tyint
         else if tok = ksingle then t := tysng
         else error(5);
         bare := true; next
      end;
      if (t <> tyint) and (t <> tysng) then error(5);
      name := kept; nlen := n;
      k := entry(false, t);
      if ssort[k] = sconst then error(28);
      if bare then sbare[k] := true;
      if sval[k] = 0 then sval[k] := newvar(t)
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
      if x.ty = tystr then error(5);
      if bare then t := x.ty                    { the value's own }
      else if x.con and (x.ty <> t) then convert(x, t);
      if (t = tylng) or (t = tydbl) then if not (x.con and bare) then error(5);
      name := kept; nlen := n; tsuf := ' ';
      k := entry(false, t);
      if (ssort[k] <> svar) or (sval[k] <> 0) then error(28);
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
var a, b: integer;
begin
   next; if tok <> tname then error(27);
   a := variable; next;
   if tok <> tcomma then error(6);
   next; if tok <> tname then error(27);
   b := variable; next;
   if (ssort[a] <> svar) or (ssort[b] <> svar) then error(29);
   if sty[a] <> sty[b] then error(8);
   fetch(sval[a], sty[a]); fetch(sval[b], sty[a]);
   put(sval[a], sty[a]); put(sval[b], sty[a])
end;

procedure randomize;
begin
   next; if ending then error(5);
   valued(tysng); rt('seed     ')
end;

{ a line with its number not told yet }
procedure mark;
begin
   if not told then begin told := true; op1('line     ', lineno) end
end;

{ a label where it stands }
procedure labelled;
var k: integer;
begin
   k := entry(true, tyint);
   if sline[k] = 0 then error(14);
   sline[k] := 0; place(sval[k])
end;

{ statements up to the line's end or an ELSE }
procedure statements;
var more, free: boolean;      { free: no colon is wanted }
begin
   more := true;
   while more do begin
      free := false; if not ending then mark;
      if (tok = kelse) and (nest > 0) then begin
         if bkind[nest] = bif then begin otherwise; free := true end
      end
      else if ending then
      else if tok = tname then assign
      else if tok in [kprint, kif, kfor, knext, kgoto, kgosub, kreturn, klet,
                      kdo, kloop, kwhile, kwend] then
         case tok of
            kprint: printed;
            kif: ifs;
            kfor: fors;
            knext: nexts;
            kgoto: jump('jmp      ');
            kgosub: jump('gosub    ');
            kreturn: returned;
            klet: begin next; assign end;
            kdo: dos;
            kloop: loops;
            kwhile: whiles;
            kwend: wend
         end
      else if tok in [kelseif, kend, kendif, kexit, kselect, kcase, kgo, kon,
                      kstop, ksystem, kdim, kconst, kswap, kdefint, kdefsng,
                      kdeflng, kdefdbl, kdefstr, krandom] then
         case tok of
            kelseif: begin otherwise; free := true end;
            kend: ends;
            kendif: endif;
            kexit: exits;
            kselect: selects;
            kcase: cases;
            kgo: go;
            kon: ongo;
            kstop, ksystem: begin next; rt('done     ') end;
            kdim: dims;
            kconst: consts;
            kswap: swaps;
            krandom: randomize;
            kdefint: defs(tyint);
            kdeflng: defs(tylng);
            kdefsng: defs(tysng);
            kdefdbl: defs(tydbl);
            kdefstr: defs(tystr)
         end
      else error(6);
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

{ ------------------------------------------------------------ the start }

procedure tables;
var c: char; k: token;
begin
   kw[kabs] := 'ABS      ';   kw[kand] := 'AND      ';
   kw[kas] := 'AS       ';   kw[katn] := 'ATN      ';
   kw[kcall] := 'CALL     ';   kw[kcase] := 'CASE     ';
   kw[kcint] := 'CINT     ';   kw[kconst] := 'CONST    ';
   kw[kcos] := 'COS      ';   kw[kcsng] := 'CSNG     ';
   kw[kdefint] := 'DEFINT   ';   kw[kdefsng] := 'DEFSNG   ';
   kw[kdefdbl] := 'DEFDBL   ';   kw[kdeflng] := 'DEFLNG   ';
   kw[kdefstr] := 'DEFSTR   ';   kw[kdim] := 'DIM      ';
   kw[kdo] := 'DO       ';   kw[kdouble] := 'DOUBLE   ';
   kw[kelse] := 'ELSE     ';   kw[kelseif] := 'ELSEIF   ';
   kw[kend] := 'END      ';   kw[kendif] := 'ENDIF    ';
   kw[keqv] := 'EQV      ';   kw[kexit] := 'EXIT     ';
   kw[kexp] := 'EXP      ';   kw[kfix] := 'FIX      ';
   kw[kfor] := 'FOR      ';   kw[kgo] := 'GO       ';
   kw[kgosub] := 'GOSUB    ';   kw[kgoto] := 'GOTO     ';
   kw[kif] := 'IF       ';   kw[kimp] := 'IMP      ';
   kw[kint] := 'INT      ';   kw[kinteger] := 'INTEGER  ';
   kw[kis] := 'IS       ';   kw[klet] := 'LET      ';
   kw[klog] := 'LOG      ';   kw[klong] := 'LONG     ';
   kw[kloop] := 'LOOP     ';   kw[kmod] := 'MOD      ';
   kw[knext] := 'NEXT     ';   kw[knot] := 'NOT      ';
   kw[kon] := 'ON       ';   kw[kor] := 'OR       ';
   kw[kprint] := 'PRINT    ';   kw[krandom] := 'RANDOMIZE';
   kw[krem] := 'REM      ';   kw[kreturn] := 'RETURN   ';
   kw[krnd] := 'RND      ';   kw[kselect] := 'SELECT   ';
   kw[ksgn] := 'SGN      ';   kw[ksin] := 'SIN      ';
   kw[ksingle] := 'SINGLE   ';   kw[kspc] := 'SPC      ';
   kw[ksqr] := 'SQR      ';   kw[kstep] := 'STEP     ';
   kw[kstop] := 'STOP     ';   kw[kstring] := 'STRING   ';
   kw[kswap] := 'SWAP     ';   kw[ksystem] := 'SYSTEM   ';
   kw[ktab] := 'TAB      ';   kw[ktan] := 'TAN      ';
   kw[kthen] := 'THEN     ';   kw[ktimer] := 'TIMER    ';
   kw[kto] := 'TO       ';   kw[kuntil] := 'UNTIL    ';
   kw[kwend] := 'WEND     ';   kw[kwhile] := 'WHILE    ';
   kw[kxor] := 'XOR      ';
   for c := 'A' to 'Z' do begin first[c] := tother; deft[c] := tysng end;
   for k := kxor downto kabs do first[kw[k][1]] := k
end;

begin
   tables; big := '214748364';
   npool := 0; nsym := 0; nlab := 0; nglob := 0; nest := 0; errors := 0;
   lineno := 0; ended := false; minint := -intmax - 1;
   for i := 0 to hashmax do heads[i] := 0;
   reset(src); rewrite(obj);
   writeln(obj, '* bc: BASIC, P-code for the 6309');
   writeln(obj, ' proc P0,program'); writeln(obj, ' line 1');
   writeln(obj, ' rt init');
90:
   for i := nest downto 1 do            { an error in a line's IF }
      if bkind[i] = bline then nest := i - 1;
   readline;
   if not ended then begin compileline; goto 90 end;
   lineno := lineno + 1;
   while nest > 0 do unended;
   for i := 1 to nsym do
      if ssort[i] = slabel then if sline[i] <> 0 then tell(15, sline[i]);
   writeln(obj, ' rt done'); writeln(obj, ' endp 0');
   if errors > 0 then
      writeln(output, 'bc: ', errors: 1, ' error(s)');
   writeln(obj, '* bc: ', errors: 1, ' errors');
end;

begin compiler end.
