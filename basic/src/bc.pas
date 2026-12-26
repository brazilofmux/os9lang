program bc(output, src, obj);

{ bc -- a BASIC compiler for NitrOS-9 on a 6309, in ISO 7185 Pascal, compiled
  by p7 for the CoCo and by Free Pascal for other machines.

     bc prog.bas prog.p

  The language is QBasic 1.1's (docs/design.md). The code is text, P-code for
  the assembler; engine/pcode.txt lists the instructions.

  Integers here have 16 bits on the CoCo, so nothing may count on more. The code of a
  statement depends only on the table of names, so that lines can later be compiled as
  they are typed.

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
   boundmax = 200;      { bounds of arrays, parameters of functions }
   dimmax = 8;          { indexes of an array }
   nestmax = 24;        { statements in statements }
   litmax = 420;        { characters of a line's numbers }
   kwlen = 9;
   intmax = 32767;      { (Free Pascal's own maxint is larger) }
   tab = 9;             { a character }

type
   token = (tname, tint, treal, tstr, teol, tcolon, tcomma, tsemi, tlpar, trpar,
            tplus, tminus, tstar, tslash, tback, tpower, teq, tne, tlt, tle, tgt,
            tge, thash, tother,
            { reserved words, in the order of kw }
            kabs, kand, kas, kasc, katn, kbeep, kcall, kcase, kcdbl, kchrs,
            kcint, kclng, kcls, kconst, kcos, kcsng, kdata, kdates, kdef, kdefint, kdefsng,
            kdefdbl, kdeflng, kdefstr, kdim, kdo, kdouble, kelse, kelseif,
            kend, kendif, keqv, kerase, kexit, kexp, kfix, kfor, kgo, kgosub,
            kgoto, khexs, kif, kimp, kinkeys, kinput, kinputs, kinstr, kint,
            kinteger, kis, klbound, klcases, klefts, klen, klet, kline,
            klocate, klog, klong, kloop, kltrims, kmids, kmod, knext, knot,
            kocts, kon, koption, kor, kprint, krandom, kread, kredim, krem,
            krestore, kreturn, krights, krnd, krtrims, kselect, ksgn, kshared,
            ksin, ksingle, ksleep, kspaces, kspc, ksqr, kstep, kstop, kstrs,
            kstring, kstrings, kswap, ksystem, ktab, ktan, kthen, ktimes,
            ktimer, kto, kubound, kucases, kuntil, kval, kwend, kwhile, kxor);
   typ = (tyint, tylng, tysng, tydbl, tystr);
   { sfixed: a CONST that the program works out as it runs }
   sort = (svar, sconst, sfixed, slabel, sarray, sfunc);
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
   { where a value goes: a variable's G, or its address is on the stack }
   spot = record g: integer; ty: typ; onstack: boolean end;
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
   tokat: integer;              { where it begins }
   stat: integer;               { and where its statement does }
   swide: integer;              { is that one wide? 0: not looked at yet, 1, 2: yes }
   seek: boolean;               { entry makes none }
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
                                        { An array: 0 if its size is known,
                                          and 1 if only the program knows it }
   sn: packed array [1..symmax] of char;{ an array's number of indexes, 0 if not
                                          known yet; a function's of parameters.
                                          Its bounds are after low[sb], high[sb];
                                          a parameter's G and type }
   sb: array [1..symmax] of integer;
   low, high: array [1..boundmax] of integer;
   nbound: integer;
   slink: array [1..symmax] of integer;
   heads: array [0..hashmax] of integer;
   nsym: integer;

   nlab, nglob: integer;        { the last L and G given out }
   base: integer;               { OPTION BASE }
   arrays: boolean;             { is there an array? Then it is too late for that }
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
   42: write(output, 'array not defined')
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
   suffix; tok := tname; i := nlen; if tsuf = '$' then i := i + 1;
   if (i <= kwlen) and ((tsuf = ' ') or (tsuf = '$')) then begin
      for i := 1 to kwlen do if i <= nlen then w[i] := name[i] else w[i] := ' ';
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

procedure next;
var c: char; on: boolean;
   procedure one(t: token);
   begin tok := t; lp := lp + 1 end;
begin
   on := lp <= llen; tokat := lp;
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
         if (like = slabel) or (sty[k] = t) or bare and sbare[k] then begin
            i := 1; hit := true;
            while hit and (i <= nlen) do
               if pool[sat[k] + i] = name[i] then i := i + 1 else hit := false
         end;
      if not hit then k := slink[k]
   end;
   if (k = 0) and not seek then begin
      if (nsym = symmax) or (npool + nlen > poolmax) then error(12);
      nsym := nsym + 1; k := nsym;
      sat[k] := npool; slong[k] := nlen;
      for i := 1 to nlen do pool[npool + i] := name[i];
      npool := npool + nlen;
      sty[k] := t; sbare[k] := false; slink[k] := heads[h]; heads[h] := k;
      if like = sarray then arrays := true;
      ssort[k] := like; sval[k] := 0; sline[k] := 0; sn[k] := chr(0);
      if like = slabel then begin
         nlab := nlab + 1; sval[k] := nlab; sline[k] := lineno
      end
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

{ the bytes of a t }
function sizeof(t: typ): integer;
begin
   if t = tyint then sizeof := 2 else if t = tydbl then sizeof := 8
   else sizeof := 4
end;

{ storage for a t }
function newvar(t: typ): integer;
var n: integer;
begin
   n := sizeof(t);
   nglob := nglob + 1; writeln(obj, ' bss G', nglob: 1, ',', n: 1);
   newvar := nglob
end;

{ the variable or constant just named; a variable gets its place }
function variable: integer;
var k: integer;
begin
   k := entry(svar, typeof);
   if (ssort[k] = svar) and (sval[k] = 0) then sval[k] := newvar(sty[k]);
   variable := k
end;

{ a label, a name or a number, that code goes to: its L }
function target: integer;
begin
   if not (tok in [tint, treal, tname]) then error(16);
   target := sval[entry(slabel, tyint)]; next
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

procedure rtg(m: word9; g: integer);     { with the address of g }
begin opg('lag      ', g); rt(m) end;

procedure opl(m: word9; l: integer);
begin op(m); writeln(obj, ' L', l: 1) end;

procedure place(l: integer);
begin writeln(obj, 'L', l: 1, ':') end;

{ a literal: the string just read }
procedure literal;
var i: integer;
begin
   write(obj, ' lits');
   for i := 1 to slen do begin
      if i = 1 then write(obj, ' ') else write(obj, ',');
      write(obj, ord(str[i]): 1)
   end;
   writeln(obj)
end;

{ the same for strings; and for SINGLEs. A comparison leaves two integers, to be
  compared so }
procedure strop(t: token);
begin
   if t = tplus then rt('scat     ')
   else begin
      if not (t in [teq, tne, tlt, tle, tgt, tge]) then error(8);
      rt('scmp     '); op1('con      ', 0)
   end
end;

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

{ LONG's, DOUBLE's }
procedure lop(t: token);
begin
   case t of
      tplus: rt('ladd     ');
      tminus: rt('lsub     ');
      tstar: rt('lmul     ');
      tback: rt('ldiv     ');
      kmod: rt('lmod     ');
      kand: rt('land     ');
      kor: rt('lor      ');
      kxor: rt('lxor     ');
      keqv: rt('leqv     ');
      kimp: rt('limp     ');
      teq, tne, tlt, tle, tgt, tge: begin
         rt('lcmp     '); op1('con      ', 0)
      end
   end
end;

procedure dop(t: token);
begin
   case t of
      tplus: rt('dadd     ');
      tminus: rt('dsub     ');
      tstar: rt('dmul     ');
      tslash: rt('ddiv     ');
      teq, tne, tlt, tle, tgt, tge: begin
         rt('dcmp     '); op1('con      ', 0)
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

{ SINGLEs have 32 bits on the stack, and QBasic's 64. That is enough for what becomes
  a SINGLE, but not if a DOUBLE comes of it. So in a statement that has a LONG or a
  DOUBLE in it all of this is done with DOUBLEs. A number that a comparison comes
  before does not count, if a SINGLE can hold it.

  This looks through the statement; then the token that we have is read again }
function wider: boolean;
var at, k: integer; was: token; t: typ; on: boolean;
begin
   if swide = 0 then begin
      swide := 1; at := tokat; seek := true; lp := stat; next; was := teol; on := true;
      while on do begin
         if (tok in [teol, tcolon, kdata]) or (swide = 2) then on := false
         else begin
            if tok = treal then begin
               if (tty = tydbl) or (tty = tylng) and ((tlen > 7) or
                  not (was in [teq, tne, tlt, tle, tgt, tge])) then swide := 2
            end
            else if tok in [kval, kcdbl, kclng, kdouble, klong] then swide := 2
            else if tok = tname then begin
               t := typeof;
               if isfn then k := entry(sfunc, t)
               else if nextpar then k := entry(sarray, t)
               else k := entry(svar, t);
               if k <> 0 then t := sty[k];
               if (t = tylng) or (t = tydbl) then swide := 2
            end;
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
   if x.pend = kval then rt('dval     ')
   else if x.pend <> teol then operator(x.pend);
   x.pend := teol
end;

{ a constant as a t, which can hold it }
procedure loadas(var x: item; t: typ);
var i: integer;
begin
   if t = tyint then op1('con      ', x.v)
   else begin
      if t = tylng then op('conl     ')
      else if t = tysng then op('conf     ')
      else if x.ty = tysng then op('conds    ')
      else op('cond     ');
      write(obj, ' ');
      if x.ty = tyint then write(obj, x.v: 1)
      else begin
         if x.minus then write(obj, '-');
         for i := x.at + 1 to x.at + x.len do write(obj, lits[i])
      end;
      writeln(obj)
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
            if t = tylng then rt('i2l      ')
            else if t = tysng then op0('i2f      ')
            else rt('i2d      ');
         tylng:
            if t = tyint then rt('l2i      ')
            else if t = tysng then rt('l2f      ')
            else rt('l2d      ');
         tysng:
            if t = tyint then op0('f2i      ')
            else if t = tylng then rt('f2l      ')
            else rt('f2d      ');
         tydbl:
            if t = tyint then rt('d2i      ')
            else if t = tylng then rt('d2l      ')
            else rt('d2f      ')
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
      rt('val      '); x.pend := teol; x.ty := tysng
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

{ a variable's value, by its G; and what is on the stack stored there }
procedure fetch(g: integer; t: typ);
begin
   case t of
      tyint: opg('ldg      ', g);
      tylng: begin writeln(obj, ' ldg G', g: 1, '+2'); opg('ldg      ', g) end;
      tysng: opg('ldsg     ', g);
      tydbl: rtg('ldd      ', g);
      tystr: opg('lag      ', g)
   end
end;

procedure put(g: integer; t: typ);
begin
   case t of
      tyint: opg('stg      ', g);
      tylng: begin opg('stg      ', g); writeln(obj, ' stg G', g: 1, '+2') end;
      tysng: opg('stsg     ', g);
      tydbl: rtg('stdt     ', g);
      tystr: begin opg('lag      ', g); op0('swp      '); rt('sasg     ') end
   end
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

{ x, whose value is under one of type t, becomes one }
procedure under(var x: item; t: typ);
var s: typ;
begin
   s := form(x);
   if s <> t then
      if t = tysng then op0('i2f2     ')
      else if (t = tylng) and (s = tyint) then rt('i2lu     ')
      else if t = tylng then begin
         rt('sav4     '); change(s, t); rt('rst4     ')
      end
      else begin rt('sav10    '); change(s, t); rt('rst10    ') end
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
            fop(t); op0('fneg     '); t := teol
         end
         else if (t = tminus) and (r = tydbl) then begin
            dop(t); rt('dneg     '); t := teol
         end
         else if not (t in [tplus, tstar, kand, kor, kxor, keqv]) then
            if r = tyint then op0('swp      ')
            else if r = tylng then rt('lswp     ')
            else rt('dswp     ')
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
procedure realarg(var x: item; m, d: word9);
begin
   argument(x);
   if x.ty = tystr then error(8);
   if x.wide or (x.ty = tylng) or (x.ty = tydbl) then begin
      widen(x); rt(d)
   end
   else if wider then begin widen(x); rt(d) end
   else begin convert(x, tysng); rt(m) end
end;

procedure sngarg(var x: item; m: word9);
begin argument(x); convert(x, tysng); rt(m) end;

{ a function of strings, or that makes one: what follows its name }
procedure strfunc(t: token; var x: item);
var y: item;
   { from a string, by routine m }
   procedure onstr(m: word9; u: typ);
   begin open; valued(tystr); close; rt(m); x.ty := u end;
begin
   x.con := false; x.pend := teol; x.ty := tystr;
   case t of
      klen: onstr('len      ', tyint);
      kasc: onstr('asc      ', tyint);
      kval: begin
         open; valued(tystr); close; x.pend := kval; x.ty := tydbl
      end;
      kucases: onstr('ucase    ', tystr);
      klcases: onstr('lcase    ', tystr);
      kltrims: onstr('ltrim    ', tystr);
      krtrims: onstr('rtrim    ', tystr);
      kchrs: begin open; integral; close; rt('chr      ') end;
      kspaces: begin open; integral; close; rt('space    ') end;
      kinputs: begin open; integral; close; rt('inch     ') end;
      khexs, kocts: begin
         argument(y);
         if y.ty = tyint then begin
            load(y); if t = khexs then rt('hex      ') else rt('oct      ')
         end
         else begin
            convert(y, tylng);
            if t = khexs then rt('hexl     ') else rt('octl     ')
         end
      end;
      kstrs: begin
         argument(y); if exact(y) then y.ty := tysng;
         narrow(y);
         case y.ty of
            tyint: rt('stri     ');
            tylng: rt('strl     ');
            tysng: rt('strf     ');
            tydbl: rt('strd     ');
            tystr: error(8)
         end
      end;
      kstrings: begin
         open; integral; comma; expr(y); settle(y);
         if y.ty = tystr then rt('strna    ')
         else begin toint(y); rt('strng    ') end;
         close
      end;
      klefts, krights: begin
         open; valued(tystr); comma; integral; close;
         if t = klefts then rt('left     ') else rt('right    ')
      end;
      kmids: begin
         open; valued(tystr); comma; integral;
         if tok = tcomma then begin next; integral; rt('mid      ') end
         else rt('mid2     ');
         close
      end;
      kinstr: begin
         open; expr(y); settle(y);
         if y.ty = tystr then begin op1('con      ', 1); op0('swp      ') end
         else begin toint(y); comma; valued(tystr) end;
         comma; valued(tystr); close; rt('instr    '); x.ty := tyint
      end;
      kinkeys: rt('inkey    ');
      kdates: rt('date     ');
      ktimes: rt('time     ')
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

{ the place of an array whose bounds are known }
procedure room(k: integer);
var i, n: integer;
begin
   n := sizeof(sty[k]);
   for i := sb[k] + 1 to sb[k] + ord(sn[k]) do begin
      if (low[i] < 0) and (high[i] >= intmax + low[i]) then error(40);
      n := times(n, high[i] - low[i] + 1)
   end;
   writeln(obj, ' bss G', sval[k]: 1, ',', n: 1)
end;

{ indexes, from the "(" on: the element's address. An array that was not in a DIM
  has indexes to 10 }
procedure element(k: integer);
var n, step: integer; more, fresh: boolean;
begin
   fresh := sval[k] = 0;
   if fresh then begin
      nglob := nglob + 1; sval[k] := nglob; sb[k] := nbound; sline[k] := 0
   end;
   next; n := 0; step := sizeof(sty[k]); more := true;
   while more do begin
      n := n + 1;
      if fresh then begin
         if n > dimmax then error(39);
         newbound(base, 10); sn[k] := chr(n)
      end
      else if n > ord(sn[k]) then error(39);
      integral;
      if sline[k] = 0 then begin
         write(obj, ' idx ', low[sb[k] + n]: 1, ',', high[sb[k] + n]: 1);
         writeln(obj, ',', step: 1);
         if n > 1 then op0('addp     ');
         step := times(step, high[sb[k] + n] - low[sb[k] + n] + 1)
      end;
      more := tok = tcomma; if more then next
   end;
   close; if n <> ord(sn[k]) then error(39);
   if fresh then room(k);
   if sline[k] = 0 then opg('adp      ', sval[k])
   else begin opg('lag      ', sval[k]); rt('aix      ') end
end;

{ LBOUND(a), LBOUND(a, n), UBOUND the same }
procedure bounds(upper: boolean; var x: item);
var k: integer; y: item;
begin
   open; if tok <> tname then error(27);
   k := entry(sarray, typeof); if sval[k] = 0 then error(42);
   next; if tok = tlpar then begin next; close end;
   y.con := true; y.ty := tyint; y.v := 1; y.pend := teol; y.wide := false;
   if sline[k] <> 0 then opg('lag      ', sval[k]);
   if tok = tcomma then begin next; expr(y); settle(y) end;
   close; x.ty := tyint;
   if sline[k] = 0 then begin
      if not y.con or (y.ty <> tyint) then error(5);
      if (y.v < 1) or (y.v > ord(sn[k])) then error(39);
      if upper then x.v := high[sb[k] + y.v] else x.v := low[sb[k] + y.v]
   end
   else begin
      x.con := false; toint(y); op1('con      ', ord(upper)); rt('bound    ')
   end
end;

{ FNx(...): the arguments go to the parameters when all have been worked out, as one
  may use the function too. The page we are in may go, and literals with it }
procedure called(k: integer; var x: item);
var n: integer;
   function kind(n: integer): typ;
   var t: typ;
   begin
      t := tyint; while ord(t) < high[sb[k] + n] do t := succ(t); kind := t
   end;
begin
   if sval[k] = 0 then error(41);
   x.con := false; x.pend := teol; x.ty := sty[k]; n := 0;
   if ord(sn[k]) > 0 then begin
      open;
      for n := 1 to ord(sn[k]) do begin
         if n > 1 then comma;
         valued(kind(n))
      end;
      close;
      for n := ord(sn[k]) downto 1 do
         put(low[sb[k] + n], kind(n))
   end;
   rt('fixs     '); opl('gosub    ', sval[k]); fetch(sline[k], sty[k]);
   if sty[k] = tystr then begin          { a copy: another call would change it }
      op0('lits     '); rt('scat     ')
   end
end;

procedure func(var x: item);
var t: token;
begin
   if consting then error(31);
   t := tok; next;
   case t of
      ksin: realarg(x, 'sin      ', 'dsin     ');
      kcos: realarg(x, 'cos      ', 'dcos     ');
      ktan: realarg(x, 'tan      ', 'dtan     ');
      katn: realarg(x, 'atn      ', 'datn     ');
      kexp: realarg(x, 'exp      ', 'dexp     ');
      klog: realarg(x, 'log      ', 'dlog     ');
      ksqr: realarg(x, 'sqr      ', 'dsqr     ');
      kcsng: sngarg(x, 'csng     ');
      kcint: begin argument(x); toint(x) end;
      kclng: begin argument(x); convert(x, tylng) end;
      kcdbl: begin argument(x); convert(x, tydbl) end;
      kint, kfix, kabs: begin
         argument(x); load(x);
         if x.ty = tystr then error(8);
         case form(x) of
            tyint: if t = kabs then op0('abs      ');
            tylng: if t = kabs then rt('labs     ');
            tysng:
               if t = kabs then rt('absf     ')
               else if t = kint then rt('int      ')
               else rt('fix      ');
            tydbl:
               if t = kabs then rt('dabs     ')
               else if t = kint then rt('dint     ')
               else rt('dfix     ')
         end
      end;
      ksgn: begin
         argument(x); load(x);
         case form(x) of
            tyint: rt('sgn      ');
            tylng: rt('lsgn     ');
            tysng: begin op0('ftst     '); rt('sgn      ') end;
            tydbl: rt('dsgn     ');
            tystr: error(8)
         end;
         x.ty := tyint; x.wide := false
      end;
      krnd:
         if tok = tlpar then sngarg(x, 'rndx     ')
         else begin x.con := false; x.ty := tysng; rt('rnd      ') end;
      ktimer: begin x.con := false; x.ty := tysng; rt('timer    ') end
   end
end;

procedure primary(var x: item);
var k, i: integer; t: token;
begin
   x.con := true; x.ty := tyint; x.v := 0; x.pend := teol; x.minus := false;
   x.wide := false;
   if tok = tint then begin x.v := tval; next end
   else if tok = treal then begin
      x.ty := tty; x.at := tat; x.len := tlen; next
   end
   else if tok = tstr then begin
      literal; x.con := false; x.ty := tystr; next
   end
   else if tok = tlpar then begin next; expr(x); close end
   else if (tok = tname) and nextpar and not isfn then begin
      if consting then error(31);
      k := entry(sarray, typeof); next; element(k); x.con := false; x.ty := sty[k];
      case x.ty of
         tyint: op1('ldo      ', 0);
         tylng: rt('ldl      ');
         tysng: op0('ldsi     ');
         tydbl: rt('ldd      ');
         tystr:
      end
   end
   else if (tok = tname) and isfn then begin
      k := entry(sfunc, typeof); next; called(k, x)
   end
   else if tok = tname then begin
      k := variable; if consting and (ssort[k] = svar) then error(31);
      next; x.ty := sty[k];
      if ssort[k] <> sconst then begin
         x.con := false; fetch(sval[k], x.ty)
      end
      else if x.ty = tyint then x.v := sval[k]
      else begin
         x.at := nlit; x.len := abs(sline[k]); x.minus := sline[k] < 0;
         for i := 1 to x.len do lit(pool[sval[k] + i])
      end
   end
   else if tok in [kabs, katn, kcdbl, kclng, kcint, kcos, kcsng, kexp, kfix, kint, klog, krnd,
                   ksgn, ksin, ksqr, ktan, ktimer] then func(x)
   else if tok in [kasc, kchrs, kdates, khexs, kinkeys, kinputs, kinstr, klcases,
                   klefts, klen, kltrims, kmids, kocts, krights, krtrims,
                   kspaces, kstrs, kstrings, ktimes, kucases, kval] then begin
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
         convert(y, tydbl); rt('dpow     '); x.wide := x.ty <> tydbl
      end
      else begin convert(y, tysng); rt('pow      ') end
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
            tyint: op0('neg      ');
            tylng: rt('lneg     ');
            tysng: op0('fneg     ');
            tydbl: rt('dneg     ')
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
   if (tok = knot) and (least <= 6) then begin
      next; level(6, x);
      if (x.pend <> teol) and (x.pend <> kval) then x.pend := opposite(x.pend)
      else begin
         numeric(x);
         if x.ty <> tyint then begin convert(x, tylng); rt('lnot     ') end
         else if x.con then x.v := -1 - x.v else op0('inv      ')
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
         tylng: op0('or       ');
         tysng: op0('ftst     ');
         tydbl: rt('dsgn     ')
      end;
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

{ what gets a value: its G, or its address on the stack. With always it is the
  address }
procedure goal(var p: spot; always: boolean);
var k: integer;
begin
   if tok <> tname then error(27);
   if nextpar then begin
      k := entry(sarray, typeof); next; element(k); p.onstack := true
   end
   else begin
      k := variable; next; if ssort[k] <> svar then error(29);
      p.g := sval[k]; p.onstack := always or (sty[k] = tystr);
      if p.onstack then opg('lag      ', p.g)
   end;
   p.ty := sty[k]
end;

{ to the address under it }
procedure store(t: typ);
begin
   case t of
      tyint: op1('sto      ', 0);
      tylng: rt('stl      ');
      tysng: op0('stsi     ');
      tydbl: rt('std      ');
      tystr: rt('sasg     ')
   end
end;

procedure assign;
var p: spot;
begin
   goal(p, false); equals; valued(p.ty);
   if not p.onstack then put(p.g, p.ty)
   else store(p.ty)
end;

procedure printed;
var x: item; more, tab: boolean;
begin
   next; more := false;
   if tok = thash then error(5);
   while not ending do begin
      if tok = tcomma then begin rt('prz      '); more := true; next end
      else if tok = tsemi then begin more := true; next end
      else begin
         more := false;
         begin
            if (tok = ktab) or (tok = kspc) then begin
               tab := tok = ktab; next; argument(x); toint(x);
               if tab then rt('tab      ') else rt('spc      ');
               more := true
            end
            else begin
               expr(x); if exact(x) then x.ty := tysng;
               narrow(x);
               case x.ty of
                  tyint: rt('pri      ');
                  tylng: rt('prl      ');
                  tysng: rt('prf      ');
                  tydbl: rt('prd      ');
                  tystr: rt('prs      ')
               end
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

{ past(variable, limit, step)? }
procedure passed(v, l, s: integer; t: typ);
begin
   fetch(v, t); fetch(l, t); fetch(s, t);
   if t = tyint then op0('past     ')
   else if t = tylng then rt('lpast    ') else rt('dpast    ')
end;

{ An INTEGER's step is a constant, bconst, or it is kept: bstep. Others' is
  kept always }
procedure fors;
var k, s: integer; x: item; stepped: boolean; t: typ;
begin
   next;
   if tok <> tname then error(27);
   k := variable; next;
   if ssort[k] <> svar then error(29);
   t := sty[k]; if t = tystr then error(8);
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
   if t = tysng then begin
      write(obj, ' pastf G', bvar[nest]: 1, ',G', blim[nest]: 1);
      writeln(obj, ',G', s: 1); op1('con      ', 0); op0('eq       ')
   end
   else if stepped then begin
      passed(bvar[nest], blim[nest], s, t); op1('con      ', 0); op0('eq       ')
   end
   else begin
      opg('ldg      ', bvar[nest]); opg('ldg      ', blim[nest]);
      if s >= 0 then op0('le       ') else op0('ge       ')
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
      else if bty[nest] = tydbl then begin
         opg('lag      ', bvar[nest]); opg('lag      ', blim[nest]);
         rtg('dnxt     ', bstep[nest]); opl('jf       ', btop[nest])
      end
      else begin
         fetch(bvar[nest], bty[nest]);
         if bstep[nest] = 0 then op1('adi      ', bconst[nest])
         else begin fetch(bstep[nest], bty[nest]); numop(tplus, bty[nest]) end;
         put(bvar[nest], bty[nest]);
         if bstep[nest] <> 0 then
            passed(bvar[nest], blim[nest], bstep[nest], bty[nest])
         else begin
            opg('ldg      ', bvar[nest]); opg('ldg      ', blim[nest]);
            if bconst[nest] >= 0 then op0('gt       ')
            else op0('lt       ')
         end;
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
   next; enter(bselect); expr(x); narrow(x);
   bty[nest] := x.ty; bvar[nest] := newvar(x.ty); put(bvar[nest], x.ty);
   bexit[nest] := newlabel; bconst[nest] := 0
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

{ DIM and REDIM. Bounds that are constants make an array whose place is known, but
  for REDIM }
procedure dims(again: boolean);
var t: typ; k, n, m, i, l: integer; bare, fixed, isarray: boolean; kept: names;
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
   next; if tok = kshared then next;
   repeat
      if tok = tcomma then next;
      if tok <> tname then error(27);
      t := typeof; bare := false; fixed := false; m := 0;
      kept := name; n := nlen; next;            { the type's word comes in name }
      isarray := tok = tlpar;
      if again and not isarray then error(37);
      if isarray then begin
         fixed := known and not again;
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
               else begin op1('con      ', base); op0('swp      ') end
            end
         until tok <> tcomma;
         close
      end;
      if tok = kas then begin
         next;
         if not (tok in [kinteger, klong, ksingle, kdouble, kstring]) then error(5);
         if tsuf <> ' ' then error(6);
         if tok = kinteger then t := tyint
         else if tok = ksingle then t := tysng
         else if tok = kstring then t := tystr
         else if tok = klong then t := tylng
         else t := tydbl;
         bare := true; next; if tok = tstar then error(5)
      end;
      name := kept; nlen := n; if bare then tsuf := ' ' else tsuf := '?';
      if not isarray then begin
         k := entry(svar, t);
         if ssort[k] <> svar then error(28);
         if bare then sbare[k] := true;
         if sval[k] = 0 then sval[k] := newvar(t)
      end
      else begin
         k := entry(sarray, t);
         if sval[k] <> 0 then begin
            if not again then error(28);
            if (sline[k] = 0) or (ord(sn[k]) <> m) then error(28)
         end
         else begin
            if bare then sbare[k] := true;
            sn[k] := chr(m); sb[k] := nbound; nglob := nglob + 1; sval[k] := nglob;
            if fixed then begin
               sline[k] := 0; for i := 1 to m do newbound(lo[i], hi[i]); room(k)
            end
            else begin
               sline[k] := 1; writeln(obj, ' bss G', nglob: 1, ',', 6 + 6 * m: 1)
            end
         end;
         if not fixed then begin
            if again then begin opg('lag      ', sval[k]); rt('aeras    ') end;
            op1('con      ', m);
            if t = tystr then op1('con      ', minint + 4)
            else op1('con      ', sizeof(t));
            opg('lag      ', sval[k]); rt('adim     ')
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
      k := entry(svar, t);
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
var a, b: spot;
begin
   next; goal(a, true); comma; goal(b, true);
   if a.ty <> b.ty then error(8);
   if a.ty = tystr then rt('sswap    ')
   else begin op1('con      ', sizeof(a.ty)); rt('nswap    ') end
end;

{ -------------------------------------------------- DATA, READ, INPUT }

{ from here on, without code: what comes. The caller puts lp and nlit back }
{ the kinds of a list of variables, as a literal: $ for a string }
procedure kinds;
var l, n, depth, k: integer; t: typ;
   procedure back; begin lp := l; nlit := n end;
begin
   { lp is behind the token that we have, so that is done again by hand }
   l := lp; n := nlit; depth := 0; slen := 0;
   k := 0;
   repeat
      if (tok = tname) and (depth = 0) then begin
         if nextpar then k := entry(sarray, typeof) else k := entry(svar, typeof);
         t := sty[k];
         slen := slen + 1; if t = tystr then str[slen] := '$' else str[slen] := '#'
      end;
      if tok = tlpar then depth := depth + 1
      else if tok = trpar then depth := depth - 1;
      if not (tok in [teol, tcolon]) then next
   until tok in [teol, tcolon, kelse];
   k := slen; back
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
            if input then rt('inn      ') else rt('rdn      ');
            rt('dnum     '); change(tydbl, p.ty); store(p.ty)
         end;
         tyint: if input then rt('ini      ') else rt('rdi      ');
         tysng: if input then rt('inf      ') else rt('rdf      ');
         tystr: if input then rt('ins      ') else rt('rds      ')
      end;
      more := tok = tcomma; if more then next
   end
end;

{ INPUT ; "prompt" ; a, b }
procedure inputs(whole: boolean);
var mark: boolean; p: spot; t: token; l, n: integer; nm: names; nl: integer;
    sf: char;
begin
   next; mark := not whole;
   if tok = thash then error(5);
   if tok = tsemi then next;
   if tok = tstr then begin
      literal; next;
      if (tok <> tsemi) and (tok <> tcomma) then error(6);
      if tok = tcomma then mark := false;
      next
   end
   else op0('lits     ');
   if tok <> tname then error(27);
   if whole then begin
      goal(p, true); if p.ty <> tystr then error(8);
      rt('inln     ')
   end
   else begin
      t := tok; nm := name; nl := nlen; sf := tsuf; kinds; literal;
      tok := t; name := nm; nlen := nl; tsuf := sf;
      op1('con      ', ord(mark)); rt('input    '); values(true)
   end
end;

{ LINE INPUT }
procedure lines;
begin
   next; if tok <> kinput then error(5);
   inputs(true)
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
      write(obj, ' dat');
      if quoted then write(obj, ' 34');     { the quote: READ takes it for no number }
      for i := 1 to n do begin
         if (i = 1) and not quoted then write(obj, ' ') else write(obj, ',');
         write(obj, ord(str[i]): 1)
      end;
      writeln(obj)
   end;
   next
end;

procedure restores;
begin
   next;
   if ending then writeln(obj, ' restore') else opl('restore  ', target)
end;

{ MID$(s, from, n) = t }
procedure midset;
var p: spot;
begin
   next; open; goal(p, true); if p.ty <> tystr then error(8);
   comma; integral;
   if tok = tcomma then begin next; integral end
   else op1('con      ', intmax);
   close; equals; valued(tystr); rt('mids     ')
end;

{ DEF FNx(a, b) = expression }
procedure deffn;
const parmax = 8;
var k, over, n, i, g, nl: integer; t: typ; more: boolean; nm: names;
    who, was: array [1..parmax] of integer;
    types: array [1..parmax] of typ;
    bares: array [1..parmax] of boolean;
begin
   next; if tok <> tname then error(5);
   if not isfn then error(5);
   t := typeof; k := entry(sfunc, t);
   if sval[k] <> 0 then error(28);
   g := newvar(t); sb[k] := nbound; n := 0; next;
   if tok = tlpar then begin
      more := true;
      while more do begin
         next; if tok <> tname then error(27);
         if n = parmax then error(39);
         t := typeof; i := entry(svar, t); next;
         if tok = kas then begin
            next; if tok = kinteger then t := tyint
            else if tok = ksingle then t := tysng
            else if tok = kstring then t := tystr
            else if tok = klong then t := tylng
            else if tok = kdouble then t := tydbl
            else error(5);
            next
         end;
         n := n + 1; who[n] := i; types[n] := t; more := tok = tcomma;
         newbound(newvar(t), ord(t))
      end;
      close
   end;
   if tok <> teq then error(5);          { a DEF FN of several lines }
   { in the expression a parameter's name is the parameter }
   for i := 1 to n do begin
      was[i] := sval[who[i]]; sval[who[i]] := low[sb[k] + i];
      bares[i] := sbare[who[i]]; t := sty[who[i]];
      if t <> types[i] then begin            { AS }
         sty[who[i]] := types[i]; types[i] := t; sbare[who[i]] := true
      end
   end;
   over := newlabel; opl('jmp      ', over); nl := newlabel; place(nl);
   next; valued(sty[k]); put(g, sty[k]); op0('retsub   '); place(over);
   for n := n downto 1 do begin
      i := who[n]; sval[i] := was[n]; sty[i] := types[n]; sbare[i] := bares[n]
   end;
   sn[k] := chr(nbound - sb[k]); sval[k] := nl; sline[k] := g
end;

procedure options;
begin
   next; if tok <> tname then error(6);
   if (name[1] <> 'B') or (nlen <> 4) then error(6);
   next; if tok <> tint then error(6);
   if arrays then error(28);
   if tval > 1 then error(6);
   base := tval; next
end;

procedure erases;
var k, i, n: integer;
begin
   repeat
      next; if tok <> tname then error(27);
      k := entry(sarray, typeof); if sval[k] = 0 then error(42);
      opg('lag      ', sval[k]);
      if sline[k] <> 0 then rt('aeras    ')
      else begin
         n := sizeof(sty[k]);
         for i := sb[k] + 1 to sb[k] + ord(sn[k]) do
            n := times(n, high[i] - low[i] + 1);
         op1('con      ', n); op1('con      ', ord(sty[k] = tystr));
         rt('aclr     ')
      end;
      next
   until tok <> tcomma
end;

procedure locates;
begin
   next;
   if tok = tcomma then op1('con      ', 0) else integral;
   if tok = tcomma then begin next; integral end
   else op1('con      ', 1);
   if tok = tcomma then error(5);
   rt('locat    ')
end;

procedure randomize;
var g: integer;
begin
   next;
   if ending then begin                 { it asks }
      writeln(obj, ' lits 82,97,110,100,111,109,45,110,117,109,98,101,114,32,115,101,',
              '101,100,32,40,45,51,50,55,54,56,32,116,111,32,51,50,55,54,55,41,63,32');
      g := newvar(tystr); opg('lag      ', g); rt('inln     ');
      opg('lag      ', g); rt('val      ')
   end
   else valued(tysng);
   rt('seed     ')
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
   k := entry(slabel, tyint);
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
      stat := tokat; swide := 0;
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
                      kdeflng, kdefdbl, kdefstr, krandom, kbeep, kcls,
                      kdata, kdef, kerase, kinput, kline, klocate, kmids, koption,
                      kread, kredim, krestore, ksleep] then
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
            kdim: dims(false);
            kredim: dims(true);
            kbeep: begin
               next; slen := 1; str[1] := chr(7); literal; rt('prs      ')
            end;
            kcls: begin
               next; if not ending then begin integral; op0('drop     ') end;
               rt('cls      ')
            end;
            kdata: datas;
            kdef: deffn;
            kerase: erases;
            kinput: inputs(false);
            kline: lines;
            klocate: locates;
            kmids: midset;
            koption: options;
            kread: begin next; values(false) end;
            krestore: restores;
            ksleep: begin
               next; if ending then error(5); integral; rt('sleep    ')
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
   kw[kas] := 'AS       ';   kw[kasc] := 'ASC      ';
   kw[katn] := 'ATN      ';   kw[kbeep] := 'BEEP     ';
   kw[kcdbl] := 'CDBL     ';   kw[kclng] := 'CLNG     ';
   kw[kcall] := 'CALL     ';   kw[kcase] := 'CASE     ';
   kw[kchrs] := 'CHR$     ';   kw[kcint] := 'CINT     ';
   kw[kcls] := 'CLS      ';   kw[kconst] := 'CONST    ';
   kw[kcos] := 'COS      ';   kw[kcsng] := 'CSNG     ';
   kw[kdata] := 'DATA     ';   kw[kdates] := 'DATE$    ';
   kw[kdef] := 'DEF      ';   kw[kdefint] := 'DEFINT   ';
   kw[kdefsng] := 'DEFSNG   ';   kw[kdefdbl] := 'DEFDBL   ';
   kw[kdeflng] := 'DEFLNG   ';   kw[kdefstr] := 'DEFSTR   ';
   kw[kdim] := 'DIM      ';   kw[kdo] := 'DO       ';
   kw[kdouble] := 'DOUBLE   ';   kw[kelse] := 'ELSE     ';
   kw[kelseif] := 'ELSEIF   ';   kw[kend] := 'END      ';
   kw[kendif] := 'ENDIF    ';   kw[keqv] := 'EQV      ';
   kw[kerase] := 'ERASE    ';   kw[kexit] := 'EXIT     ';
   kw[kexp] := 'EXP      ';   kw[kfix] := 'FIX      ';
   kw[kfor] := 'FOR      ';   kw[kgo] := 'GO       ';
   kw[kgosub] := 'GOSUB    ';   kw[kgoto] := 'GOTO     ';
   kw[khexs] := 'HEX$     ';   kw[kif] := 'IF       ';
   kw[kimp] := 'IMP      ';   kw[kinkeys] := 'INKEY$   ';
   kw[kinput] := 'INPUT    ';   kw[kinputs] := 'INPUT$   ';
   kw[kinstr] := 'INSTR    ';   kw[kint] := 'INT      ';
   kw[kinteger] := 'INTEGER  ';   kw[kis] := 'IS       ';
   kw[klbound] := 'LBOUND   ';   kw[klcases] := 'LCASE$   ';
   kw[klefts] := 'LEFT$    ';   kw[klen] := 'LEN      ';
   kw[klet] := 'LET      ';   kw[kline] := 'LINE     ';
   kw[klocate] := 'LOCATE   ';   kw[klog] := 'LOG      ';
   kw[klong] := 'LONG     ';   kw[kloop] := 'LOOP     ';
   kw[kltrims] := 'LTRIM$   ';   kw[kmids] := 'MID$     ';
   kw[kmod] := 'MOD      ';   kw[knext] := 'NEXT     ';
   kw[knot] := 'NOT      ';   kw[kocts] := 'OCT$     ';
   kw[kon] := 'ON       ';   kw[koption] := 'OPTION   ';
   kw[kor] := 'OR       ';   kw[kprint] := 'PRINT    ';
   kw[krandom] := 'RANDOMIZE';   kw[kread] := 'READ     ';
   kw[kredim] := 'REDIM    ';   kw[krem] := 'REM      ';
   kw[krestore] := 'RESTORE  ';   kw[kreturn] := 'RETURN   ';
   kw[krights] := 'RIGHT$   ';   kw[krnd] := 'RND      ';
   kw[krtrims] := 'RTRIM$   ';   kw[kselect] := 'SELECT   ';
   kw[ksgn] := 'SGN      ';   kw[kshared] := 'SHARED   ';
   kw[ksin] := 'SIN      ';   kw[ksingle] := 'SINGLE   ';
   kw[ksleep] := 'SLEEP    ';   kw[kspaces] := 'SPACE$   ';
   kw[kspc] := 'SPC      ';   kw[ksqr] := 'SQR      ';
   kw[kstep] := 'STEP     ';   kw[kstop] := 'STOP     ';
   kw[kstrs] := 'STR$     ';   kw[kstring] := 'STRING   ';
   kw[kstrings] := 'STRING$  ';   kw[kswap] := 'SWAP     ';
   kw[ksystem] := 'SYSTEM   ';   kw[ktab] := 'TAB      ';
   kw[ktan] := 'TAN      ';   kw[kthen] := 'THEN     ';
   kw[ktimes] := 'TIME$    ';   kw[ktimer] := 'TIMER    ';
   kw[kto] := 'TO       ';   kw[kubound] := 'UBOUND   ';
   kw[kucases] := 'UCASE$   ';   kw[kuntil] := 'UNTIL    ';
   kw[kval] := 'VAL      ';   kw[kwend] := 'WEND     ';
   kw[kwhile] := 'WHILE    ';   kw[kxor] := 'XOR      ';
   for c := 'A' to 'Z' do begin first[c] := tother; deft[c] := tysng end;
   for k := kxor downto kabs do first[kw[k][1]] := k
end;

begin
   tables; big := '214748364';
   npool := 0; nsym := 0; nlab := 0; nglob := 0; nest := 0; errors := 0;
   base := 0; nbound := 0; arrays := false;
   lineno := 0; ended := false; seek := false; swide := 0; stat := 1; minint := -intmax - 1;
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
