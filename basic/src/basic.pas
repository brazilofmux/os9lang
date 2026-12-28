{ What the compiler of basic has instead of bc's own parts; tools/parts.py puts it into
  bc.pas. bc reads a file and writes P-code for the assembler. Here lines are in a store, in
  blocks of memory of their own, and each is compiled when it is typed, and assembled at
  once; RUN joins them. design.md, "Typing programs in", has the rules by which a line's
  code stays good while others change.

  A line's number is kept less 32768, as they go up to 65529: its key. }

{<program}
program basic(input, output, out);
{program>}

{<sizes}
   poolmax = 2200;      { characters of all names }
   symmax = 300;        { names }
   gmax = 350;          { variables, and places for values }
   linesmax = 450;
   pbmax = 1000;        { a line's P-code }
   cbmax = 1000;        { and its code: }
   codemax = 849;      { while it is made, in words }
   labmax = 80;        { a line's labels }
   alinemax = 3;
   stkmax = 60;
   fixmax = 125;        { a line's places for RUN to fill in }
   defmax = 40;         { its labels for others }
   stmax = 66;         { statements }
   datmax = 260;        { DATA }
   bufmax = 1699;       { the same memory in bytes: a buffer }
   litend = 300;        { literals }
   headlen = 24;        { a record's header }
   outlen = 18;         { a statement that is not ended, in a record }
   inlen = 8;           { what is compared of it }
   joinmax = 200;       { labels between lines }
   undmax = 20;
   viamax = 100;        { jumps out of a page }
   pagemax = 31;
   procmax = 60;
   edgemax = 150;       { calls of procedures by others }
   blkmax = 24;         { blocks for lines }
   blksize = 8192;
   pagesize = 7680;
   liblast = 6;         { brunlib's parts, from 0, and the place of the first in brun's list of blocks: }
   libpg = 56;          { LIBPG in engine/bdefs.asm. build9.sh changes both for a 6809 }
   data0 = 1408;        { where static storage begins }
   headsize = 26;
   maxkey = 32761;      { of line 65529 }
   dirkey = 32762;      { of a statement without a number }
   textplace = 6144;    { in brunlib's last part: the messages of errors }
   aword = 32767;
   amark = 256;         { added to an operation: a long branch }
   { places to fill in: how }
   fxrel = 1;           { a branch }
   fxpage = 2;          { a label's page, as a word; its place there }
   fxoff = 3;
   fxdpage = 4;         { the same of DATA }
   fxdoff = 5;
   fxcall = 6;          { a procedure's, three bytes }
   { and of what }
   ofnone = 0;
   ofline = 1;          { a line, by its key }
   oflabel = 2;
   ofproc = 3;
   ofsize = 4;          { a procedure's frame }
{sizes>}

{<more}
   xlag = xc0;          { the address of static storage, and an offset }
   xstm = xc1;          { a statement: where RESUME goes, or 0; where RESUME NEXT does, or 0,
                          or -1: it is none; ERL }
   xref = xconb;        { a word that RUN fills in: which, of what }
   xframe = xldl;       { a procedure begins, with the size of its frame: which }
{more>}

{<types}
   octet = 0..255;
   header = packed array [0..headlen] of char;
   text44 = packed array [1..44] of char;
   text8 = packed array [1..8] of char;
   operlist = array [1..4] of integer;
   operands = packed array [1..4] of char;
   doublerec = packed record case boolean of
                  true: (r: real);
                  false: (b: packed array [0..7] of octet)
               end;
{types>}

{<files}
{files>}

{<store}
   { the store: a record for each line, in blocks }
   nl: integer;                           { lines, in order: }
   lkey: array [1..linesmax] of integer;
   lblk: packed array [1..linesmax] of octet;     { which block, and the place there }
   loff: array [1..linesmax] of integer;
   lflag: packed array [1..linesmax] of octet;    { see has }
   held: integer;                         { 1: line nl + 1 is a statement without a number }
   reads: boolean;                        { it has a READ }
   nblk, cblk: integer;                   { blocks; the one that is filled }
   sblk, sused, sdead: array [1..blkmax] of integer;

   { this line }
   li: integer;                           { its index }
   busy: boolean;                         { it is being compiled }
   bad: boolean;                          { it has a mistake }
   quiet: boolean;                        { which is not told }
   phase: (typing, checking, scanning, making);
   dirty: boolean;                        { RUN must compile all lines }
   early: boolean;                        { it uses what a later line declares }
   declaring: boolean;                    { it declares something }
   defline: integer;                      { the last line with a DEFINT }
   nrro: integer;                         { lines that may have an ON ERROR }
   sdecl: array [1..symmax] of integer;   { which line declares it, or minint }
   gadr: array [1..gmax] of integer;      { a variable's address }
   gtop: integer;                         { where the next one goes }
   np: integer;                           { its P-code }
   startcur: integer;                     { the procedure that it begins in }
   lab0: integer;                         { the last label before it }
   ndat: integer;
   dat: packed array [1..datmax] of char;
   ntarget: integer;                      { lines that it goes to: a label for each }
   { statements that are not ended: how many before it, and how many of them it leaves
     alone; the others, as they were }
   nest0, floor: integer;
   ikind: array [1..nestmax] of block;
   itop, iexit, iconst: array [1..nestmax] of integer;
   { its record, with all lengths twice: the main program's part, and what is in procedures }
   csize, nfix, ndef, nst, tabs: array [1..2] of integer;
   ncode, afix, adef, ast: integer;       { sums }
   ltext, lcur, nin, nout: integer;
   tail, tline: integer;                  { from there on code is line tline's }
   fixes: packed array [1..625] of char;  { 5 bytes each: how and what, where, which }
   dfs: packed array [1..200] of char;   { what, which, where }
   hd: header; { its header, see puthead }
   sts: packed array [1..660] of char;   { 10: where, NEXT, from, ERL }

   { the assembler }
   m: record case boolean of
         true: (code: array [0..codemax] of integer);
         false: (page: packed array [0..bufmax] of char)
      end;
   { P-code and code of a line, its literals, and the lines that it goes to: a label for each.
     When RUN joins the lines: where it has put them, and the labels between them }
   w: record case boolean of
         true: (pb: packed array [0..pbmax] of char;
                cb: packed array [0..cbmax] of char;
                lb: packed array [0..litend] of char;
                tglab, tgkey: array [1..fixmax] of integer);
         false: (lpage: packed array [1..linesmax] of octet;
                 lplace: array [1..linesmax] of integer;
                 jid, jnext, joff, jline: array [1..joinmax] of integer;
                 jpage, jproc: packed array [1..joinmax] of octet)
      end;
   top: integer;
   spec: packed array [0..127] of operands;
   words, opsize: packed array [0..127] of octet;
   isjump, isend: packed array [0..127] of boolean;
   varies: packed array [0..127] of boolean;
   anlab, nord: integer;
   labid, labvia, labpos, laborder: array [1..labmax] of integer;
   labout: packed array [1..labmax] of octet;
   labpend: packed array [1..labmax] of boolean;
   labhead: array [0..hashmax] of integer;
   nline: integer;
   lnpos, lnval: array [1..alinemax] of integer;
   digs: text;                            { a number, to be read }
   bigend: boolean;

   { RUN: }
   npage: integer;                        { the last page }
   jblk, pend, ptab: array [0..pagemax] of integer; { its block, where its code ends,
                                                      the size of its statements' table }
   njoin: integer;
   jhead: array [0..hashmax] of integer;
   prpage, prplace, prframe, prdepth: array [0..procmax] of integer;
   nedge: integer;
   efrom, eto: packed array [1..edgemax] of octet;
   npr: integer;                          { the last procedure }
   nvia: integer;
   vpage: packed array [1..viamax] of octet;
   vplace: array [1..viamax] of integer;
   dpage0, dplace0: integer;              { where DATA begins }
   ndata: integer;                        { lines with it }
   dplace: integer;
   joined: boolean;                       { no mistake yet }
   stk: integer;
   nomemory: boolean;
   nund: integer;                         { labels that are not there }
   uhow, uwhat: array [1..undmax] of integer;
   npage0, lastcode: integer; { blocks that are ours; the last page with DATA }
   ln: integer;                           { entries in the table of lines }
   lasterl: integer;
   digs1: doublerec;
   whole: boolean;                        { all lines were compiled }
   running, going: boolean;
   dots: boolean;                         { on the screen's line is something }
{+vars.pas}

{+blocks.pas}
{store>}

{<tell}
{ a line's number }
procedure wkey(k: integer);
begin
   if k < 0 then write(output, k + aword + 1: 1)
   else write(output, k div 10 + (k mod 10 + 8) div 10 + 3276: 1, (k mod 10 + 8) mod 10: 1)
end;

{ what is on the screen's line ends }
procedure freshline;
begin
   if dots then writeln(output);
   dots := false
end;

procedure tell(n, l: integer);
begin
   if pass = 2 then errors := errors + 1;
   if (pass = 2) and not quiet then begin
      freshline;
      if l <> dirkey then begin write(output, 'line '); wkey(l); write(output, ': ') end;
      if n = 57 then write(output, 'line too complex')
      else if n = 58 then write(output, 'out of memory')
      else if n = 59 then write(output, 'only in a line with a number')
      else message(n);
      writeln(output)
   end
end;

procedure error(n: integer);
begin tell(n, lineno); goto 90 end;

{ what only a program can have }
procedure numbered;
begin if lineno = dirkey then error(59) end;
{tell>}

{<readline}
{+arith.pas}

{ words in hd }
procedure hdput(i, v: integer);
var hi, lo: integer;
begin bytesof(v, hi, lo); hd[i] := chr(hi); hd[i + 1] := chr(lo) end;

function wordof(a, b: char): integer;
begin
   if ord(a) > 127 then wordof := (ord(a) - 256) * 256 + ord(b)
   else wordof := ord(a) * 256 + ord(b)
end;

function hdget(i: integer): integer;
begin hdget := wordof(hd[i], hd[i + 1]) end;

{ A record: the header; places for RUN to fill in; labels; statements; the code of both parts;
  the text; DATA; the statements not ended that it needs, and that it leaves }
procedure puthead;
begin
   hd[0] := chr(ltext); hd[1] := chr(lcur);
   hdput(2, csize[1]); hdput(4, csize[2]);
   hd[6] := chr(nfix[1]); hd[7] := chr(nfix[2]);
   hd[8] := chr(ndef[1]); hd[9] := chr(ndef[2]);
   hd[10] := chr(nst[1]); hd[11] := chr(nst[2]);
   hdput(12, ndat); hd[14] := chr(nin); hd[15] := chr(nout);
   hdput(16, tabs[1]); hdput(18, tabs[2]); hdput(20, tail); hdput(22, tline)
end;

procedure gethead(i: integer);
begin
   blkget(sblk[lblk[i]], loff[i], hd[0], 0, headlen);
   ltext := ord(hd[0]); lcur := ord(hd[1]);
   { (these are never large; without a call, as RUN does this for each line three times) }
   csize[1] := ord(hd[2]) * 256 + ord(hd[3]); csize[2] := ord(hd[4]) * 256 + ord(hd[5]);
   nfix[1] := ord(hd[6]); nfix[2] := ord(hd[7]);
   ndef[1] := ord(hd[8]); ndef[2] := ord(hd[9]);
   nst[1] := ord(hd[10]); nst[2] := ord(hd[11]);
   ndat := ord(hd[12]) * 256 + ord(hd[13]); nin := ord(hd[14]); nout := ord(hd[15]);
   tabs[1] := ord(hd[16]) * 256 + ord(hd[17]); tabs[2] := ord(hd[18]) * 256 + ord(hd[19]);
   if csize[2] > 0 then begin tail := hdget(20); tline := hdget(22) end else tail := -1;
   ncode := csize[1] + csize[2]; afix := nfix[1] + nfix[2];
   adef := ndef[1] + ndef[2]; ast := nst[1] + nst[2]
end;

{ where its parts are }
function atcode: integer;
begin atcode := headlen + 5 * (afix + adef) + 10 * ast end;
function attext: integer;
begin attext := atcode + ncode end;
function atdat: integer;
begin atdat := attext + ltext end;
function atnest: integer;
begin atnest := atdat + ndat end;
function recsize: integer;
begin recsize := atnest + inlen * nin + outlen * nout end;

{ line li of the store's }
procedure loadline;
var i: integer;
begin
   gethead(li); llen := ltext;
   blkget(sblk[lblk[li]], loff[li] + attext, line[1], 0, llen);
   for i := 1 to llen do caps[i] := capital[line[i]];
   caps[llen + 1] := ' ';
   lp := 1; lineno := lkey[li]; told := false; nlit := 0; consting := false
end;
{readline>}

{<made}
      sdecl[k] := minint;
{made>}

{<found}
   if k <> 0 then if sdecl[k] > lineno then early := true;
{found>}

{<target}
{ the key of the line number just read, up to 65529 }
function linekey: integer;
var i, a, b: integer;
begin
   a := 0; b := 0;
   for i := 1 to nlen do begin
      if not (name[i] in ['0'..'9']) then error(15);
      if a > 655 then error(15);
      a := a * 10 + b; b := ord(name[i]) - ord('0');
      if a > 6552 then error(15)
   end;
   linekey := (a - 3276) * 10 + (b - 8)
end;

{ a label, a name or a number, that code goes to: its L. A line has one just here, and RUN
  finds the line }
function target: integer;
begin
   if not (tok in [tint, treal, tname]) then error(16);
   if tok = tname then target := sval[entry(slabel, tyint)]
   else begin
      if ntarget = fixmax then error(57);
      ntarget := ntarget + 1; w.tglab[ntarget] := newlabel; w.tgkey[ntarget] := linekey;
      target := nlab
   end;
   next
end;

{ the same for a jump: that it is in this procedure is seen when lines are joined }
function dest: integer;
begin dest := target end;
{target>}

{<emit3}
{ both: most instructions are these three bytes }
procedure emit3(m, v: integer);
begin
   if np > pbmax - 3 then error(57);
   w.pb[np] := chr(m);
   if v < 0 then begin v := v + intmax + 1; w.pb[np + 1] := chr(v div 256 + 128) end
   else w.pb[np + 1] := chr(v div 256);
   w.pb[np + 2] := chr(v mod 256); np := np + 3
end;

{ DATA is kept as it is, all else of mainb is not wanted }
procedure mainb(v: integer);
begin
   if v <> ydat then begin
      numbered;
      if ndat = datmax then error(57);
      ndat := ndat + 1; dat[ndat] := chr(v)
   end
end;

{ n bytes of storage }
function storage(n: integer): integer;
begin
   if nglob = gmax then error(12);
   nglob := nglob + 1; gadr[nglob] := gtop;
   if (gtop < 0) and (n > -8192 - gtop) or (n < 0) then error(58);
   if n > intmax - gtop then gtop := (gtop - intmax - 1) + (n - intmax - 1)
   else gtop := gtop + n;
   storage := nglob
end;
{emit3>}

{<emit}
procedure emit(v: integer);
begin
   if np > pbmax then error(57);
   w.pb[np] := chr(v); np := np + 1
end;

{ the statement at level k is not this line's: it is kept as it was }
procedure touch(k: integer);
begin
   while floor >= k do begin
      ikind[floor] := bkind[floor]; itop[floor] := btop[floor];
      iexit[floor] := bexit[floor]; iconst[floor] := bconst[floor];
      floor := floor - 1
   end
end;

{ is the statement at level k, which this line looks at, of kind b? }
function leaves(k: integer; b: block): boolean;
begin touch(k); leaves := bkind[k] = b end;

{ this line declares k, or only something }
procedure declares(k: integer);
begin
   declaring := true;
   if k > 0 then if sdecl[k] = minint then sdecl[k] := lineno
end;
{emit>}

{<fresh}
   if fresh then begin sn[k] := chr(n); room(k, sline[k] = 2); declares(k) end;
{fresh>}

{<inside}
   if bkind[nest] <> b then error(n);
   touch(nest)
end;
{inside>}

{<unended}
   touch(nest);
{unended>}

{<endif}
   touch(nest);
{endif>}

{<exits}
   while k > pnest do
      if leaves(k, b) then begin
{exits>}

{<level}
   if stkleft < 600 then error(57);      { basic must not end by that }
{level>}

{<resumes}
   numbered;
{resumes>}

{<onerror}
      numbered;
      opl(yonerr, dest)
{onerror>}

{<defs}
      for c := a to b do deft[c] := t;
      declares(0); if lineno > defline then defline := lineno
{defs>}

{<typed}
   numbered;
   declares(k); svis[k] := 1; intype := k; next
{typed>}

{<dims}
      declares(k);
{dims>}

{<consts}
      declares(k);
{consts>}

{<options}
   declares(0); base := tval; next
{options>}

{<deffn}
   numbered;
   declares(k);
{deffn>}

{<proc0}
   numbered;
{proc0>}

{<procs}
      declares(k);
{procs>}

{<mark}
procedure mark;
begin end;

{ a label where it stands }
procedure labelled;
var k: integer;
begin
   k := entry(slabel, tyint);
   if phase = making then begin
      if sn[k] = chr(1) then error(14);
      sn[k] := chr(1)
   end;
   place(sval[k])
end;
{mark>}

{<line}
procedure compileline;
var c: char;
begin
   np := 0; ndat := 0; ntarget := 0; early := false; lab0 := nlab; startcur := cur;
   declaring := (cur > 0) or (intype > 0); nest0 := nest; floor := nest;
   if traps then
      if lineno < 0 then op1(yerl, lineno + intmax + 1) else op1(yerl, lineno - intmax - 1);
   next;
   if tok = tname then if tsuf = ' ' then begin
      c := look;
      if c = ':' then begin labelled; lp := lp + 1; next end
   end;
   statements;
   if tok <> teol then error(9);
   if (cur > 0) or (intype > 0) then declaring := true
end;
{line>}

{<main}
{ ------------------------------------------------------- the assembler }

{+optable.pas}
{+spec.pas}

procedure full(e: integer);
begin if e = 26 then error(4) else error(57) end;

{ label n's index in this part of the line }
function lab(n: integer): integer;
var
   i, h: integer;
   found: boolean;
begin
   h := n mod (hashmax + 1);
   i := labhead[h];
   found := false;
   while (i <> 0) and not found do
      if labid[i] = n then found := true else i := labvia[i];
   if not found then begin
      if anlab = labmax then full(4);
      anlab := anlab + 1;
      i := anlab;
      labid[i] := n;
      labvia[i] := labhead[h];
      labhead[h] := i;
      labpos[i] := -1;
      labout[i] := 0;
      labpend[i] := false
   end;
   lab := i
end;

procedure reach(k: integer);
begin end;

procedure droplabels;
begin end;

{+fuse.pas}
{+final.pas}

{ the P-code of one part, 1 or 2, as instructions }
procedure decode(sec: integer);
var
   n, k, i, off, erl, len, ip, lits, op: integer;
   c: char;
   inproc, taking: boolean;
   hi, lo: integer;
   x: doublerec;
   t: array [0..7] of integer;
   exp: integer;
   minus: boolean;
   item: packed array [1..256] of char;

procedure emit(v: integer);
begin
   if taking then begin
      if top = codemax then full(11);
      m.code[top] := v;
      top := top + 1
   end
end;

procedure con(v: integer);
begin
   emit(xconw);
   emit(v)
end;

procedure getb;
begin
   c := w.pb[ip];
   ip := ip + 1
end;

procedure getw;
begin
   n := ord(w.pb[ip]);
   if n >= 128 then n := n - 256;
   n := n * 256 + ord(w.pb[ip + 1]);
   ip := ip + 2
end;

procedure getitem;
var
   i: integer;
begin
   getb;
   len := ord(c);
   for i := 1 to len do begin
      getb;
      item[i] := c
   end
end;

{+num.pas}

{ the address of variable n, off bytes on }
function global: integer;
begin
   global := wadd(gadr[n], off);
   off := 0
end;

{ label n stands here }
procedure stands;
var
   i: integer;
begin
   if taking then begin
      i := lab(n);
      labpos[i] := top;
      nord := nord + 1;
      laborder[nord] := i
   end
end;

procedure ref(how, what: integer);
begin
   emit(xref);
   emit(how);
   emit(what)
end;

{ what basic's own instructions, op, do }
procedure special;
var
   i: integer;
begin
   case op of
      ynext, ymark, ybss, ydat, yend: full(0);
      yline: begin
         getw;
         if taking and (n <> lineno) then begin
            tline := n;
            n := 0;
            stands
         end
      end;
      ylabel: begin
         getw;
         stands
      end;
      yoff: begin
         getw;
         off := n
      end;
      yproc: begin
         getw;
         getitem;
         inproc := true;
         taking := sec = 2;
         erl := 0;
         if traps then begin
            emit(xstm);
            emit(0);
            emit(-1);
            emit(0)
         end;
         emit(xframe);
         emit(n)
      end;
      yendp: begin
         getw;
         emit(xframe);
         emit(-n);
         inproc := false;
         taking := sec = 1
      end;
      yerl: begin
         getw;
         erl := n
      end;
      ycon8: begin
         getb;
         con(ord(c))
      end;
      yrt: begin
         getb;
         emit(xrt);
         emit(ord(c))
      end;
      yrtl: begin
         getb;
         if (ord(c) >= rrdi - 256) and (ord(c) <= rrdn - 256) then reads := true;
         emit(xrtl);
         emit(ord(c))
      end;
      ylag, yadpg: begin
         getw;
         if op = ylag then emit(xlag) else emit(xadpw);
         emit(0);
         emit(global)
      end;
      ystm, ystml, ystmn: begin
         emit(xstm);
         if op = ystml then
            for i := 1 to 2 do begin
               getw;
               if not taking or (n = 0) then emit(0) else emit(lab(n))
            end
         else begin
            emit(0);
            emit(-ord(op = ystmn))
         end;
         emit(erl)
      end;
      yonerr: begin
         getw;
         ref(fxpage, n);
         ref(fxoff, n);
         emit(xrtl);
         emit(natonerr)
      end;
      yrest0, yrest: begin
         n := 0;
         if op = yrest then getw;
         ref(fxdpage, n);
         ref(fxdoff, n);
         emit(xrtl);
         emit(natrest)
      end;
      yconl: begin
         getitem;
         minus := item[1] = '-';
         i := 1 + ord(minus);
         if item[i] = '&' then based(i)
         else begin
            digits(i, 10);
            if hi < 0 then
               if not minus or (hi <> -aword - 1) or (lo <> 0) then full(26);
            if minus then negate
         end;
         con(lo);
         con(hi)
      end;
      yconf: begin
         if zero then begin
            minus := false;
            hi := 0;
            lo := 0
         end else single;
         cons
      end;
      yconfi: begin
         if izero then begin
            hi := 0;
            lo := 0
         end else begin
            hi := (exp - 897) * 128 + t[0];
            lo := (t[1] - 256 * ord(t[1] >= 128)) * 256
         end;
         cons
      end;
      ycondi:
         if izero then nothing
         else begin
            exp := exp + 15360;
            wide
         end;
      ycond:
         if zero then nothing
         else begin
            exp := exp + 15360;
            wide
         end;
      yconds:
         if zero then nothing
         else begin
            single;
            if (hi = 0) and (lo = 0) then nothing
            else begin
               exp := hi div 128;
               t[0] := hi mod 128;
               if exp > 0 then t[0] := t[0] + 128 else exp := 1;
               bytesof(lo, t[1], t[2]);
               for i := 3 to 7 do t[i] := 0;
               normal;
               exp := exp + 16256;
               wide
            end
         end;
      ylits: begin
         getitem;
         emit(xlits);
         emit(len);
         emit(lits);
         if taking then begin
            if lits + len > litend then full(11);
            for i := 1 to len do w.lb[lits + i - 1] := item[i];
            lits := lits + len
         end
      end
   end
end;

{ one of the engine's }
procedure instruction;
var
   i: integer;
   s: char;
begin
   emit(op);
   if op = xadpw then emit(0);
   for i := 1 to words[op] - ord(op = xadpw) do begin
      getw;
      s := spec[op][i];
      if s = 'g' then emit(global)
      else if s = 'R' then begin
         if taking then emit(lab(n))
      end else emit(n)
   end
end;

begin
   for i := 0 to hashmax do labhead[i] := 0;
   anlab := 0;
   nord := 0;
   top := 0;
   ip := 0;
   lits := 0;
   erl := 0;
   off := 0;
   inproc := startcur > 0;
   taking := inproc = (sec = 2);
   while ip < np do begin
      getb;
      op := ord(c);
      if op < 128 then instruction else special
   end
end;

{ the code of one part: into cb behind what is there, and what others must know of it }
procedure encode(sec: integer);
var
   k, i, j, v, hi, lo, off, n, nextlab, op, first, erl: integer;
   a: operlist;
   s: operands;

procedure one(v: integer);
begin
   w.cb[first + off] := chr(v);
   off := off + 1
end;

procedure two(v: integer);
begin
   bytesof(v, hi, lo);
   one(hi);
   one(lo)
end;

{ byte and words into a list }
procedure fixat(h, v: integer);
var
   j: integer;
begin
   if afix = fixmax then full(0);
   j := afix * 5;
   afix := afix + 1;
   nfix[sec] := nfix[sec] + 1;
   fixes[j + 1] := chr(h);
   bytesof(off, hi, lo);
   fixes[j + 2] := chr(hi);
   fixes[j + 3] := chr(lo);
   bytesof(v, hi, lo);
   fixes[j + 4] := chr(hi);
   fixes[j + 5] := chr(lo)
end;

{ label number n of the compiler's: a line, or one of another line's }
procedure outside(how, n: integer);
var
   i: integer;
begin
   if n = 0 then fixat(how * 16, 0)
   else begin
      i := 1;
      while i <= ntarget do
         if w.tglab[i] = n then begin
            fixat(how * 16 + ofline, w.tgkey[i]);
            i := fixmax + 2
         end else i := i + 1;
      if i <= fixmax + 1 then fixat(how * 16 + oflabel, n)
   end
end;

procedure defat(what, which, where: integer);
var
   j: integer;
begin
   if adef = defmax then full(0);
   j := adef * 5;
   adef := adef + 1;
   ndef[sec] := ndef[sec] + 1;
   dfs[j + 1] := chr(what);
   bytesof(which, hi, lo);
   dfs[j + 2] := chr(hi);
   dfs[j + 3] := chr(lo);
   bytesof(where, hi, lo);
   dfs[j + 4] := chr(hi);
   dfs[j + 5] := chr(lo)
end;

{ where a statement goes on: 1 and a place in this part, or 2 and a label }
procedure goes(j, l: integer);
begin
   if l <= 0 then begin
      sts[j] := chr(3 * ord(l < 0));
      sts[j + 1] := chr(0);
      sts[j + 2] := chr(0)
   end else begin
      if labpos[l] >= 0 then begin
         sts[j] := chr(1);
         bytesof(labvia[l], hi, lo)
      end else begin
         sts[j] := chr(2);
         bytesof(labid[l], hi, lo)
      end;
      sts[j + 1] := chr(hi);
      sts[j + 2] := chr(lo);
      tabs[sec] := tabs[sec] + 3
   end
end;

{ do other lines know label number n }
function shared(n: integer): boolean;
var
   i: integer;
   yes: boolean;
begin
   yes := (n <= lab0) or ((startcur > 0) or (cur > 0)) and ((n = lexit) or (n = lpro) or (n = lbody));
   for i := floor + 1 to nest do
      yes := yes or (n = btop[i]) or (n = bexit[i]) or
             (bkind[i] = bselect) and (n = blim[i]);
   if not yes and (n > 0) then
      for i := 1 to nsym do
         if ssort[i] = slabel then if sval[i] = n then yes := true;
   shared := yes
end;

{ is label n, in their order, at instruction k? Others may have to know it }
function others(k: integer): boolean;
var
   i: integer;
   here: boolean;
begin
   here := false;
   if n <= nord then begin
      i := laborder[n];
      here := labpos[i] = k;
      if here then begin
         n := n + 1;
         if labid[i] = 0 then tail := off
         else if shared(labid[i]) then defat(oflabel, labid[i], off)
      end
   end;
   others := here
end;

begin
   { all branches long; where the labels are }
   off := 0;
   k := 0;
   n := 1;
   nextlab := -1;
   if nord > 0 then nextlab := labpos[laborder[1]];
   while k < top do begin
      while nextlab = k do begin
         labvia[laborder[n]] := off;
         n := n + 1;
         if n <= nord then nextlab := labpos[laborder[n]] else nextlab := -1
      end;
      op := m.code[k];
      if (op = xjmpw) or (op = xjfw) then m.code[k] := op + amark;
      if op = xframe then off := off + 2 * ord(m.code[k + 1] >= 0)
      else off := off + aroom(k);
      k := k + 1 + words[op]
   end;
   while n <= nord do begin labvia[laborder[n]] := off; n := n + 1 end;
   first := ncode;
   if (off > cbmax - first) then full(0);
   off := 0;
   k := 0;
   erl := 0;
   n := 1;
   while k < top do begin
      while others(k) do;
      op := m.code[k];
      if op = xstm then begin
         if ast = stmax then full(0);
         j := ast * 10;
         ast := ast + 1;
         nst[sec] := nst[sec] + 1;
         bytesof(off, hi, lo);
         sts[j + 1] := chr(hi);
         sts[j + 2] := chr(lo);
         tabs[sec] := tabs[sec] + 2 + 2 * ord((nst[sec] = 1) or (m.code[k + 3] <> erl));
         erl := m.code[k + 3];
         if m.code[k + 2] < 0 then tabs[sec] := tabs[sec] + 3;
         goes(j + 3, m.code[k + 2]);
         goes(j + 6, m.code[k + 1]);
         bytesof(erl, hi, lo);
         sts[j + 9] := chr(hi);
         sts[j + 10] := chr(lo)
      end else if op = xframe then begin
         v := m.code[k + 1];
         if v >= 0 then begin
            if v > procmax then full(0);
            defat(ofproc, v, off);
            two(0)
         end else defat(ofsize, -v, off)
      end else begin
         final(k, op, a, s);
         one(2 * op);
         j := 1;
         for i := 1 to 4 do
            if s[i] <> ' ' then begin
               v := a[j];
               case s[i] of
                  'b', 'u': begin
                     if s[i] = 'b' then begin
                        if (v < -128) or (v > 127) then full(6);
                        if v < 0 then v := v + 256
                     end else if (v < 0) or (v > 255) then full(6);
                     one(v)
                  end;
                  'w', 'g': two(v);
                  'h': begin
                     two(a[j + 1]);
                     j := j + 1
                  end;
                  'k': begin
                     outside(v, a[j + 1]);
                     two(0);
                     j := j + 1
                  end;
                  'R':
                     if labpos[v] >= 0 then two(labvia[v] - off)
                     else begin
                        outside(fxrel, labid[v]);
                        two(0)
                     end;
                  'p': begin
                     fixat(fxcall * 16 + ofproc, v);
                     one(0);
                     two(0)
                  end;
                  's': begin
                     one(v);
                     j := j + 1;
                     for v := a[j] to a[j] + v - 1 do one(ord(w.lb[v]))
                  end;
                  'r': full(7)
               end;
               j := j + 1
            end
      end;
      k := k + 1 + words[m.code[k] mod amark]
   end;
   while others(top) do;
   csize[sec] := off;
   ncode := ncode + off
end;

{ the line's P-code as code }
procedure assemble;
var
   sec: integer;
begin
   ncode := 0;
   afix := 0;
   adef := 0;
   ast := 0;
   tail := -1;
   tline := 0;
   for sec := 1 to 2 do begin
      csize[sec] := 0;
      nfix[sec] := 0;
      ndef[sec] := 0;
      nst[sec] := 0;
      tabs[sec] := 0;
      { a part that is not there: a line begins or ends in the other one, or has
        a DEF FN }
      if (sec = 1) and (startcur = 0) or (sec = 2) and declaring or
         (sec = 1) and (startcur > 0) and (cur = 0) then begin
         decode(sec);
         nline := 1;
         lnpos[1] := 0;
         lnval[1] := 1;
         shorten;
         encode(sec)
      end
   end
end;

{ ----------------------------------------------------------- the store }

{ lflag's bits }
function has(i, bit: integer): boolean;
begin has := odd(lflag[i] div bit) end;

{ n bytes from a block to another }
procedure copied(b, o, c, p, n: integer);
var k: integer;
begin
   while n > 0 do begin
      k := bufmax; if n < k then k := n;
      blkget(b, o, m.page[0], 0, k); blkput(c, p, m.page[0], 0, k);
      o := o + k; p := p + k; n := n - k
   end
end;

{ the pages that RUN made are not needed }
procedure freejoined;
begin
   while npage0 > 0 do begin npage0 := npage0 - 1; blkfree(jblk[npage0], 1) end
end;

{ a block that has room for n bytes, 0: there is none. A block with much that is not used
  any more is copied to a new one first }
function blockfor(n: integer): integer;
var
   b, i, k, new, len: integer;

begin
   b := cblk;
   if b > 0 then if sused[b] + n > blksize then b := 0;
   if b = 0 then begin
      for i := 1 to nblk do
         if (b = 0) and (sused[i] + n <= blksize) then b := i;
      if b = 0 then begin
         k := 1;
         for i := 2 to nblk do if sdead[i] > sdead[k] then k := i;
         if nblk > 0 then
            if (sdead[k] >= 2048) and (sused[k] - sdead[k] + n <= blksize) then b := k;
         new := blknew(1);
         if new = 0 then if npage0 > 0 then begin freejoined; new := blknew(1) end;
         if new > 0 then
            if b > 0 then begin           { it is cleaned }
               k := 0;
               for i := 1 to nl + held do
                  if lblk[i] = b then begin
                     gethead(i);
                     len := recsize;
                     copied(sblk[b], loff[i], new, k, len);
                     loff[i] := k;
                     k := k + len
                  end;
               blkfree(sblk[b], 1);
               sblk[b] := new;
               sused[b] := k;
               sdead[b] := 0
            end else if nblk < blkmax then begin
               nblk := nblk + 1;
               b := nblk;
               sblk[b] := new;
               sused[b] := 0;
               sdead[b] := 0
            end else begin
               blkfree(new, 1);
               b := 0
            end
         else b := 0
      end;
      if b > 0 then cblk := b
   end;
   blockfor := b
end;

{+edit.pas}
{+front1.pas}
{+join.pas}
{+front2.pas}
{+main.pas}
{main>}
