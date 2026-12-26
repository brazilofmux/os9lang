{ -------------------------------------------- pcode/gen.pas: emitting }

{ P-code for the 6309, as text for tools/pasm.py, which picks the
  shortest form of each instruction and packs the routines into 8K
  pages.  docs/pcode.md describes the machine.

  It has an evaluation stack of 16-bit words.  An item's r, when its
  mode is mreg or mind, is its place on that stack, counted from 1; rh
  is the stack's height.  Almost always the item is on top; when it is
  not, swp or pick brings it there.

  A frame, from the frame pointer: up, the header (hdrsize bytes) and
  the arguments, the last one lowest; down, a function's result, the
  variables, then temporaries.  A temporary has a fixed place in the
  frame, so making one costs nothing when the program runs. }

procedure wname(o: opname);
var
   i: integer;
begin
   i := 1;
   while i <= 8 do
      if o[i] = ' ' then
         i := 9
      else begin
         write(obj, o[i]);
         i := i + 1
      end
end;

{ the source line, when it has changed: for run-time errors }
procedure eline;
begin
   if prevline <> lastline then begin
      writeln(obj, '        line ', prevline:1);
      lastline := prevline
   end
end;

procedure eop(o: opname);
begin
   eline;
   write(obj, '        ');
   wname(o);
   pc := pc + 1
end;

procedure e0(o: opname);
begin
   eop(o);
   writeln(obj)
end;

procedure e1(o: opname; a: integer);
begin
   eop(o);
   writeln(obj, ' ', a:1)
end;

procedure e2(o: opname; a, b: integer);
begin
   eop(o);
   writeln(obj, ' ', a:1, ',', b:1)
end;

{ an instruction with a label }
procedure elab(o: opname; lab: integer);
begin
   eop(o);
   writeln(obj, ' L', lab:1)
end;

{ an instruction with static storage }
procedure eglob(o: opname; lab: integer);
begin
   eop(o);
   writeln(obj, ' G', lab:1)
end;

{ n words pushed, or popped when it is negative }
procedure gpush(n: integer);
begin
   rh := rh + n
end;

{ run-time routine o (its name without p7_), which takes pops words and
  leaves pushes }
procedure grt(o: opname; pops, pushes: integer);
var
   i: integer;
begin
   eop('rt      ');
   write(obj, ' ');
   if (o[1] = 'p') and (o[2] = '7') and (o[3] = '_') then begin
      for i := 1 to 5 do o[i] := o[i + 3];
      for i := 6 to 8 do o[i] := ' '
   end;
   wname(o);
   writeln(obj);
   rh := rh - pops + pushes
end;

procedure gcallrt(o: opname);
begin
   grt(o, 0, 0)
end;

{ what this target has not got, or not yet }
procedure gnotyet;
begin
   error(107)
end;

procedure gjump(lab: integer);
begin
   elab('jmp     ', lab)
end;

procedure glabel(lab: integer);
begin
   writeln(obj, 'L', lab:1, ':')
end;

function gnewlabel: integer;
begin
   labcnt := labcnt + 1;
   gnewlabel := labcnt
end;

{ the evaluation stack's height: a statement must leave it as it found
  it }
function gregs: integer;
begin
   gregs := rh
end;

function gpc: integer;
begin
   gpc := pc
end;

function gtight: boolean;
begin
   gtight := false
end;

{ ------------------------------------------------------------- loading }

function isreal(var x: item): boolean;
begin
   isreal := typs[x.typ].form = freal
end;

function onstack(var x: item): boolean;
begin
   onstack := (x.mode = mind) or (x.mode = mreg)
end;

{ is x a byte in storage? }
function isbyte(var x: item): boolean;
begin
   isbyte := x.pk;
   if not x.pk and (x.typ > 0) then isbyte := typs[x.typ].size = 1
end;

procedure gconst(v: integer);
begin
   e1('con     ', v);
   gpush(1)
end;

{ the top word, an address, moved n bytes }
procedure gmoveadr(n: integer);
begin
   if n <> 0 then e1('adp     ', n)
end;

{ the frame offset of temporary x (mtemp: adr; mstk: lev) }
function gtempoff(d: integer): integer;
begin
   gtempoff := -(curframe + d)
end;

{ the word x becomes the top of the stack; it is there already, or one
  below, or it is a copy of a deeper one (which stays) }
procedure gtop(var x: item);
begin
   if x.r = rh - 1 then e0('swp     ')
   else if x.r < rh - 1 then begin
      e1('pick    ', rh - x.r);
      gpush(1);
      x.r := rh
   end
end;

{ the address of variable x on the stack }
procedure gaddr(var x: item);
begin
   if x.mode = mind then begin
      gtop(x);
      gmoveadr(x.adr)
   end else if x.mode <> mreg then begin
      if x.mode = mglob then eglob('lag     ', x.adr)
      else if x.mode = mlocal then begin
         if x.lev = level then e1('lal     ', x.adr)
         else e2('lax     ', level - x.lev, x.adr)
      end else if x.mode = mtemp then
         e1('lal     ', gtempoff(x.adr));
      gpush(1);
      x.r := rh
   end;
   x.mode := mreg
end;

{ the address of x pushed, x left as it is }
procedure gaddrcopy(x: item);
begin
   if x.mode = mind then begin
      e1('pick    ', rh - x.r);
      gpush(1);
      gmoveadr(x.adr)
   end else
      gaddr(x)
end;

{ the addresses of x and then y on the stack, taking what they held }
procedure gtwo(var x, y: item);
var
   swapped: boolean;
begin
   swapped := false;
   if x.mode = mind then begin
      if y.mode = mind then begin
         if y.r < x.r then begin    { write to a file: y came first }
            gmoveadr(x.adr);
            e0('swp     ')
         end else
            if x.adr <> 0 then e1('adu     ', x.adr);
         gmoveadr(y.adr)
      end else begin
         gaddr(x);
         gaddr(y)
      end
   end else begin
      swapped := y.mode = mind;
      if swapped then gaddr(y);
      gaddr(x);
      if not swapped then gaddr(y)
   end;
   if swapped then e0('swp     ')
end;

{ real constant i as static data: its label }
function greallit(i: integer): integer;
var
   k, v: integer;
begin
   if reals[i].lab = 0 then begin
      reals[i].lab := gnewlabel;
      writeln(obj, '        data G', reals[i].lab:1);
      write(obj, '        byte ');
      for k := 3 downto 0 do begin
         if k = 3 then v := reals[i].c3
         else if k = 2 then v := reals[i].c2
         else if k = 1 then v := reals[i].c1
         else v := reals[i].c0;
         write(obj, v div 256:1, ',', v mod 256:1);
         if k > 0 then write(obj, ',')
      end;
      writeln(obj)
   end;
   greallit := reals[i].lab
end;

{ x, a real, on the stack: four words, the highest on top }
procedure gloadreal(var x: item);
var
   n: integer;
begin
   if x.mode <> mreg then begin
      n := 0;
      if x.mode = mconst then begin
         eglob('lag     ', greallit(x.val));
         gpush(1)
      end else if x.mode = mind then begin
         n := x.adr;
         x.adr := 0;
         gaddr(x)
      end else
         gaddr(x);
      e1('ldir    ', n);
      gpush(3);
      x.r := rh
   end;
   x.mode := mreg;
   x.pk := false
end;

{ x on the stack }
procedure gloadword(var x: item);
begin
   if x.mode <> mreg then begin
      if x.mode = mconst then
         gconst(x.val)
      else if isbyte(x) then begin
         gaddr(x);
         e0('ldib    ')
      end else if x.mode = mglob then begin
         eglob('ldg     ', x.adr);
         gpush(1)
      end else if x.mode = mlocal then begin
         if x.lev = level then e1('ldl     ', x.adr)
         else e2('ldx     ', level - x.lev, x.adr);
         gpush(1)
      end else if x.mode = mtemp then begin
         e1('ldl     ', gtempoff(x.adr));
         gpush(1)
      end else begin
         gtop(x);
         if (x.adr >= 0) and (x.adr <= 255) then
            e1('ldo     ', x.adr)
         else begin
            gmoveadr(x.adr);
            e1('ldo     ', 0)
         end
      end;
      x.r := rh
   end;
   x.mode := mreg;
   x.pk := false
end;

procedure gload(var x: item);
var
   real: boolean;
begin
   real := false;
   if x.typ > 0 then real := isreal(x);
   if real then gloadreal(x) else gloadword(x)
end;

{ what x holds on the stack, dropped }
procedure gfree(var x: item);
var
   i: integer;
begin
   if (x.mode = mreg) and (x.typ > 0) then
      if isreal(x) and (x.r = rh) then
         for i := 1 to 3 do begin
            e0('drop    ');
            gpush(-1);
            x.r := rh
         end;
   if onstack(x) then begin
      if x.r = rh then e0('drop    ')
      else if x.r = rh - 1 then e0('nip     ')
      else error(99);
      gpush(-1)
   end
end;

procedure gfreeval(var x: item);
begin
   gfree(x)
end;

{ the parser's: the top word }
procedure freereg(r: integer);
begin
   e0('drop    ');
   gpush(-1)
end;

{ x is a variable parameter's slot: make it the variable }
procedure gderef(var x: item);
var
   t: integer;
begin
   t := x.typ;
   x.typ := tnil;
   gload(x);
   x.typ := t;
   x.mode := mind;
   x.adr := 0
end;

{ x := y, reals }
procedure gstorereal(var x, y: item);
var
   below: boolean;       { the address is below the value }
begin
   below := x.mode = mind;
   if below and (y.mode = mreg) then below := y.r > x.r;
   gloadreal(y);
   if below then
      e1('stor    ', x.adr)
   else begin
      gaddr(x);
      e0('stir    ')
   end;
   gpush(-5)
end;

{ x := y, words, taking what both held }
procedure gstoreword(var x, y: item);
begin
   if (x.mode = mind) and (y.mode = mreg) then
      if y.r < x.r then e0('swp     ');   { write to a file: y came first }
   gload(y);
   if x.mode = mind then begin
      { the address is below the value }
      if isbyte(x) then begin
         if x.adr <> 0 then e1('adu     ', x.adr);
         e0('stib    ')
      end else if (x.adr >= 0) and (x.adr <= 255) then
         e1('sto     ', x.adr)
      else begin
         e1('adu     ', x.adr);
         e1('sto     ', 0)
      end;
      gpush(-2)
   end else if isbyte(x) then begin
      gaddr(x);
      e0('swp     ');
      e0('stib    ');
      gpush(-2)
   end else begin
      if x.mode = mglob then eglob('stg     ', x.adr)
      else if x.mode = mtemp then e1('stl     ', gtempoff(x.adr))
      else if x.lev = level then e1('stl     ', x.adr)
      else e2('stx     ', level - x.lev, x.adr);
      gpush(-1)
   end
end;

procedure gstore(var x, y: item);
var
   real: boolean;
begin
   real := false;
   if x.typ > 0 then real := isreal(x);
   if real then gstorereal(x, y) else gstoreword(x, y)
end;

{ ---------------------------------------------------------- operators }

procedure grterror(code: integer);
begin
   e1('err     ', code)
end;

{ a run-time error unless lo <= x <= hi; x loaded, and kept }
procedure gcheck(var x: item; lo, hi: integer);
begin
   if rangecheck then
      if (lo > -maxint) or (hi < maxint) then e2('chk     ', lo, hi)
end;

{ the instruction for x op y; when the two are the wrong way round
  (rev), the one that does the same, or none (blank) }
procedure gopcode(op: symbol; rev: boolean; var o: opname);
begin
   o := '        ';
   if op = splus then o := 'add     '
   else if op = sstar then o := 'mul     '
   else if op = sand then o := 'and     '
   else if op = sor then o := 'or      '
   else if op = seql then o := 'eq      '
   else if op = sneq then o := 'ne      '
   else if rev then begin
      if op = slss then o := 'gt      '
      else if op = sleq then o := 'ge      '
      else if op = sgtr then o := 'lt      '
      else if op = sgeq then o := 'le      '
   end else begin
      if op = sminus then o := 'sub     '
      else if op = sdiv then o := 'div     '
      else if op = smod then o := 'mod     '
      else if op = slss then o := 'lt      '
      else if op = sleq then o := 'le      '
      else if op = sgtr then o := 'gt      '
      else if op = sgeq then o := 'ge      '
   end
end;

{ x := x op y, both integers or both booleans }
procedure gop(op: symbol; var x, y: item);
var
   rev: boolean;
   o: opname;
begin
   if (x.mode = mreg) and (y.mode = mconst) and
      ((op = splus) or (op = sminus)) then begin
      if y.val <> 0 then
         if op = splus then e1('adi     ', y.val)
         else e1('adi     ', -y.val)
   end else begin
      rev := false;
      if x.mode = mreg then
         gload(y)
      else if (y.mode = mreg) or (y.mode = mind) then begin
         gload(y);
         gload(x);         { swaps, if it waits below }
         rev := true
      end else begin
         gload(x);
         gload(y)
      end;
      gopcode(op, rev, o);
      if o = '        ' then begin
         e0('swp     ');
         gopcode(op, false, o)
      end;
      if o = '        ' then gnotyet;
      e0(o);
      gpush(-1)
   end;
   x.mode := mreg;
   x.r := rh;
   x.pk := false
end;

procedure gneg(var x: item);
begin
   gload(x);
   e0('neg     ')
end;

procedure gnot(var x: item);
begin
   gload(x);
   e0('not     ')
end;

procedure gabs(var x: item);
begin
   gload(x);
   e0('abs     ')
end;

procedure gsqr(var x: item);
begin
   gload(x);
   e0('sqr     ')
end;

procedure godd(var x: item);
begin
   gload(x);
   e0('odd     ')
end;

{ x reduced to type t's width: words are that already }
procedure gnorm(var x: item; t: integer);
begin
   gload(x);
   if typs[t].size <> scalarsize then gnotyet
end;

{ succ and pred: x + v, which must stay in lo..hi (integer: must fit) }
procedure gaddconst(var x: item; v: integer; int: boolean;
                    lo, hi: integer);
begin
   gload(x);
   e1('adi     ', v);
   if not int then gcheck(x, lo, hi)
end;

{ -------------------------------------------------------------- jumps }

{ to lab unless x (a boolean) is true }
procedure gfjump(var x: item; lab: integer);
begin
   if x.mode = mconst then begin
      if x.val = 0 then gjump(lab)
   end else begin
      gload(x);
      elab('jf      ', lab);
      gpush(-1)
   end
end;

procedure gbackfjump(var x: item; lab, labpc: integer);
begin
   gfjump(x, lab)
end;

{ case: to lab if the top word is v; it stays }
procedure gcasetest(r, v, lab: integer);
begin
   eop('caseq   ');
   writeln(obj, ' ', v:1, ',L', lab:1)
end;

procedure gcaseerror;
begin
   grterror(1)
end;

{ a temporary of n bytes }
procedure gtempn(var x: item; n: integer);
begin
   depth := depth + n;
   if depth > maxdepth then maxdepth := depth;
   x.mode := mtemp;
   x.adr := depth;
   x.r := 0;
   x.pk := false
end;

{ x, a variable of this block or a static one, as an instruction's
  operand }
procedure wforvar(var x: item);
begin
   if x.mode = mglob then write(obj, ' G', x.adr:1)
   else write(obj, ' ', x.adr:1)
end;

{ for: x the control variable, a the initial value and b the final, both
  loaded, b above a.  Skips to lend if the loop runs no times; else sets
  x and keeps the final value in a temporary, which a becomes. }
procedure gforbegin(var x, a, b: item; up: boolean; lend: integer;
                    check: boolean; lo, hi: integer);
begin
   if up then elab('forup   ', lend) else elab('fordn   ', lend);
   if check and rangecheck then
      if (lo > -maxint) or (hi < maxint) then e2('chk2    ', lo, hi);
   gtempn(a, 2);
   e1('stl     ', gtempoff(a.adr));
   if x.mode = mglob then eglob('stg     ', x.adr)
   else e1('stl     ', x.adr);
   gpush(-2)
end;

{ for, after the body: on to the next value, unless this was the
  last }
procedure gforend(var x, a: item; up: boolean; ltop, lend: integer);
begin
   if x.mode = mglob then begin
      if up then eop('nxtug   ') else eop('nxtdg   ')
   end else
      if up then eop('nxtul   ') else eop('nxtdl   ');
   wforvar(x);
   writeln(obj, ',', gtempoff(a.adr):1, ',L', ltop:1);
   glabel(lend)
end;

{ -------------------------------------------------------------- calls }

{ before a call: what is on the stack stays there, under the
  arguments }
procedure gspill(var save, mark: integer);
begin
   save := rh;
   mark := depth
end;

procedure gunspill(var x: item; save, mark: integer);
begin
end;

procedure gargstore(var t: item; var n: integer; nw: integer);
begin
end;

procedure gargstored(var t: item; n: integer);
begin
end;

{ the temporaries made since mark are gone }
procedure grelease(mark: integer);
begin
   depth := mark
end;

function gtempmark: integer;
begin
   gtempmark := depth
end;

procedure gtemp(var x: item);
begin
   gtempn(x, setsize)
end;

procedure gaftercall(save, mark: integer);
begin
   rh := save;
   depth := mark
end;

{ call routine s, whose body is at level body }
procedure gcall(s, body, save, mark: integer);
begin
   if level = body - 1 then eop('call    ')
   else begin
      eop('callx   ');
      write(obj, ' ', level - body + 1:1, ',')
   end;
   if level = body - 1 then write(obj, ' ');
   writeln(obj, 'P', syms[s].adr:1);
   gaftercall(save, mark)
end;

procedure gextern(s: integer);
begin
   gnotyet
end;

{ a function's result: the call left it on the stack }
procedure gresult(var x: item);
begin
   if isreal(x) then gpush(4) else gpush(1);
   x.r := rh;
   x.mode := mreg;
   x.pk := false
end;

{ the frame offset of a function's result }
function gresultslot: integer;
begin
   gresultslot := offres
end;

{ the address of argument word k of nw.  The parser has a conformant
  array's low bound 2 bytes below its high one, and that is how they are
  after gswapbounds }
function gparadr(k, nw: integer): integer;
var
   r: integer;
begin
   if k >= cfcode then begin
      r := (k - cfcode) mod 100;
      k := (k - cfcode) div 100 + r;
      if r <> 0 then k := k + 1
   end;
   gparadr := hdrsize + 2 * (nw - 1 - k)
end;

{ the first free frame offset; locals grow down }
function gframestart(nw: integer): integer;
begin
   gframestart := offres
end;

{ where parameter words go: returns the last of the parameter's own, as
  that is its lowest address, and updates k.  The parser counts a real
  as two words, and a routine is two.  Three and more are a conformant
  array's: its address, then each dimension's two bounds, at words the
  parser takes to be the ones after what it is told here; it is told
  cfcode, for gparadr }
function gparword(var k: integer; words: integer;
                  real: boolean): integer;
begin
   if real then words := realsize div 2;
   k := k + words;
   if real or (words <= 2) then gparword := k - 1
   else begin
      if k - words > 300 then error(50);
      gparword := cfcode + 100 * (k - words)
   end
end;

procedure gframebegin(lowest: integer);
begin
   curframe := -lowest;
   depth := 0;
   maxdepth := 0;
   rh := 0;
   curdyn := 0;
   lastline := 0
end;

procedure gframeend;
begin
   writeln(obj, '        endp ', curframe + maxdepth:1)
end;

{ the caller pushed each low bound first, so it lies above the high one:
  exchanged }
procedure gswapbounds(s: integer);
var
   i, c: integer;
begin
   for i := 0 to syms[s].npar - 1 do
      if pars[syms[s].par + i].cfirst then begin
         c := pars[syms[s].par + i].typ;
         while typs[c].cf do begin
            e1('ldl     ', typs[c].bnd);
            e1('ldl     ', typs[c].bnd + 2);
            e1('stl     ', typs[c].bnd);
            e1('stl     ', typs[c].bnd + 2);
            c := typs[c].base
         end
      end
end;

procedure gprocentry(s, lab, nw, lowest: integer);
var
   k: integer;
begin
   write(obj, '        proc P', lab:1, ',');
   for k := 0 to syms[s].len - 1 do write(obj, pool[syms[s].name + k]);
   writeln(obj);
   curnw := nw;
   gframebegin(lowest);
   gswapbounds(s)
end;

procedure gprocexit(isfunc, real: boolean);
begin
   if real then e1('retr    ', 2 * curnw)
   else if isfunc then e1('retf    ', 2 * curnw)
   else e1('ret     ', 2 * curnw);
   gframeend
end;

procedure gmainentry(inlab, outlab: integer);
begin
   writeln(obj, '        bss G', stdlab[1]:1, ',', stdsize:1);
   writeln(obj, '        bss G', stdlab[2]:1, ',', stdsize:1);
   writeln(obj, '        proc P0,program');
   gframebegin(0);
   eglob('lag     ', inlab);
   eglob('lag     ', outlab);
   gpush(2);
   grt('init    ', 2, 0)
end;

procedure gmainexit;
begin
   grt('done    ', 0, 0);
   gframeend
end;

procedure gfinish(n: integer);
begin
   writeln(obj, '* p7: ', n:1, ' errors')
end;

{ a program-level variable of size bytes; its label }
function gglobal(size: integer): integer;
var
   n: integer;
begin
   n := gnewlabel;
   writeln(obj, '        bss G', n:1, ',', size:1);
   gglobal := n
end;

{ input (first) or output, size bytes: its label }
function gstdfile(size: integer): integer;
var
   n: integer;
begin
   n := gnewlabel;
   if stdlab[1] = 0 then stdlab[1] := n else stdlab[2] := n;
   stdsize := size;
   gstdfile := n
end;

procedure ginit;
begin
   rh := 0;
   labcnt := 0;
   pc := 0;
   depth := 0;
   maxdepth := 0;
   curframe := 0;
   curnw := 0;
   lastline := 0;
   stdlab[1] := 0;
   stdlab[2] := 0;
   quietdata := false;
   junk := 0;
   writeln(obj, '* p7: ISO 7185 Pascal, P-code for the 6309')
end;

{ ---------------------------------------------------- the target's own }

{ the double nearest realdig[1..realnd] * 10^e10, negated if neg: its
  entry in reals.  Exact (one correctly rounded operation) for up to 15
  significant digits and a power of ten up to 22; otherwise within a few
  units in the last place. }
{ the real constant v (not negative), negated if neg, as its IEEE
  double's four 16-bit pieces }
function encreal(v: real; neg: boolean): integer;
var
   m, f, l: real;
   i, e, ebits, h, l1, l0, c3: integer;
begin
   f := 0;
   ebits := 0;
   if (v <> 0) and (ebits = 0) then begin
      m := v;
      e := 0;
      while m >= 2 do begin
         m := m / 2;
         e := e + 1
      end;
      while m < 1 do begin
         m := m * 2;
         e := e - 1
      end;
      if e > 1023 then
         ebits := 2047
      else if e >= -1022 then begin
         ebits := e + 1023;
         f := (m - 1) * 4503599627370496.0       { 2^52 }
      end else begin
         { subnormal: v * 2^1074, an integer below 2^52 }
         f := v;
         for i := 1 to 1074 do f := f * 2
      end
   end;
   if ebits = 2047 then error(45);          { too large for a real }
   h := trunc(f / 4294967296.0);
   l := f - h * 4294967296.0;
   l1 := trunc(l / 65536.0);
   l0 := trunc(l - l1 * 65536.0);
   c3 := ebits * 16 + h div 65536;
   if neg then c3 := c3 + 32768;
   encreal := newreal(l0, l1, h mod 65536, c3)
end;

{ real constant i's value, on the host }
function decreal(i: integer): real;
var
   f, v, p16: real;
   e, k: integer;
begin
   { the power of two in a variable: FPC works an integer and a real
     constant in single precision }
   p16 := 65536;
   f := (reals[i].c3 mod 16) * p16 + reals[i].c2;
   f := f * p16 + reals[i].c1;
   f := f * p16 + reals[i].c0;
   e := (reals[i].c3 mod 32768) div 16;
   if e = 0 then begin
      v := f;
      for k := 1 to 1074 do v := v / 2
   end else begin
      v := 1 + f / 4503599627370496.0;
      if e >= 1023 then
         for k := 1 to e - 1023 do v := v * 2
      else
         for k := 1 to 1023 - e do v := v / 2
   end;
   if reals[i].c3 >= 32768 then v := -v;
   decreal := v
end;

{ Turbo's constant expressions: a op b, real constants (+ - * /),
  worked on the host, whose doubles are the machine's }
function gcrealop(op: symbol; a, b: integer): integer;
var
   x, y, z, big: real;
begin
   x := decreal(a);
   y := decreal(b);
   z := 0;
   { what would not fit is refused, and not worked here: the machine
     p7 runs on may stop at it }
   big := 1.79769313486231e308;
   if (op = splus) or (op = sminus) then begin
      if abs(x) > big - abs(y) then
         if ((x < 0) = (y < 0)) = (op = splus) then overflow
   end else if op = sstar then begin
      if abs(x) > 1 then
         if abs(y) > big / abs(x) then overflow
   end else if abs(y) < 1 then
      if abs(x) > big * abs(y) then overflow;
   if op = splus then z := x + y
   else if op = sminus then z := x - y
   else if op = sstar then z := x * y
   else begin
      if y = 0 then begin
         atprev;
         error(44)
      end;
      z := x / y
   end;
   gcrealop := encreal(abs(z), z < 0)
end;

{ Turbo's constant trunc (rnd false) or round of real constant i }
function gcrealtoint(i: integer; rnd: boolean): integer;
var
   x, half: real;
   r: integer;
begin
   x := decreal(i);
   half := 0.5;
   if not rnd then half := 1;
   { what is past the half decides: x + 0.5 is rounded itself }
   if (x >= 2147483647.0 + half) or (x <= -2147483648.0 - half) then
      overflow;
   r := trunc(x);
   if rnd then
      if x - r >= half then r := r + 1
      else if r - x >= half then r := r - 1;
   gcrealtoint := r
end;

{ real constant i without its sign }
function gcrealabs(i: integer): integer;
begin
   if reals[i].c3 >= 32768 then
      gcrealabs := newreal(reals[i].c0, reals[i].c1, reals[i].c2,
                           reals[i].c3 - 32768)
   else
      gcrealabs := i
end;

{ the real literal realdig[1..realnd] times ten to e10, negated if neg:
  the nearest double, ties to even, as IEEE 754 has it.  Worked exactly,
  in numbers of 16-bit limbs (32-bit integers are all ISO promises):
  value = num / den, scaled by 2^s until 2^53 <= num / den < 2^54, then
  54 quotient bits and the remainder decide the rounding.  A subnormal
  is redone at the fixed scale 2^1075. }
function gcreal(neg: boolean; e10: integer): integer;
const
   bigmax = 200;                { limbs: 3,200 bits, past the need }
type
   big = record
            n: integer;         { limbs in use; d[0] the lowest }
            d: array [0..bigmax] of integer
         end;
var
   num, den, t, q: big;
   first, nd, s, ebits, c3, k: integer;
   rbit, sticky, sub: boolean;

   procedure bset(var a: big; v: integer);
   begin
      a.n := 1;
      a.d[0] := v
   end;

   { a := a * m + c; m and c small (a limb times m fits 31 bits) }
   procedure bmuladd(var a: big; m, c: integer);
   var
      i, x: integer;
   begin
      for i := 0 to a.n - 1 do begin
         x := a.d[i] * m + c;
         a.d[i] := x mod 65536;
         c := x div 65536
      end;
      while c > 0 do begin
         if a.n > bigmax then error(45);
         a.d[a.n] := c mod 65536;
         c := c div 65536;
         a.n := a.n + 1
      end
   end;

   procedure btrim(var a: big);
   begin
      while (a.n > 1) and (a.d[a.n - 1] = 0) do a.n := a.n - 1
   end;

   function bitlen(var a: big): integer;
   var
      b, v: integer;
   begin
      btrim(a);
      v := a.d[a.n - 1];
      b := 0;
      while v > 0 do begin
         b := b + 1;
         v := v div 2
      end;
      bitlen := (a.n - 1) * 16 + b
   end;

   { a := a * 2^k }
   procedure bshl(var a: big; k: integer);
   var
      w, i, c, x: integer;
   begin
      w := k div 16;
      k := k mod 16;
      if w > 0 then begin
         if a.n + w > bigmax then error(45);
         for i := a.n - 1 downto 0 do a.d[i + w] := a.d[i];
         for i := 0 to w - 1 do a.d[i] := 0;
         a.n := a.n + w
      end;
      c := 1;
      for i := 1 to k do c := c * 2;
      if k > 0 then bmuladd(a, c, 0)
   end;

   function bcmp(var a, b: big): integer;
   var
      i, r: integer;
   begin
      btrim(a);
      btrim(b);
      if a.n <> b.n then begin
         if a.n > b.n then bcmp := 1 else bcmp := -1
      end else begin
         r := 0;
         i := a.n - 1;
         while (r = 0) and (i >= 0) do begin
            if a.d[i] > b.d[i] then r := 1
            else if a.d[i] < b.d[i] then r := -1;
            i := i - 1
         end;
         bcmp := r
      end
   end;

   { a := a - b, b <= a }
   procedure bsub(var a, b: big);
   var
      i, x, br: integer;
   begin
      br := 0;
      for i := 0 to a.n - 1 do begin
         x := a.d[i] - br;
         if i < b.n then x := x - b.d[i];
         if x < 0 then begin
            x := x + 65536;
            br := 1
         end else
            br := 0;
         a.d[i] := x
      end;
      btrim(a)
   end;

   function bzero(var a: big): boolean;
   begin
      btrim(a);
      bzero := (a.n = 1) and (a.d[0] = 0)
   end;

   { num and den from the digits and e10 }
   procedure fraction;
   var
      i: integer;
   begin
      bset(num, 0);
      for i := first to realnd do bmuladd(num, 10, realdig[i]);
      bset(den, 1);
      if e10 >= 0 then
         for i := 1 to e10 do bmuladd(num, 10, 0)
      else
         for i := 1 to -e10 do bmuladd(den, 10, 0)
   end;

   function pow2(k: integer): integer;
   var
      i, r: integer;
   begin
      r := 1;
      for i := 1 to k do r := r * 2;
      pow2 := r
   end;

   { q := num div den, known to be below 2^54; num := the remainder }
   procedure quotient;
   var
      i: integer;
   begin
      bset(q, 0);
      for i := 1 to 3 do q.d[i] := 0;
      q.n := 4;
      for i := 53 downto 0 do begin
         t := den;
         bshl(t, i);
         if bcmp(num, t) >= 0 then begin
            bsub(num, t);
            q.d[i div 16] := q.d[i div 16] + pow2(i mod 16)
         end
      end
   end;

   { q := q div 2, or one more: ties to even, from the bit shifted
     out and the sticky remainder }
   procedure halve;
   var
      i, c: integer;
   begin
      rbit := odd(q.d[0]);
      c := 0;
      for i := 3 downto 0 do begin
         q.d[i] := q.d[i] + c * 65536;
         c := q.d[i] mod 2;
         q.d[i] := q.d[i] div 2
      end;
      if rbit and (sticky or odd(q.d[0])) then begin
         i := 0;
         q.d[0] := q.d[0] + 1;
         while q.d[i] = 65536 do begin
            q.d[i] := 0;
            i := i + 1;
            q.d[i] := q.d[i] + 1
         end
      end
   end;

begin
   first := 1;
   while (first < realnd) and (realdig[first] = 0) do
      first := first + 1;
   nd := realnd - first + 1;
   if realdig[first] = 0 then
      gcreal := newreal(0, 0, 0, ord(neg) * 32768)
   else if nd + e10 > 310 then begin
      error(45);                { too large for a real }
      gcreal := 0
   end else if nd + e10 < -325 then
      gcreal := newreal(0, 0, 0, ord(neg) * 32768)
   else begin
      fraction;
      { 2^53 <= num * 2^s / den < 2^54 }
      s := 53 - (bitlen(num) - bitlen(den));
      if s >= 0 then bshl(num, s) else bshl(den, -s);
      t := den;
      bshl(t, 53);
      if bcmp(num, t) < 0 then begin
         bshl(num, 1);
         s := s + 1
      end;
      ebits := 1076 - s;
      sub := ebits <= 0;
      if sub then begin
         { a subnormal: num * 2^1075 / den, below 2^53 }
         fraction;
         bshl(num, 1075)
      end;
      quotient;
      sticky := not bzero(num);
      halve;
      if sub then begin
         { 2^52 after rounding: the least normal }
         if q.d[3] >= 16 then ebits := 1 else ebits := 0
      end else if q.d[3] >= 32 then begin
         { 2^53 after rounding: one more bit }
         q.d[3] := 16;
         for k := 0 to 2 do q.d[k] := 0;
         ebits := ebits + 1
      end;
      if ebits >= 2047 then error(45);     { too large for a real }
      c3 := ebits * 16 + q.d[3] mod 16;
      if neg then c3 := c3 + 32768;
      gcreal := newreal(q.d[0], q.d[1], q.d[2], c3)
   end
end;

function gcrealneg(i: integer): integer;
var
   c3: integer;
begin
   c3 := reals[i].c3;
   if c3 >= 32768 then c3 := c3 - 32768 else c3 := c3 + 32768;
   gcrealneg := newreal(reals[i].c0, reals[i].c1, reals[i].c2, c3)
end;

{ the integer v as a real constant.  The digits of a real literal the
  scanner has read and the parser not yet used are kept }
function gcrealint(v: integer): integer;
var
   neg: boolean;
   k, i, savend: integer;
   tmp: array [1..12] of integer;
   save: array [1..maxidlen] of integer;
begin
   savend := realnd;
   for i := 1 to realnd do save[i] := realdig[i];
   neg := v < 0;
   v := abs(v);
   k := 0;
   repeat
      k := k + 1;
      tmp[k] := v mod 10;
      v := v div 10
   until v = 0;
   realnd := k;
   for i := 1 to k do realdig[i] := tmp[k + 1 - i];
   gcrealint := gcreal(neg, 0);
   realnd := savend;
   for i := 1 to savend do realdig[i] := save[i]
end;

{ the code of character c in the target's character set: SLOW-32 is
  ASCII, as is the host p7 is built on.  Every character constant comes
  through here; a string literal's characters through gstrlit }
function gchar(c: char): integer;
begin
   gchar := ord(c)
end;

{ The unit library, ulib (the $UNITLIB directive): each member a mark
  line, chr(28)
  and the unit's name (any case, blanks after it; a name past 8
  characters may be its first 8, as an MVS member's is), then the
  unit's text up to the next mark or the end.  pasc370 presents a
  partitioned data set this way, so this ISO code is both targets'. }
function gunitopen;
var
   buf: idname;
   k, n, i: integer;
   found, same: boolean;
begin
   found := false;
   if unitlib then begin
      reset(ulib);
      while not found and not eof(ulib) do
         if ulib^ = chr(28) then begin
            get(ulib);
            k := 0;
            while not eoln(ulib) and (k < maxidlen) do begin
               k := k + 1;
               read(ulib, buf[k])
            end;
            while (k > 0) and (buf[k] = ' ') do k := k - 1;
            readln(ulib);
            n := len;
            if (n > 8) and (k = 8) then n := 8;
            same := k = n;
            for i := 1 to n do
               if same then same := lower[buf[i]] = lower[nm[i]];
            found := same
         end else
            readln(ulib)
   end;
   gunitopen := found
end;

{ ulib at the end of the unit's text: the end, or the next mark }
function gulibend;
begin
   if eof(ulib) then gulibend := true
   else gulibend := ulib^ = chr(28)
end;

{ the host's character for the machine's code v: gchar's inverse
  (declared forward before the scanner) }
function gcharof;
begin
   gcharof := chr(v)
end;

{ the storage n bytes of data take: a 6309 needs no alignment, but a
  text file's buffer, a character by itself, is a word }
function galign(n: integer): integer;
begin
   if n = 1 then galign := scalarsize else galign := n
end;

{ --------------------------------------------------- structures, sets }

{ x := y, n bytes, both addressable }
procedure gcopy(var x, y: item; n: integer);
begin
   gtwo(x, y);
   e1('mov     ', n);
   gpush(-2)
end;

{ a structured value parameter: copy what its slot points at into the
  frame }
procedure gcopyin(slot, local, n: integer);
begin
   e1('lal     ', local);
   e1('ldl     ', slot);
   e1('mov     ', n)
end;

{ x is addressable: make it an address on the stack (mind), unless it
  is a frame variable of this block, which needs none }
procedure gselectable(var x: item);
begin
   if (x.mode = mglob) or (x.mode = mtemp) or
      ((x.mode = mlocal) and (x.lev <> level)) then begin
      gaddr(x);
      x.mode := mind;
      x.adr := 0
   end
end;

{ pack and unpack: the array packed to can be on the stack above the
  index.  The words above i go to a temporary, and return afterwards to
  where they were; what is left under them is junk, dropped by gpack }
procedure gaside(var i, t: item; var n: integer);
var
   k: integer;
begin
   n := rh - i.r;
   if n > 0 then begin
      gtempn(t, 2 * n);
      for k := 1 to n do
         e1('stl     ', gtempoff(t.adr) + 2 * (k - 1));
      gpush(-n)
   end
end;

procedure gback(var x, t: item; n: integer; under: boolean);
var
   k: integer;
begin
   if n > 0 then begin
      if under then begin
         e1('pick    ', 0);
         gpush(1);
         junk := junk + 1
      end;
      x.r := rh;
      for k := n downto 1 do
         e1('ldl     ', gtempoff(t.adr) + 2 * (k - 1));
      gpush(n)
   end
end;

{ x := x with the offset on top of the stack added }
procedure gelement(var x: item);
begin
   if (x.mode = mind) and (x.r < rh - 1) then begin
      e1('pick    ', rh - x.r);
      gpush(1);
      junk := junk + 1
   end else if x.mode <> mind then begin
      gaddr(x);
      x.adr := 0
   end;
   e0('addp    ');
   gpush(-1);
   x.mode := mind;
   x.r := rh
end;

{ x := x[i], an element of n bytes of an array indexed lo..hi; pk:
  bytes }
procedure gindex(var x, i: item; lo, hi, n: integer; pk: boolean);
var
   t: item;
   k: integer;
   under: boolean;
begin
   if i.mode = mconst then begin
      if (i.val < lo) or (i.val > hi) then error(53);
      gselectable(x);
      x.adr := x.adr + (i.val - lo) * n
   end else begin
      gload(i);
      gaside(i, t, k);
      { the index becomes the element's offset }
      eop('idx     ');
      writeln(obj, ' ', lo:1, ',', hi:1, ',', n:1);
      under := x.mode = mind;
      gelement(x);
      gback(x, t, k, under)
   end;
   x.pk := pk
end;

{ ------------------------------------------------- conformant arrays }

{ s := hi - lo, a constant when both are }
procedure gspan(var s, lo, hi: item);
begin
   if (lo.mode = mconst) and (hi.mode = mconst) then begin
      s.mode := mconst;
      s.val := hi.val - lo.val
   end else begin
      gload(hi);
      gload(lo);
      e0('sub     ');
      gpush(-1);
      s.mode := mreg;
      s.r := rh
   end;
   s.typ := tint;
   s.pk := false
end;

{ s := (hi - lo + 1) * st bytes, st a constant or the top word; rnd: as
  an element, which is never 1 byte (see galign) }
procedure gcsize(var s, lo, hi, st: item; rnd: boolean);
begin
   gload(hi);
   gload(lo);
   e0('sub     ');
   gpush(-1);
   e1('adi     ', 1);
   if st.mode = mreg then begin
      e0('mulu    ');
      gpush(-1)
   end else if st.val <> 1 then begin
      gconst(st.val);
      e0('mulu    ');
      gpush(-1)
   end else if rnd then begin
      e1('pick    ', 0);
      e1('con     ', 1);
      e0('eq      ');
      e0('add     ')
   end;
   s.mode := mreg;
   s.r := rh;
   s.typ := tint;
   s.pk := false
end;

{ x := x[i] of a conformant array, i loaded; with a span, the first of
  span + 1 elements, all in the array.  Elements of st bytes, a constant
  or the top word, which goes.  A span on the stack stays }
procedure gcindex(var x, i, lo, hi, span, st: item; pk: boolean);
var
   t: item;
   k: integer;
   under: boolean;
begin
   gaside(i, t, k);
   gload(lo);
   gload(hi);
   if span.mode <> mconst then begin
      e1('ldl     ', gtempoff(t.adr));       { it was on top }
      e0('sub     ')
   end else if span.val <> 0 then e1('adi     ', -span.val);
   e0('cidx    ');
   gpush(-2);
   if st.mode <> mconst then begin
      e1('ldl     ', gtempoff(t.adr));
      e0('mulu    ');
      k := 0
   end else if st.val <> 1 then begin
      e1('con     ', st.val);
      e0('mulu    ')
   end;
   under := x.mode = mind;
   if under then under := x.r = rh - 1;
   gelement(x);
   gback(x, t, k, under);
   x.pk := pk
end;

{ x := y, n bytes, n the top word }
procedure gcopyv(var x, y, n: item);
begin
   if (x.adr <> 0) or (y.adr <> 0) or (x.r <> rh - 2) or
      (y.r <> rh - 1) then error(99);
   grt('movv    ', 3, 0)
end;

{ a value conformant array: its n bytes (the top word) are copied to
  below the frame, and its slot then points at the copy }
procedure gconfin(slot: integer; var n: item);
begin
   e1('conf    ', slot);
   gpush(-1)
end;

{ the copies made: the stack pointer, from which a label sets it, goes
  in the frame word slot }
procedure gdynbase(slot: integer);
begin
   e1('lsp     ', slot);
   curdyn := slot
end;

{ x := x^, x a pointer }
procedure gderefptr(var x: item);
begin
   gload(x);
   e0('nil     ');
   x.mode := mind;
   x.adr := 0;
   x.pk := false
end;

{ new(x), n bytes; files: there are files among them }
procedure gnew(var x: item; n: integer; files: boolean);
var
   y: item;
begin
   gconst(n);
   if files then grt('newz    ', 1, 1) else grt('new     ', 1, 1);
   y.mode := mreg;
   y.typ := x.typ;
   y.r := rh;
   y.pk := false;
   gstore(x, y)
end;

procedure gdispose(var x: item; n: integer; files: boolean);
begin
   gload(x);
   if files then begin
      gconst(n);
      grt('dspf    ', 2, 0)
   end else
      grt('disp    ', 1, 0)
end;

{ static data at label n begins }
procedure gdatabegat(n: integer);
begin
   if not quietdata then writeln(obj, '        data G', n:1)
end;

procedure gstaticitem(var x: item; n: integer);
begin
   x.mode := mglob;
   x.adr := n;
   x.r := 0;
   x.pk := false
end;

{ the string in strbuf, as data: a static item }
procedure gstrlit(var x: item);
var
   n, i: integer;
begin
   n := gnewlabel;
   gdatabegat(n);
   for i := 1 to strlen do begin
      if (i - 1) mod 16 = 0 then begin
         if i > 1 then writeln(obj);
         write(obj, '        byte ')
      end else
         write(obj, ',');
      write(obj, gchar(strbuf[i]):1)
   end;
   writeln(obj);
   gstaticitem(x, n)
end;

{ a constant set, as data: element k at bit k mod 8 of byte k div 8 }
procedure gconstset(var bits: setbits; var x: item);
var
   n, i, j, b: integer;
begin
   n := gnewlabel;
   gdatabegat(n);
   for i := 0 to setsize - 1 do begin
      b := 0;
      for j := 7 downto 0 do b := b * 2 + ord(bits[8 * i + j]);
      if i mod 16 = 0 then write(obj, '        byte ')
      else write(obj, ',');
      write(obj, b:1);
      if i mod 16 = 15 then writeln(obj)
   end;
   gstaticitem(x, n)
end;

{ a set constructor's temporary, holding the constant elements so far }
procedure gsettemp(var bits: setbits; anybits: boolean; var t: item);
var
   c, d: item;
begin
   if anybits then gconstset(bits, c);
   gtemp(t);
   d := t;
   if anybits then gcopy(d, c, setsize)
   else begin
      gaddr(d);
      grt('szero   ', 1, 0)
   end
end;

{ the element e (loaded) into the set temporary t }
procedure gsetadd(var t, e: item);
begin
   gaddrcopy(t);
   grt('sadd    ', 2, 0)
end;

{ the elements a..b (loaded, b above a) into the set temporary t }
procedure gsetrange(var t, a, b: item);
begin
   if a.r > b.r then e0('swp     ');       { a constant, loaded last }
   gaddrcopy(t);
   grt('srng    ', 3, 0)
end;

{ x := x op y, sets: + - * }
procedure gsetop(op: symbol; var x, y: item);
var
   t: item;
begin
   gtemp(t);
   gtwo(x, y);
   gaddrcopy(t);
   if op = splus then grt('sunn    ', 3, 0)
   else if op = sminus then grt('sdif    ', 3, 0)
   else grt('sint    ', 3, 0);
   t.typ := x.typ;
   x := t
end;

{ x := x rel y, sets: = <> <= >= }
procedure gsetrel(op: symbol; var x, y: item);
begin
   gtwo(x, y);
   if op = sgeq then e0('swp     ');
   if (op = seql) or (op = sneq) then grt('seq     ', 2, 1)
   else grt('sle     ', 2, 1);
   if op = sneq then e0('not     ');
   x.r := rh;
   x.mode := mreg;
   x.pk := false
end;

{ x := x in y; x loaded, y a set above it }
procedure gin(var x, y: item);
begin
   gaddr(y);
   grt('in      ', 2, 1);
   x.r := rh
end;

{ x := x rel y, strings of n characters }
procedure gstrrel(op: symbol; var x, y: item; n: integer);
var
   o: opname;
begin
   gtwo(x, y);
   gconst(n);
   grt('scmp    ', 3, 1);
   x.r := rh;
   x.mode := mreg;
   x.pk := false;
   gconst(0);
   gopcode(op, false, o);
   e0(o);
   gpush(-1)
end;

{ write(f, x: w), x a string of n characters, w loaded above x }
procedure gwrstr(o: opname; var x, w: item; n: integer; var f: item);
begin
   { the width, then the address }
   gaddr(x);
   gconst(n);
   gaddrcopy(f);
   grt(o, 4, 0)
end;

{ short-circuit and/or: x (loaded) decides alone when it is false (and)
  or true (or), and stays as the result; else it is dropped }
function gshortbegin(op: symbol; var x: item): integer;
var
   lab: integer;
begin
   lab := gnewlabel;
   if op = sand then elab('jfk     ', lab) else elab('jtk     ', lab);
   gpush(-1);
   gshortbegin := lab
end;

procedure gshortend(var x, y: item; lab: integer);
begin
   gload(y);
   x.r := rh;
   glabel(lab)
end;

{ -------------------------------------------------------------- reals }

{ x, an integer, made a real }
procedure gtoreal(var x: item);
begin
   gloadword(x);
   grt('flt     ', 1, 4);
   x.r := rh
end;

{ x := x op y, one of them at least a real or op a /; for a relation x
  becomes a boolean }
procedure grealop(op: symbol; var x, y: item);
var
   o: opname;
   swapped: boolean;
begin
   if not isreal(x) and (x.mode = mconst) then begin
      x.val := gcrealint(x.val);
      x.typ := treal
   end;
   if not isreal(y) and (y.mode = mconst) then begin
      y.val := gcrealint(y.val);
      y.typ := treal
   end;
   swapped := (x.mode = mconst) and onstack(y);
   if not swapped and not onstack(y) then begin
      if isreal(x) then gloadreal(x) else gtoreal(x);
      x.typ := treal
   end;
   if isreal(y) then gloadreal(y) else gtoreal(y);
   if swapped then begin
      gloadreal(x);
      if (op <> splus) and (op <> sstar) then grt('rswp    ', 0, 0)
   end else if not isreal(x) then
      grt('flt2    ', 0, 3);       { the integer under the real }
   if op = splus then grt('radd    ', 8, 4)
   else if op = sminus then grt('rsub    ', 8, 4)
   else if op = sstar then grt('rmul    ', 8, 4)
   else if op = sslash then grt('rdiv    ', 8, 4)
   else begin
      grt('rcmp    ', 8, 1);
      gconst(0);
      gopcode(op, false, o);
      e0(o);
      gpush(-1)
   end;
   x.mode := mreg;
   x.r := rh;
   x.pk := false
end;

procedure grealneg(var x: item);
begin
   gloadreal(x);
   grt('rneg    ', 0, 0)
end;

{ abs (1) and sqr (2) of a real }
procedure grealfn(code: integer; var x: item);
begin
   gloadreal(x);
   if code = 1 then grt('rabs    ', 0, 0) else grt('rsqr    ', 0, 0)
end;

procedure gtrunc(var x: item);
begin
   gloadreal(x);
   grt('trunc   ', 4, 1);
   x.r := rh
end;

{ x := o(x), x a real; r: so is the result.  The arguments of ln and exp
  are looked at here, and so an error is told at this line }
procedure grealcall(o: opname; var x: item; r: boolean);
begin
   gloadreal(x);
   if o = 'p7_ln   ' then grt('lnok    ', 0, 0)
   else if o = 'exp     ' then grt('expok   ', 0, 0);
   if r then grt(o, 4, 4) else grt(o, 4, 1);
   x.r := rh
end;

{ write(f, x: w: d), all loaded; d is -maxint when there is none }
procedure gwrreal(var x, w, d, f: item);
begin
   gaddrcopy(f);
   grt('wrr     ', 7, 0)
end;

{ -------------------------------------------------------------- files }

{ call o with the address of file f }
procedure gfilecall(o: opname; var f: item);
begin
   gaddrcopy(f);
   grt(o, 1, 0)
end;

{ reset or rewrite f, elements of n bytes }
procedure gfileopen(o: opname; var f: item; n: integer; text: boolean);
begin
   gaddrcopy(f);
   gconst(n);
   gconst(ord(text));
   grt(o, 3, 0)
end;

{ the reset or rewrite of f that follows opens the file named by the
  string s (an extension) }
procedure gfname(var f, s: item);
begin
   gaddr(s);
   gconst(typs[s.typ].hi);
   gaddrcopy(f);
   grt('fname   ', 3, 0)
end;

{ x := o(f), an integer }
procedure gfilefn(o: opname; var f, x: item; real: boolean);
begin
   gaddrcopy(f);
   if real then grt(o, 1, 4) else grt(o, 1, 1);
   x.r := rh;
   x.mode := mreg;
   x.pk := false
end;

{ x := f^: the buffer's address }
procedure gfbuf(var f, x: item);
begin
   gaddrcopy(f);
   grt('fbuf    ', 1, 1);
   x.r := rh;
   x.mode := mind;
   x.adr := 0;
   x.pk := false
end;

{ x := x^, x a file: its buffer }
procedure gfilebuf(var x: item);
begin
   gaddr(x);
   grt('fbuf    ', 1, 1);
   x.r := rh;
   x.mode := mind;
   x.adr := 0;
   x.pk := false
end;

{ write routine o with the top n words, then file f }
procedure gwrite(o: opname; n: integer; var f: item);
begin
   gaddrcopy(f);
   grt(o, n + 1, 0)
end;

{ the variable of n bytes at frame offset adr, a file or with files in
  it: o (p7_finit or p7_fcls) }
procedure glocalfile(o: opname; adr, n: integer);
begin
   e1('lal     ', adr);
   gpush(1);
   gconst(n);
   grt(o, 2, 0)
end;

{ program parameter k names the file variable at label lab }
procedure gfbind(lab, k: integer);
begin
   eglob('lag     ', lab);
   gpush(1);
   gconst(k);
   grt('fbind   ', 2, 0)
end;

{ x := o(f), a boolean; what f held is dropped }
procedure gfilepred(o: opname; var f, x: item);
begin
   gaddr(f);
   grt(o, 1, 1);
   x.r := rh;
   x.mode := mreg;
   x.pk := false
end;

{ ----------------------------------------- non-local goto, procedures }

{ goto label lab of the block at level tlev: back to its frame; the
  label's own instruction sets the stack }
procedure gnonlocal(lab, tlev, low, dyn: integer);
begin
   eop('goto    ');
   writeln(obj, ' ', level - tlev:1, ',L', lab:1)
end;

{ procedure s as an argument: two words, its descriptor's address and
  its static link }
procedure gprocarg(s: integer);
var
   k: integer;
begin
   if syms[s].isformal then begin
      k := level - syms[s].lev;
      if k = 0 then begin
         e1('ldl     ', syms[s].adr + 2);
         e1('ldl     ', syms[s].adr)
      end else begin
         e2('ldx     ', k, syms[s].adr + 2);
         e2('ldx     ', k, syms[s].adr)
      end
   end else begin
      eop('lap     ');
      writeln(obj, ' P', syms[s].adr:1);
      k := level - syms[s].lev;
      if k = 0 then e1('lal     ', 0) else e2('lax     ', k, 0)
   end;
   gpush(2)
end;

{ call the procedural parameter in slot adr of level l }
procedure gcallformal(l, adr, save, mark: integer);
begin
   if l = level then begin
      e1('ldl     ', adr + 2);
      e1('ldl     ', adr)
   end else begin
      e2('ldx     ', level - l, adr + 2);
      e2('ldx     ', level - l, adr)
   end;
   e0('calli   ');
   gaftercall(save, mark)
end;

{ pack and unpack: n elements from src to dst, of ss and ds bytes }
procedure gdojunk;
begin
   while junk > 0 do begin
      e0('drop    ');
      gpush(-1);
      junk := junk - 1
   end
end;

procedure gpack(var src, dst: item; n, ss, ds: integer);
begin
   gtwo(src, dst);
   gconst(n);
   gconst(ss);
   gconst(ds);
   grt('pack    ', 5, 0);
   gdojunk
end;

{ the same, the number of elements span + 1 }
procedure gpackv(var src, dst, span: item; ss, ds: integer);
var
   t: item;
begin
   if span.mode = mconst then
      gpack(src, dst, span.val + 1, ss, ds)
   else begin
      gtempn(t, 2);
      e1('stl     ', gtempoff(t.adr));
      gpush(-1);
      if (junk > 0) and (src.mode in [mind, mreg]) and
         (dst.r = rh) and (src.r = rh - 2) then begin
         { unpack: the word left over lies between the two }
         e0('drop    ');
         gpush(-1);
         junk := junk - 1;
         dst.r := rh
      end;
      gtwo(src, dst);
      e1('ldl     ', gtempoff(t.adr));
      gpush(1);
      e1('adi     ', 1);
      gconst(ss);
      gconst(ds);
      grt('pack    ', 5, 0);
      gdojunk
   end
end;

{ the set y (addressable) has no element outside lo..hi }
procedure gsetcheck(var y: item; lo, hi: integer);
begin
   if rangecheck then begin
      gaddrcopy(y);
      gconst(lo);
      gconst(hi);
      grt('schk    ', 3, 0)
   end
end;

{ a with statement's record x (made selectable): an address on the stack
  goes into a temporary }
procedure gwith(var x: item);
var
   t: item;
begin
   if x.mode = mind then begin
      gtop(x);
      gtempn(t, 2);
      e1('stl     ', gtempoff(t.adr));
      gpush(-1);
      x.mode := mstk;
      x.lev := t.adr;
      x.r := 0
   end
end;

{ a field of with record w, at offset off, as x }
procedure gwithfield(var w, x: item; off: integer);
begin
   x := w;
   if w.mode = mstk then begin
      e1('ldl     ', gtempoff(w.lev));
      gpush(1);
      x.r := rh;
      x.mode := mind
   end;
   x.adr := w.adr + off
end;

{ a statement's label: the stack is set from the frame, so a goto
  arriving from anywhere finds it as this statement does }
procedure glabelstmt(lab: integer);
begin
   glabel(lab);
   if curdyn <> 0 then e2('setd    ', curdyn, 2 * rh)
   else e1('sets    ', rh)
end;

{ --------------------------------- not here: all that is Turbo's }

function gunitvar(s, size: integer; define: boolean): integer;
begin
   gnotyet;
   gunitvar := 0
end;

function gunitdata(s: integer): integer;
begin
   gnotyet;
   gunitdata := 0
end;

procedure gunitinit(s: integer);
begin
   gnotyet
end;

function gdatabegin: integer;
begin
   gnotyet;
   gdatabegin := 0
end;

procedure gquietdata(on: boolean);
begin
   gnotyet
end;

procedure gdatum(size, v: integer);
begin
   gnotyet
end;

procedure gdataset(var bits: setbits);
begin
   gnotyet
end;

procedure gdataspace(n: integer);
begin
   gnotyet
end;

procedure gdatareal(i: integer);
begin
   gnotyet
end;

procedure gdataend;
begin
   gnotyet
end;

{ halt(x): the files closed, the program ended with x as its status }
procedure ghalt(var x: item);
begin
   gload(x);
   grt('halt    ', 1, 0)
end;

procedure grunerror(var x: item);
begin
   gnotyet
end;

procedure grandomize(var seed: item);
begin
   gnotyet
end;

procedure grandom(var seed, x: item; real: boolean);
begin
   gnotyet
end;

procedure gupcase(var x: item);
begin
   gnotyet
end;

procedure gsetelem(o: opname; var s, e: item);
begin
   gnotyet
end;

procedure gloopjump(lab, d: integer);
begin
   gnotyet
end;

procedure gnormq(var x: item; t: integer);
begin
   gnotyet
end;

procedure gbitnot(var x: item);
begin
   gnotyet
end;

procedure gbyteop(code: integer; var x: item);
begin
   gnotyet
end;

procedure gincrc(var x, n: item; up: boolean; lo, hi: integer);
begin
   gnotyet
end;

procedure gcaserange(r, lo, hi, lab: integer);
begin
   gnotyet
end;

procedure gstrchar(var x, t: item);
begin
   gnotyet
end;

procedure gstrarr(var x, t: item; n: integer);
begin
   gnotyet
end;

procedure gstrempty(var t: item);
begin
   gnotyet
end;

procedure gstrcat(var x, y: item);
begin
   gnotyet
end;

procedure gstrcmp(op: symbol; var x, y: item; charx: boolean);
begin
   gnotyet
end;

procedure gstrasg(var x, y: item; n: integer);
begin
   gnotyet
end;

procedure gstrcopyin(slot, local, n: integer);
begin
   gnotyet
end;

procedure gwrtstr(var x, w, f: item);
begin
   gnotyet
end;

procedure gfilestr(var f, x: item; n: integer);
begin
   gnotyet
end;

procedure gstrcopy(var x, i, n: item);
begin
   gnotyet
end;

procedure gstrpos(var x, y: item);
begin
   gnotyet
end;

procedure gstrins(var x, s, i: item; n: integer);
begin
   gnotyet
end;

procedure gstrdel(var s, i, n: item);
begin
   gnotyet
end;

procedure gstrstr(var x, w, d, s: item; n: integer; real: boolean);
begin
   gnotyet
end;

procedure gval(var s, v, c: item; real: boolean);
begin
   gnotyet
end;

procedure gfilestr2(o: opname; var f, s: item);
begin
   gnotyet
end;

procedure gfileint(o: opname; var f, n: item);
begin
   gnotyet
end;

procedure gfilevar(o: opname; var f, x: item);
begin
   gnotyet
end;

procedure gfileopenr(o: opname; var f, n: item);
begin
   gnotyet
end;

procedure gblock(o: opname; var f, x, n, got: item);
begin
   gnotyet
end;

procedure gparamcount(var x: item);
begin
   gnotyet
end;

procedure gparamstr(var x: item);
begin
   gnotyet
end;

procedure gioresult(var x: item);
begin
   gnotyet
end;

procedure giochk;
begin
   gnotyet
end;

procedure gstrresult(var t: item);
begin
   gnotyet
end;

procedure gstrarg(var t: item);
begin
   gnotyet
end;

procedure gdataaddr(adr, s, off: integer);
begin
   gnotyet
end;

procedure gunitbegin;
begin
   gnotyet
end;

procedure gunitend;
begin
   gnotyet
end;

function gstdvar(size: integer): integer;
begin
   gnotyet;
   gstdvar := 0
end;

function gcvar(k: integer): integer;
begin
   gnotyet;
   gcvar := 0
end;

procedure gstrrt(o: opname; var s: item);
begin
   gnotyet
end;

procedure ggetdir(var d, s: item; max: integer);
begin
   gnotyet
end;

procedure gprocaddr(s: integer; var x: item);
begin
   gnotyet
end;

procedure gprocsave(var v, t: item);
begin
   gnotyet
end;

procedure gcallind(var t: item; save, mark: integer);
begin
   gnotyet
end;

function gasmbegin: integer;
begin
   gnotyet;
   gasmbegin := 0
end;

procedure gasmspace;
begin
   gnotyet
end;

procedure gasmchar(c: char);
begin
   gnotyet
end;

procedure gasmeol;
begin
   gnotyet
end;

procedure gasmmem(lev, adr, off: integer);
begin
   gnotyet
end;

procedure gasmproc(s: integer);
begin
   gnotyet
end;

procedure gasmnum(v: integer);
begin
   gnotyet
end;

procedure gasmlabel(b: integer);
begin
   gnotyet
end;

procedure gasmend;
begin
   gnotyet
end;

procedure gdatavmt(t: integer);
begin
   gnotyet
end;

procedure gvmtbegin(t: integer);
begin
   gnotyet
end;

procedure gvmtslot(s: integer);
begin
   gnotyet
end;

procedure gvmtend;
begin
   gnotyet
end;

procedure gselfarg(var ts: item);
begin
   gnotyet
end;

procedure gvirt(var ts, vt: item; off, k: integer);
begin
   gnotyet
end;

procedure gsetvmt(var ts: item; off, t: integer);
begin
   gnotyet
end;

procedure gvirtcheck(var ts: item; off: integer);
begin
   gnotyet
end;

procedure gvmtlocal(adr, t: integer);
begin
   gnotyet
end;

procedure gtypeof(var x: item; t, off: integer; byvar: boolean);
begin
   gnotyet
end;

procedure gobjcopy(var x, y: item; n, off: integer);
begin
   gnotyet
end;

procedure gsetresult(v: integer);
begin
   gnotyet
end;

procedure gvarcast(var x: item; t: integer);
begin
   gnotyet
end;

procedure gtempload(var ts, x: item);
begin
   gnotyet
end;

procedure gnewptr(var x: item; n: integer; files: boolean);
begin
   gnotyet
end;

procedure gdisptemp(var ts: item);
begin
   gnotyet
end;

procedure gnewfail(var b, ts: item; var lab: integer);
begin
   gnotyet
end;

procedure gmove(var s, d, n: item);
begin
   gnotyet
end;

procedure gfill(var x, n, v: item);
begin
   gnotyet
end;

procedure gheap(o: opname; var x, n: item);
begin
   gnotyet
end;

procedure gmemavail(var x: item);
begin
   gnotyet
end;

procedure gsetmask(var y: item; lo, hi: integer);
begin
   gnotyet
end;
