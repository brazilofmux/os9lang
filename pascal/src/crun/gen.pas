{ --------------------------------------------- crun/gen.pas: emitting }

{ Code for crun, C's engine for the 6309: what C's compiler writes for
  its assembler c2 (or c2n, which makes native code).  ../../c/src/c2.c
  describes that file, ../../c/src/ops.h the instructions, and
  ../../docs/one-runner.md how the two go together.

  It has an evaluation stack of 16-bit words.  An item's r, when its
  mode is mreg or mind, is its place on that stack, counted from 1; rh
  is the stack's height.  Almost always the item is on top; when it is
  not, gswp or gpick brings it there.

  A frame, from the frame pointer: up, the header (hdrsize bytes) and
  the arguments; down, a function's result, the variables, then
  temporaries.  A temporary has a fixed place in the frame, so making
  one costs nothing when the program runs. }

{ ----- bytes }
procedure wbyte(b: integer);
begin
   write(obj, chr(b));
   if poslo = maxint then begin
      poslo := 0;
      poshi := poshi + 1
   end else
      poslo := poslo + 1
end;

procedure wword(v: integer);
begin
   if v < 0 then begin
      v := v + maxint + 1;
      wbyte(v div 256 + 128)
   end else
      wbyte(v div 256);
   wbyte(v mod 256)
end;

{ hi - lo in 16 bits, without overflow }
function span(lo, hi: integer): integer;
begin
   if (lo < 0) and (hi > maxint + lo) then
      span := (hi - maxint - 1) - (lo + maxint + 1)
   else span := hi - lo
end;

{ ----- instructions as they are; the others look at the line and at a
  waiting condition first }
function gnewlabel: integer;
begin
   labcnt := labcnt + 1;
   gnewlabel := labcnt
end;

function gnewnum: integer;
begin
   numcnt := numcnt + 1;
   gnewnum := numcnt
end;

{ a number for a routine }
function gnewproc: integer;
begin
   gnewproc := gnewnum
end;

procedure raw0(o: integer);
begin
   wbyte(o)
end;

procedure raw1(o, a: integer);
begin
   wbyte(o);
   wword(a)
end;

procedure rawlabels(n: integer; yes: boolean);
var
   i: integer;
begin
   for i := 1 to n do
      if yes then raw1(oolabel, ltrue[i]) else raw1(oolabel, lfalse[i])
end;

{ the set that waits, made }
procedure setmake; forward;

{ what waits, a condition or a set, becomes a value: the condition 1 or 0
  on the stack }
procedure condvalue;
var
   no, over: integer;
begin
   if cpend then begin
      cpend := false;
      no := gnewlabel;
      over := gnewlabel;
      if cop <> 0 then raw0(cop);
      raw1(oojf, no);
      rawlabels(ntrue, true);
      raw1(oocon, 1);
      raw1(oojmp, over);
      raw1(oolabel, no);
      rawlabels(nfalse, false);
      raw1(oocon, 0);
      raw1(oolabel, over)
   end;
   if setpend <> 0 then setmake
end;

{ the source line, when it has changed: for run-time errors }
procedure eline;
begin
   if prevline <> lastline then begin
      raw1(ooline, prevline);
      lastline := prevline
   end
end;

procedure estart;
begin
   condvalue;
   eline;
   pc := pc + 1
end;

procedure e0(o: integer);
begin
   estart;
   raw0(o)
end;

procedure e1(o, a: integer);
begin
   estart;
   raw1(o, a)
end;

procedure e2(o, a, b: integer);
begin
   estart;
   raw1(o, a);
   wword(b)
end;

{ an instruction with a label }
procedure elab(o, lab: integer);
begin
   e1(o, lab)
end;

{ an instruction with static storage: number n, off bytes into it }
procedure eglob(o, n, off: integer);
begin
   e2(o, n, off)
end;

{ a comparison of the two top words: it waits for what follows }
procedure ecmp(o: integer);
begin
   estart;
   cpend := true;
   cop := o;
   nfalse := 0;
   ntrue := 0
end;

{ to lab if the boolean on top is what yes says; it is gone, then }
procedure condjump(lab: integer; yes: boolean);
var
   over: integer;
begin
   if cpend then begin
      cpend := false;
      eline;
      pc := pc + 1;
      if cop <> 0 then raw0(cop);
      if yes then raw1(oojt, lab) else raw1(oojf, lab);
      if yes and (ntrue > 0) or not yes and (nfalse > 0) then begin
         over := gnewlabel;
         raw1(oojmp, over);
         if yes then rawlabels(ntrue, true) else rawlabels(nfalse, false);
         raw1(oojmp, lab);
         raw1(oolabel, over)
      end;
      if yes then rawlabels(nfalse, false) else rawlabels(ntrue, true)
   end else if yes then e1(oojt, lab)
   else e1(oojf, lab)
end;

{ n words pushed, or popped when it is negative }
procedure gpush(n: integer);
begin
   rh := rh + n
end;

{ the number of the runtime's routine o (its name without p7_) }
function rtof(o: opname): integer;
var
   i: integer;
begin
   if nrt = rtmax then error(99);
   rtname[nrt + 1] := o;
   i := 1;
   while rtname[i] <> o do i := i + 1;
   if i > nrt then begin
      nrt := i;
      rtnum[i] := gnewnum
   end;
   rtof := rtnum[i]
end;

{ call number n, args bytes; res: it leaves a word }
procedure ecall(n, args: integer; res: boolean);
begin
   if res then e2(oocall, n, args + 256) else e2(oocall, n, args)
end;

{ run-time routine o, which takes pops words and leaves pushes: 0, 1, or
  4 for a real }
procedure grt(o: opname; pops, pushes: integer);
var
   i: integer;
begin
   if (o[1] = 'p') and (o[2] = '7') and (o[3] = '_') then begin
      for i := 1 to 5 do o[i] := o[i + 3];
      for i := 6 to 8 do o[i] := ' '
   end;
   ecall(rtof(o), 2 * pops, pushes = 1);
   if pushes = 4 then e0(oodres);
   if (o = 'wrr     ') or (o = 'trunc   ') or (o = 'round   ') or
      (o = 'rdr     ') or (pushes = 4) then
      usesreal := true;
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
   elab(oojmp, lab)
end;

procedure glabel(lab: integer);
begin
   condvalue;
   raw1(oolabel, lab)
end;

{ ----------------------------------------- non-local goto, procedures }

{ a label is declared, as labs[i]: its number is given when the block's
  own statements begin }
function gnewdecl(i: integer): integer;
begin
   labtarget[i] := false;
   gnewdecl := -i
end;

{ -------------------------------- what the engine has no instruction for }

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

{ the frame offset of temporary x (mtemp: adr; mstk: lev) }
function gtempoff(d: integer): integer;
begin
   gtempoff := -(curframe + d)
end;

{ the statements of the block with the labels labs[first..last] begin.
  Those that a goto in an inner routine goes to are reached by C's
  longjmp }
procedure gbodylabels(first, last: integer);
var
   i: integer;
   t: item;
   any: boolean;
begin
   any := false;
   for i := first to last do begin
      labs[i].alab := gnewlabel;
      if labtarget[i] then any := true
   end;
   if any then begin
      if level = 0 then eglob(oolag, mainbuf, 0)
      else begin
         gtempn(t, jmpsize);        { the first one: at a known place }
         e1(oolal, gtempoff(t.adr))
      end;
      ecall(rtof('setjmp  '), 2, true);
      for i := first to last do
         if labtarget[i] then e2(oocaseq, i, labs[i].alab);
      e0(oodrop)
   end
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
   e1(oocon, v);
   gpush(1)
end;

{ the top word, an address, moved n bytes }
procedure gmoveadr(n: integer);
begin
   if n <> 0 then e1(ooadi, n)
end;

{ the two top words exchanged }
procedure gswp;
var
   t: item;
   at: integer;
begin
   gtempn(t, 4);
   at := gtempoff(t.adr);
   e1(oostl, at);
   e1(oostl, at + 2);
   e1(ooldl, at);
   e1(ooldl, at + 2);
   depth := depth - 4
end;

{ a copy of the word that has n others above it }
procedure gpick(n: integer);
var
   t: item;
   at, k: integer;
begin
   if n = 0 then e0(oodup)
   else begin
      gtempn(t, 2 * n + 2);
      at := gtempoff(t.adr);
      for k := 1 to n do e1(oostl, at + 2 * k);
      e0(oodup);
      e1(oostl, at);
      for k := n downto 1 do e1(ooldl, at + 2 * k);
      e1(ooldl, at);
      depth := depth - (2 * n + 2)
   end
end;

{ the word x becomes the top of the stack; it is there already, or one
  below, or it is a copy of a deeper one (which stays) }
procedure gtop(var x: item);
begin
   if x.r = rh - 1 then gswp
   else if x.r < rh - 1 then begin
      gpick(rh - x.r);
      gpush(1);
      x.r := rh
   end
end;

{ the frame of the block around this one at level l, pushed: the
  outermost routines have no link, and the program block's variables are
  not in a frame }
procedure gframe(l: integer);
var
   i: integer;
begin
   if l = level then e1(oolal, 0)
   else begin
      e1(ooldl, hdrsize + 2 * syms[active[level]].nw);
      for i := level - 1 downto l + 1 do begin
         e1(ooadi, hdrsize + 2 * syms[active[i]].nw);
         e0(ooldi)
      end
   end;
   gpush(1)
end;

{ the code of character c in the target's character set: SLOW-32 is
  ASCII, as is the host p7 is built on.  Every character constant comes
  through here; a string literal's characters through gstrlit }
function gchar(c: char): integer;
begin
   gchar := ord(c)
end;

{ the bytes of set bits: element k at bit k mod 8 of byte k div 8 }
procedure gsetbytes(var bits: setbits);
var
   i, j, b: integer;
begin
   for i := 0 to setsize - 1 do begin
      b := 0;
      for j := 7 downto 0 do b := b * 2 + ord(bits[8 * i + j]);
      wbyte(b)
   end
end;

{ the bytes of what waits }
procedure gwaitbytes;
var
   i: integer;
begin
   if waitstr then
      for i := 1 to waitlen do wbyte(gchar(waitbuf[i]))
   else
      gsetbytes(waitset)
end;

{ the constant that waits is wanted, as data }
procedure glitflush;
begin
   if waiting then begin
      waiting := false;
      raw1(oostr, litnum);
      wword(waitlen);
      gwaitbytes
   end
end;

{ room for n bytes of constants: item x, a static one }
procedure glitplace(var x: item; n: integer);
begin
   glitflush;
   if (litnum = 0) or (litlen > litmax) then begin
      litnum := gnewnum;
      litlen := 0
   end;
   x.mode := mglob;
   x.adr := litnum;
   x.lev := litlen;
   x.r := 0;
   x.pk := false;
   litlen := litlen + n
end;

{ the same, and the bytes follow }
procedure glitbegin(var x: item; n: integer);
begin
   glitplace(x, n);
   raw1(oostr, litnum);
   wword(n)
end;

{ is x the constant that waits? }
function iswaiting(var x: item): boolean;
begin
   iswaiting := false;
   if waiting and (x.mode = mglob) then
      iswaiting := (x.adr = litnum) and (x.lev = litlen - waitlen)
end;

{ the address of variable x on the stack }
procedure gaddr(var x: item);
begin
   if x.mode = mind then begin
      gtop(x);
      gmoveadr(x.adr)
   end else if x.mode <> mreg then begin
      if iswaiting(x) then glitflush;
      if x.mode = mglob then eglob(oolag, x.adr, x.lev)
      else if x.mode = mlocal then begin
         if x.lev = level then e1(oolal, x.adr)
         else begin
            gframe(x.lev);
            gpush(-1);
            gmoveadr(x.adr)
         end
      end else if x.mode = mtemp then
         e1(oolal, gtempoff(x.adr));
      gpush(1);
      x.r := rh
   end;
   x.mode := mreg
end;

{ the address of x pushed, x left as it is }
procedure gaddrcopy(x: item);
begin
   if x.mode = mind then begin
      gpick(rh - x.r);
      gpush(1);
      gmoveadr(x.adr)
   end else
      gaddr(x)
end;

{ the word under the top one, an address, moved n bytes }
procedure gunder(n: integer);
var
   t: item;
begin
   if n <> 0 then begin
      gtempn(t, 2);
      e1(oostl, gtempoff(t.adr));
      e1(ooadi, n);
      e1(ooldl, gtempoff(t.adr));
      depth := depth - 2
   end
end;

{ The constant that waits is not needed as data, which would take
  memory: it goes with the code, and from there to the address on top }
procedure gtext;
begin
   e1(ootxt, waitlen);
   gwaitbytes;
   waiting := false;
   litlen := litlen - waitlen;
   gpush(-1)
end;

{ the address of x, which has a fixed place, for what follows at once }
procedure gplace(var x: item);
begin
   if x.mode = mglob then eglob(oolag, x.adr, x.lev)
   else if x.mode = mtemp then e1(oolal, gtempoff(x.adr))
   else e1(oolal, x.adr)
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
            gswp
         end else
            gunder(x.adr);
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
   if swapped then gswp
end;

{ the double nearest to real constant i, to the even one of two.  The
  digits, two in each of a, from first on, are a number below 1; it is
  multiplied and divided by 256 until 8 bytes of it can be taken off }
procedure grealbytes(i: integer);
const
   most = 420;
var
   a: array [0..most] of integer;
   n, first, k, c, e2, b, q, x, biased: integer;
   more, carry: boolean;
   bits: array [1..64] of integer;
   f: array [0..63] of integer;

   procedure times;                { by 256; c: what comes out }
   var
      k: integer;
   begin
      c := 0;
      for k := n downto first do begin
         c := c + a[k] * 256;
         a[k] := c mod 100;
         c := c div 100
      end;
      while (n >= first) and (a[n] = 0) do n := n - 1
   end;

begin
   with reals[i] do begin
      for k := 1 to 64 do bits[k] := 0;
      { x: hundreds before the point }
      n := 0;
      first := 1;
      k := len + e10;
      x := (k + 1000) div 2 - 500;
      if odd(k + 1000) then x := x + 1;
      b := ord(odd(k + 1000));             { the first is alone, then }
      for k := 1 to len do begin
         c := ord(parpool[at + k - 1]) - ord('0');
         if odd(k + b) then begin
            n := n + 1;
            a[n] := c * 10
         end else begin
            if n = 0 then begin
               n := 1;
               a[1] := 0
            end;
            a[n] := a[n] + c
         end
      end;
      while (n >= first) and (a[n] = 0) do n := n - 1;
      e2 := 0;
      more := false;
      if n >= first then begin
         while x < 0 do begin              { 0.00..: times 256 }
            times;
            while c > 0 do begin           { one or two more in front }
               if first = 1 then begin
                  for k := n downto 1 do a[k + 2] := a[k];
                  n := n + 2;
                  first := 3
               end;
               first := first - 1;
               a[first] := c mod 100;
               c := c div 100;
               x := x + 1
            end;
            e2 := e2 - 8
         end;
         while x > 0 do begin              { divided by 256 }
            c := 0;
            k := first;
            while (k <= n) or (c > 0) do begin
               if k > n then
                  if k <= most then begin
                     n := k;
                     a[k] := 0
                  end;
               if k > most then begin
                  more := true;
                  c := 0
               end else begin
                  c := c * 100 + a[k];
                  a[k] := c div 256;
                  c := c mod 256
               end;
               k := k + 1
            end;
            while (x > 0) and (a[first] = 0) do begin
               first := first + 1;
               x := x - 1
            end;
            e2 := e2 + 8
         end;
         { below 1 now }
         q := 0;
         repeat
            times;
            if (c = 0) and (q = 0) then e2 := e2 - 8
            else begin
               for k := 8 downto 1 do begin
                  bits[q + k] := c mod 2;
                  c := c div 2
               end;
               q := q + 8
            end
         until q = 64;
         if n >= first then more := true;
         q := 1;
         while bits[q] = 0 do q := q + 1;
         biased := e2 - q + 1023;
         if biased < 1 then begin
            q := q + biased - 1;
            biased := 0
         end;
         { bit 0 the sign, 11 the exponent, 52 what follows bit q }
         f[0] := 0;
         for k := 11 downto 1 do begin
            f[k] := biased mod 2;
            biased := biased div 2
         end;
         for k := 1 to 52 do
            if q + k < 1 then f[11 + k] := 0 else f[11 + k] := bits[q + k];
         k := q + 53;
         carry := false;
         if k >= 1 then
            if bits[k] = 1 then begin
               carry := more or (f[63] = 1);
               for b := k + 1 to 64 do
                  if bits[b] = 1 then carry := true
            end;
         k := 63;
         while carry do begin
            carry := f[k] = 1;
            f[k] := 1 - f[k];
            k := k - 1
         end;
         c := 0;
         for k := 1 to 11 do c := c + f[k];
         if c = 11 then error(45);         { too large for a real }
         if neg then f[0] := 1
      end else
         for k := 0 to 63 do f[k] := 0
   end;
   for k := 0 to 7 do begin
      c := 0;
      for b := 0 to 7 do c := c * 2 + f[8 * k + b];
      wbyte(c)
   end
end;

{ real constant i as static data }
procedure greallit(i: integer; var x: item);
begin
   if reals[i].lab = 0 then begin
      glitbegin(x, 8);
      grealbytes(i);
      reals[i].lab := x.adr;
      realoff[i] := x.lev
   end else begin
      x.mode := mglob;
      x.adr := reals[i].lab;
      x.lev := realoff[i]
   end
end;

{ x, a real, on the stack: four words, the highest on top }
procedure gloadreal(var x: item);
begin
   if x.mode <> mreg then begin
      if x.mode = mconst then greallit(x.val, x);
      gaddr(x);
      e0(oodld);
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
         e0(ooldu)
      end else if x.mode = mglob then begin
         eglob(ooldg, x.adr, x.lev);
         gpush(1)
      end else if (x.mode = mlocal) and (x.lev = level) then begin
         e1(ooldl, x.adr);
         gpush(1)
      end else if x.mode = mtemp then begin
         e1(ooldl, gtempoff(x.adr));
         gpush(1)
      end else begin
         gaddr(x);
         e0(ooldi)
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
begin
   if onstack(x) then begin
      if (x.mode = mreg) and (x.typ > 0) then
         if isreal(x) then begin
            e0(ooddrop);
            gpush(-3)
         end else e0(oodrop)
      else if x.r = rh then e0(oodrop)
      else if x.r = rh - 1 then begin
         gswp;
         e0(oodrop)
      end else error(99);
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
   e0(oodrop);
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

{ x, whose value comes next: the place itself on the stack }
procedure gfixadr(var x: item);
begin
   if (x.mode = mind) and (x.r = rh) then begin
      gmoveadr(x.adr);
      x.adr := 0
   end
end;

{ x := y, reals }
procedure gstorereal(var x, y: item);
var
   t: item;
   at: integer;
begin
   if (x.mode = mind) and (y.mode <> mreg) and (y.mode <> mind) and
      (x.r = rh) then gfixadr(x);
   gloadreal(y);
   if x.mode <> mind then begin
      gaddr(x);
      e0(oodsa)
   end else if y.r > x.r then begin        { the address is below }
      if x.adr <> 0 then begin
         gtempn(t, 8);
         at := gtempoff(t.adr);
         e1(oolal, at);
         e0(oodsa);
         gmoveadr(x.adr);
         e1(oolal, at);
         e0(oodld);
         depth := depth - 8
      end;
      e0(oodsti)
   end else begin
      gaddr(x);
      e0(oodsa)
   end;
   gpush(-5)
end;

{ x := y, words, taking what both held }
procedure gstoreword(var x, y: item);
begin
   if x.mode = mind then begin
      if (y.mode <> mreg) and (y.mode <> mind) and (x.r = rh) then
         gfixadr(x);
      if y.mode = mreg then
         if y.r < x.r then gswp;           { write to a file: y came first }
      gload(y);
      { the address is below the value }
      gunder(x.adr);
      if isbyte(x) then e0(oostc) else e0(oosti);
      gpush(-2)
   end else begin
      gload(y);
      if isbyte(x) then begin
         gaddr(x);
         e0(oosac);
         gpush(-2)
      end else if x.mode = mglob then begin
         eglob(oostg, x.adr, x.lev);
         gpush(-1)
      end else if x.mode = mtemp then begin
         e1(oostl, gtempoff(x.adr));
         gpush(-1)
      end else if x.lev = level then begin
         e1(oostl, x.adr);
         gpush(-1)
      end else begin
         gaddr(x);
         e0(oosai);
         gpush(-2)
      end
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

{ the program itself found an error }
procedure grterror(code: integer);
begin
   if code = 1 then ecall(rtof('caserr  '), 0, false)
end;

{ a run-time error unless lo <= x <= hi; x loaded, and kept }
procedure gcheck(var x: item; lo, hi: integer);
var
   n: integer;
begin
   if rangecheck then
      if (lo > -maxint) or (hi < maxint) then begin
         n := span(lo, hi);
         if n = maxint then n := -maxint - 1
         else if n <> -1 then n := n + 1;
         e2(oorngv, lo, n);
         gmoveadr(lo)
      end
end;

{ the instruction for x op y; when the two are the wrong way round
  (rev), the one that does the same, or 0: there is none }
procedure gopcode(op: symbol; rev: boolean; var o: integer);
begin
   o := 0;
   if op = splus then o := ooaddv
   else if op = sstar then o := oomulv
   else if op = sand then o := ooand
   else if op = sor then o := ooor
   else if op = seql then o := ooeq
   else if op = sneq then o := oone
   else if rev then begin
      if op = slss then o := oogt
      else if op = sleq then o := ooge
      else if op = sgtr then o := oolt
      else if op = sgeq then o := oole
   end else begin
      if op = sminus then o := oosubv
      else if op = sdiv then o := oodiv
      else if op = slss then o := oolt
      else if op = sleq then o := oole
      else if op = sgtr then o := oogt
      else if op = sgeq then o := ooge
   end
end;

{ the top word mod v, a constant }
procedure gmodconst(v: integer);
var
   k, lab: integer;
begin
   k := v;
   while not odd(k) and (k > 0) do k := k div 2;
   if k = 1 then begin                     { a power of two }
      e1(oocon, v - 1);
      e0(ooand)
   end else begin
      e1(oocon, v);
      e0(oomod);
      e0(oodup);
      e1(oocon, 0);
      ecmp(oolt);
      lab := gnewlabel;
      condjump(lab, false);
      e1(ooadi, v);
      glabel(lab)
   end
end;

{ x := x op y, both integers or both booleans }
procedure gop(op: symbol; var x, y: item);
var
   rev, done: boolean;
   o: integer;
begin
   done := false;
   if y.mode = mconst then
      if (op = splus) or (op = sminus) then begin
         gload(x);
         if y.val <> 0 then begin
            e1(oocon, y.val);
            if op = splus then e0(ooaddv) else e0(oosubv)
         end;
         done := true
      end else if (op = smod) and (y.val > 0) then begin
         gload(x);
         gmodconst(y.val);
         done := true
      end;
   if not done then begin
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
      if (o = 0) and rev then begin
         gswp;
         gopcode(op, false, o)
      end;
      if op = smod then ecall(rtof('mod     '), 4, true)
      else if o = 0 then gnotyet
      else if op in [seql, sneq, slss, sleq, sgtr, sgeq] then ecmp(o)
      else e0(o);
      gpush(-1)
   end;
   x.mode := mreg;
   x.r := rh;
   x.pk := false
end;

procedure gneg(var x: item);
begin
   gload(x);
   e0(oonegv)
end;

{ the condition on top the other way round }
procedure condnot;
var
   i, k, l: integer;
begin
   if not cpend then e0(oonot)
   else begin
      if cop = 0 then raw0(oonot)
      else if cop = ooeq then cop := oone
      else if cop = oone then cop := ooeq
      else if cop = oolt then cop := ooge
      else if cop = ooge then cop := oolt
      else if cop = oogt then cop := oole
      else if cop = ooleu then cop := oogtu
      else if cop = oogtu then cop := ooleu
      else cop := oogt;
      for i := 1 to condmax do begin
         l := lfalse[i];
         lfalse[i] := ltrue[i];
         ltrue[i] := l
      end;
      k := nfalse;
      nfalse := ntrue;
      ntrue := k
   end
end;

procedure gnot(var x: item);
begin
   gload(x);
   condnot
end;

procedure gabs(var x: item);
var
   lab: integer;
begin
   gload(x);
   e0(oodup);
   e1(oocon, 0);
   ecmp(oolt);
   lab := gnewlabel;
   condjump(lab, false);
   e0(oonegv);
   glabel(lab)
end;

procedure gsqr(var x: item);
begin
   gload(x);
   e0(oodup);
   e0(oomulv)
end;

procedure godd(var x: item);
begin
   gload(x);
   e1(oocon, 1);
   e0(ooand)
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
   e1(oocon, v);
   e0(ooaddv);
   if not int then gcheck(x, lo, hi)
end;

{ to lab unless x (a boolean) is true }
procedure gfjump(var x: item; lab: integer);
begin
   if x.mode = mconst then begin
      if x.val = 0 then gjump(lab)
   end else begin
      gload(x);
      condjump(lab, false);
      gpush(-1)
   end
end;

procedure gbackfjump(var x: item; lab, labpc: integer);
begin
   gfjump(x, lab)
end;

{ case: to lab if the top word is v, and then it is gone }
procedure gcasetest(r, v, lab: integer);
begin
   e2(oocaseq, v, lab)
end;

{ the statement for the constants before it }
procedure gcasehit(lab: integer);
begin
   glabel(lab);
   gpush(-1)
end;

{ and the end of that }
procedure gcasenext(lend, lnext: integer);
begin
   gjump(lend);
   glabel(lnext);
   gpush(1)
end;

{ none of them }
procedure gcasemiss;
begin
   e0(oodrop);
   gpush(-1)
end;

procedure gcaseend(r: integer);
begin
end;

procedure gcaseerror;
begin
   grterror(1)
end;

{ for: x the control variable, a the initial value and b the final, both
  loaded, b above a.  Skips to lend if the loop runs no times; else sets
  x and keeps the final value in a temporary, which a becomes. }
procedure gforbegin(var x, a, b: item; up: boolean; lend: integer;
                    check: boolean; lo, hi: integer);
var
   t: item;
begin
   gtempn(a, 2);
   gtempn(t, 2);
   e1(oostl, gtempoff(a.adr));
   e1(oostl, gtempoff(t.adr));
   e1(ooldl, gtempoff(t.adr));
   e1(ooldl, gtempoff(a.adr));
   if up then ecmp(oole) else ecmp(ooge);
   condjump(lend, false);
   if check and rangecheck and ((lo > -maxint) or (hi < maxint)) then
   begin
      e1(ooldl, gtempoff(a.adr));
      gcheck(t, lo, hi);
      e0(oodrop);
      e1(ooldl, gtempoff(t.adr));
      gcheck(t, lo, hi)
   end else
      e1(ooldl, gtempoff(t.adr));
   if x.mode = mglob then eglob(oostg, x.adr, 0)
   else e1(oostl, x.adr);
   depth := depth - 2;
   gpush(-2)
end;

{ for, after the body: on to the next value, unless this was the
  last }
procedure gforend(var x, a: item; up: boolean; ltop, lend: integer);
var
   v: integer;
begin
   if up then v := 1 else v := -1;
   if x.mode = mglob then eglob(ooldg, x.adr, 0)
   else e1(ooldl, x.adr);
   e1(ooldl, gtempoff(a.adr));
   ecmp(oone);
   condjump(lend, false);
   if x.mode = mglob then begin
      eglob(ooincg, x.adr, 0);
      wword(v)
   end else if x.adr >= -128 then e2(ooincl, x.adr, v)
   else begin
      e1(ooldl, x.adr);
      e1(ooadi, v);
      e1(oostl, x.adr)
   end;
   gjump(ltop);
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

{ a call of s begins: a routine in a routine has the frame around it as
  its last argument, and what is a parameter may be one }
procedure gcallbegin(s: integer);
var
   x: item;
begin
   if syms[s].isformal then begin
      x.mode := mlocal;
      x.lev := syms[s].lev;
      x.adr := syms[s].adr;
      x.typ := tint;
      x.pk := false;
      gload(x)
   end else if syms[s].lev > 0 then
      gframe(syms[s].lev)
end;

{ call routine s, whose body is at level body }
procedure gcall(s, body, save, mark: integer);
var
   n, i: integer;
   o: opname;
begin
   n := syms[s].adr;
   if syms[s].ext = 1 then begin           { one of the runtime's }
      o := '        ';
      for i := 1 to syms[s].len do
         if i <= 8 then o[i] := pool[syms[s].name + i - 1];
      n := rtof(o);
      usesreal := true
   end;
   ecall(n, 2 * (rh - save),
         (syms[s].cls = cfunc) and (syms[s].typ <> treal));
   gaftercall(save, mark)
end;

{ external: a run-time routine of the engine, by its name }
procedure gextern(s: integer);
begin
   if syms[s].ext <> 1 then gnotyet
end;

{ a function's result: the call left it on the stack, or, a real, where
  dres finds it }
procedure gresult(var x: item);
begin
   if isreal(x) then begin
      e0(oodres);
      gpush(4)
   end else gpush(1);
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
   lastline := 0;
   litnum := 0;
   usesreal := false;
   confs := 0
end;

procedure gframeend;
begin
   condvalue;
   glitflush;
   if usesreal then raw0(ooflt);
   raw1(ooendp, curframe + maxdepth);
   litnum := 0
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
            e1(ooldl, typs[c].bnd);
            e1(ooldl, typs[c].bnd + 2);
            e1(oostl, typs[c].bnd);
            e1(oostl, typs[c].bnd + 2);
            c := typs[c].base
         end
      end
end;

procedure gprocentry(s, lab, nw, lowest: integer);
var
   k: integer;
begin
   raw1(ooproc, lab);
   for k := 0 to syms[s].len - 1 do
      wbyte(ord(pool[syms[s].name + k]));
   wbyte(0);
   curnw := nw;
   gframebegin(lowest);
   gswapbounds(s)
end;

procedure gprocexit(isfunc, real: boolean);
begin
   if confs > 0 then begin
      e1(oocon, confs);
      ecall(rtof('unconf  '), 2, false)
   end;
   if real then begin
      e1(oolal, offres);
      e0(oodld);
      e0(oodst);
      e0(ooret)
   end else if isfunc then begin
      e1(ooldl, offres);
      e0(ooretf)
   end else
      e0(ooret);
   gframeend
end;

procedure gmainentry(inlab, outlab: integer);
var
   k: integer;
   nm: packed array [1..4] of char;
begin
   for k := 1 to 2 do begin
      raw1(oobss, stdlab[k]);
      wword(stdsize)
   end;
   if mainbuf <> 0 then begin
      raw1(oobss, mainbuf);
      wword(jmpsize)
   end;
   raw1(ooproc, 1);
   nm := 'main';
   for k := 1 to 4 do wbyte(ord(nm[k]));
   wbyte(0);
   curnw := 0;
   gframebegin(0);
   eglob(oolag, inlab, 0);
   eglob(oolag, outlab, 0);
   gpush(2);
   grt('init    ', 2, 0)
end;

procedure gmainexit;
begin
   e1(oocon, 0);
   e0(ooretf);
   gframeend
end;

{ the names, and at the very end where they begin }
procedure gfinish(n: integer);
var
   i, k, hi, lo: integer;
   nm: packed array [1..4] of char;
begin
   if txtnum <> 0 then begin
      raw1(oobss, txtnum);
      wword(txtmax)
   end;
   raw0(ooend);
   hi := poshi;
   lo := poslo;
   wword(numcnt);
   wbyte(0);
   nm := 'main';
   wbyte(oopub);
   wbyte(ord('P'));
   wword(1);
   for k := 1 to 4 do wbyte(ord(nm[k]));
   wbyte(0);
   for i := 1 to nrt do begin
      wbyte(ooext);
      wbyte(ord('P'));
      wword(rtnum[i]);
      if rtname[i] <> 'setjmp  ' then begin
         wbyte(ord('p'));
         wbyte(ord('7'));
         wbyte(ord('_'))
      end;
      for k := 1 to 8 do
         if rtname[i][k] <> ' ' then wbyte(ord(rtname[i][k]));
      wbyte(0)
   end;
   raw0(ooend);
   wbyte(hi div 512);
   wbyte(hi div 2 mod 256);
   wbyte(hi mod 2 * 128 + lo div 256);
   wbyte(lo mod 256)
end;

{ a program-level variable of size bytes; its number }
function gglobal(size: integer): integer;
var
   n: integer;
begin
   n := gnewnum;
   raw1(oobss, n);
   wword(size);
   gglobal := n
end;

{ input (first) or output, size bytes: its number }
function gstdfile(size: integer): integer;
var
   n: integer;
begin
   n := gnewnum;
   if stdlab[1] = 0 then stdlab[1] := n else stdlab[2] := n;
   stdsize := size;
   gstdfile := n
end;

procedure ginit;
var
   i: integer;
begin
   rh := 0;
   labcnt := 0;
   numcnt := 1;                            { the program block's }
   pc := 0;
   poshi := 0;
   poslo := 0;
   depth := 0;
   maxdepth := 0;
   curframe := 0;
   curnw := 0;
   lastline := 0;
   stdlab[1] := 0;
   stdlab[2] := 0;
   junk := 0;
   usesreal := false;
   confs := 0;
   nrt := 0;
   cpend := false;
   litnum := 0;
   waiting := false;
   txtnum := 0;
   setpend := 0;
   setempty := false;
   mainbuf := 0;
   for i := 1 to labmax do labtarget[i] := false;
   for i := 1 to condmax do begin
      lfalse[i] := 0;
      ltrue[i] := 0
   end;
   wbyte(ord('c'));
   wbyte(ord('c'));
   wbyte(ord('P'));
   wbyte(ord('1'));
   wbyte(127);                             { see the end of the file }
   for i := 1 to 3 do wbyte(255)
end;

{ ---------------------------------------------------- the target's own }

{ Turbo's constant expressions of reals }
function gcrealop(op: symbol; a, b: integer): integer;
begin
   gnotyet;
   gcrealop := a
end;

function gcrealtoint(i: integer; rnd: boolean): integer;
begin
   gnotyet;
   gcrealtoint := 0
end;

{ real constant i without its sign }
function gcrealabs(i: integer): integer;
begin
   with reals[i] do gcrealabs := newreal(at, len, e10, false)
end;

{ the real literal realdig[1..realnd] times ten to e10, negated if neg }
function gcreal(neg: boolean; e10: integer): integer;
var
   first, i, n: integer;
begin
   first := 1;
   while (first < realnd) and (realdig[first] = 0) do
      first := first + 1;
   n := realnd - first + 1;
   if realdig[first] = 0 then n := 0;
   if n + e10 > 309 then error(45);         { too large for a real }
   if n + e10 < -325 then n := 0;
   if parpooltop + n > poolmax then error(51);
   for i := 1 to n do
      parpool[parpooltop + i] := chr(ord('0') + realdig[first + i - 1]);
   gcreal := newreal(parpooltop + 1, n, e10, neg);
   parpooltop := parpooltop + n
end;

function gcrealneg(i: integer): integer;
begin
   with reals[i] do gcrealneg := newreal(at, len, e10, not neg)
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

{ x := y, n bytes, both addressable }
procedure gcopy(var x, y: item; n: integer);
var
   same: boolean;
begin
   same := (setpend = 2) and (y.mode = mtemp) and (x.mode = setx.mode);
   if same then
      same := (y.adr = sett.adr) and (x.adr = setx.adr) and
              (x.lev = setx.lev);
   if same then begin                      { x := x + or - [element] }
      setpend := 0;
      if setminus then begin
         gplace(x);
         ecall(rtof('sdel    '), 4, false)
      end else if setchk then begin
         e1(oocon, setlo);
         e1(oocon, sethi);
         gplace(x);
         ecall(rtof('sadr    '), 8, false)
      end else begin
         gplace(x);
         ecall(rtof('sadd    '), 4, false)
      end
   end else if iswaiting(y) then begin
      gaddr(x);
      gtext
   end else begin
      gtwo(x, y);
      e1(oomov, n);
      gpush(-2)
   end
end;

{ a structured value parameter: copy what its slot points at into the
  frame }
procedure gcopyin(slot, local, n: integer);
begin
   e1(oolal, local);
   e1(ooldl, slot);
   e1(oomov, n)
end;

{ x is addressable: make it an address on the stack (mind), unless it
  is a variable of this block or a static one, which needs none }
procedure gselectable(var x: item);
begin
   if (x.mode = mtemp) or
      ((x.mode = mlocal) and (x.lev <> level)) then begin
      gaddr(x);
      x.mode := mind;
      x.adr := 0
   end
end;

{ x := its field at offset off }
procedure gfield(var x: item; off: integer);
begin
   if x.mode = mglob then x.lev := x.lev + off
   else x.adr := x.adr + off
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
         e1(oostl, gtempoff(t.adr) + 2 * (k - 1));
      gpush(-n)
   end
end;

procedure gback(var x, t: item; n: integer; under: boolean);
var
   k: integer;
begin
   if n > 0 then begin
      if under then begin
         gpick(0);
         gpush(1);
         junk := junk + 1
      end;
      x.r := rh;
      for k := n downto 1 do
         e1(ooldl, gtempoff(t.adr) + 2 * (k - 1));
      gpush(n)
   end
end;

{ x := x with the offset on top of the stack added }
procedure gelement(var x: item);
begin
   if (x.mode = mind) and (x.r < rh - 1) then begin
      gpick(rh - x.r);
      gpush(1);
      junk := junk + 1
   end else if x.mode <> mind then begin
      gaddr(x);
      x.adr := 0
   end;
   e0(ooaddp);
   gpush(-1);
   x.mode := mind;
   x.r := rh
end;

{ the top word times n }
procedure gscale(n: integer);
begin
   if n = 2 then e0(oolsl1)
   else if n <> 1 then begin
      e1(oocon, n);
      e0(oomul)
   end
end;

{ x := x[i], an element of n bytes of an array indexed lo..hi; pk:
  bytes }
procedure gindex(var x, i: item; lo, hi, n: integer; pk: boolean);
var
   t: item;
   k, c: integer;
   under: boolean;
begin
   if i.mode = mconst then begin
      if (i.val < lo) or (i.val > hi) then error(53);
      gselectable(x);
      gfield(x, (i.val - lo) * n)
   end else begin
      gload(i);
      gaside(i, t, k);
      { the index becomes the element's offset }
      c := span(lo, hi);
      if c = maxint then c := -maxint - 1 else if c <> -1 then c := c + 1;
      e2(oorng, lo, c);
      gscale(n);
      under := x.mode = mind;
      gelement(x);
      gback(x, t, k, under)
   end;
   x.pk := pk
end;

{ s := hi - lo, a constant when both are }
procedure gspan(var s, lo, hi: item);
begin
   if (lo.mode = mconst) and (hi.mode = mconst) then begin
      s.mode := mconst;
      s.val := hi.val - lo.val
   end else begin
      gload(hi);
      gload(lo);
      e0(oosubv);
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
var
   lab: integer;
begin
   gload(hi);
   gload(lo);
   e0(oosubv);
   gpush(-1);
   e1(ooadi, 1);
   if st.mode = mreg then begin
      e0(oomul);
      gpush(-1)
   end else if st.val <> 1 then
      gscale(st.val)
   else if rnd then begin
      e0(oodup);
      e1(oocon, 1);
      ecmp(ooeq);
      lab := gnewlabel;
      condjump(lab, false);
      e1(ooadi, 1);
      glabel(lab)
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
      e1(ooldl, gtempoff(t.adr));       { it was on top }
      e0(oosubv)
   end else if span.val <> 0 then e1(ooadi, -span.val);
   ecall(rtof('cidx    '), 6, true);
   gpush(-2);
   if st.mode <> mconst then begin
      e1(ooldl, gtempoff(t.adr));
      e0(oomul);
      k := 0
   end else
      gscale(st.val);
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

{ a value conformant array: its n bytes (the top word) are copied, and
  its slot then points at the copy }
procedure gconfin(slot: integer; var n: item);
begin
   e1(oolal, slot);
   ecall(rtof('conf    '), 4, false);
   gpush(-1);
   confs := confs + 1
end;

{ the copies made: the stack pointer, from which a label sets it, goes
  in the frame word slot }
procedure gdynbase(slot: integer);
begin
end;

{ x := x^, x a pointer }
procedure gderefptr(var x: item);
var
   lab: integer;
begin
   gload(x);
   e0(oodup);
   lab := gnewlabel;
   condjump(lab, true);
   ecall(rtof('nilerr  '), 0, false);
   glabel(lab);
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
   gnotyet
end;

{ the string in strbuf, as data, once it is clear that it must be: a
  static item }
procedure gstrlit(var x: item);
var
   i: integer;
begin
   glitplace(x, strlen);
   for i := 1 to strlen do waitbuf[i] := strbuf[i];
   waitlen := strlen;
   waitstr := true;
   waiting := true
end;

{ a constant set, as data, once it is clear that it must be }
procedure gconstset(var bits: setbits; var x: item);
begin
   glitplace(x, setsize);
   waitset := bits;
   waitlen := setsize;
   waitstr := false;
   waiting := true
end;

{ A set of one element, which is on the stack, is not made before
  something else comes: setpend is 1 for that, 2 for setx + or - it, and
  3 when setx is a temporary, which becomes the result.  sett is the
  temporary where the result has to be.  setcheck: it must be in
  setlo..sethi then }
procedure setmake;
var
   k: integer;
begin
   k := setpend;
   setpend := 0;
   if k = 1 then begin
      gplace(sett);
      ecall(rtof('szero   '), 2, false)
   end else if k = 2 then begin
      gplace(sett);
      gplace(setx);
      e1(oomov, setsize)
   end;
   gplace(sett);
   if setminus then ecall(rtof('sdel    '), 4, false)
   else ecall(rtof('sadd    '), 4, false);
   if setchk then begin
      gplace(sett);
      e1(oocon, setlo);
      e1(oocon, sethi);
      ecall(rtof('schk    '), 6, false)
   end
end;

{ a set constructor's temporary, holding the constant elements so far }
procedure gsettemp(var bits: setbits; anybits: boolean; var t: item);
var
   c, d: item;
begin
   if anybits then gconstset(bits, c);
   gtemp(t);
   d := t;
   setempty := not anybits;                { gsetadd is next, or gsetrange }
   if anybits then gcopy(d, c, setsize)
end;

{ the element e (loaded) into the set temporary t }
procedure gsetadd(var t, e: item);
begin
   if setempty then begin
      setempty := false;
      condvalue;
      setpend := 1;
      sett := t;
      setminus := false;
      setchk := false;
      gpush(-1)
   end else begin
      gaddrcopy(t);
      grt('sadd    ', 2, 0)
   end
end;

{ the elements a..b (loaded, b above a) into the set temporary t }
procedure gsetrange(var t, a, b: item);
begin
   if a.r > b.r then gswp;       { a constant, loaded last }
   if setempty then begin
      setempty := false;
      gplace(t);
      ecall(rtof('szero   '), 2, false)
   end;
   gaddrcopy(t);
   grt('srng    ', 3, 0)
end;

{ x := x op y, sets: + - * }
procedure gsetop(op: symbol; var x, y: item);
var
   t: item;
   one: boolean;
begin
   one := false;
   if (setpend = 1) and (op <> sstar) and (y.mode = mtemp) then
      if y.adr = sett.adr then
         one := (x.mode = mglob) or (x.mode = mtemp) or
                (x.mode = mlocal) and (x.lev = level);
   if one then begin
      setx := x;
      setminus := op = sminus;
      if x.mode = mtemp then setpend := 3
      else begin
         setpend := 2;
         gtemp(x)
      end;
      sett := x
   end else begin
   gtemp(t);
   gtwo(x, y);
   gaddrcopy(t);
   if op = splus then grt('sunn    ', 3, 0)
   else if op = sminus then grt('sdif    ', 3, 0)
   else grt('sint    ', 3, 0);
   t.typ := x.typ;
   x := t
   end
end;

{ x := x rel y, sets: = <> <= >= }
procedure gsetrel(op: symbol; var x, y: item);
begin
   gtwo(x, y);
   if op = sgeq then gswp;
   if (op = seql) or (op = sneq) then grt('seq     ', 2, 1)
   else grt('sle     ', 2, 1);
   if op = sneq then condnot;
   x.r := rh;
   x.mode := mreg;
   x.pk := false
end;

{ the top word is in lo..hi: a condition }
procedure gwithin(lo, hi: integer);
begin
   if lo = hi then begin
      e1(oocon, lo);
      ecmp(ooeq)
   end else begin
      gmoveadr(-lo);
      e1(oocon, hi - lo);
      ecmp(ooleu)
   end
end;

{ x := x in the constant set that waits, by comparisons; else false: too
  many }
function ginline(var x: item): boolean;
const
   most = 6;
var
   lo, hi: array [1..most] of integer;
   n, i, lab, t: integer;
   single, ok: boolean;
   tx: item;
begin
   n := 0;
   single := true;
   ok := true;
   for i := 0 to setmax do
      if waitset[i] and ok then begin
         if n > 0 then
            if hi[n] = i - 1 then begin
               hi[n] := i;
               single := false
            end;
         if n = 0 then t := -1 else t := hi[n];
         if t <> i then
            if n = most then ok := false
            else begin
               n := n + 1;
               lo[n] := i;
               hi[n] := i
            end
      end;
   if not single and (n > 3) then ok := false;
   if ok then begin
      waiting := false;
      litlen := litlen - setsize;
      if n = 0 then begin
         e0(oodrop);
         e1(oocon, 0)
      end else if n = 1 then gwithin(lo[1], hi[1])
      else begin
         lab := gnewlabel;
         if single then
            for i := 1 to n - 1 do e2(oocaseq, lo[i], lab)
         else begin
            gtempn(tx, 2);
            e1(oostl, gtempoff(tx.adr));
            for i := 1 to n - 1 do begin
               e1(ooldl, gtempoff(tx.adr));
               gwithin(lo[i], hi[i]);
               condjump(lab, true)
            end;
            e1(ooldl, gtempoff(tx.adr))
         end;
         gwithin(lo[n], hi[n]);
         ntrue := 1;
         ltrue[1] := lab
      end;
      x.mode := mreg;
      x.r := rh;
      x.pk := false
   end;
   ginline := ok
end;

{ x := x in y; x loaded, y a set above it }
procedure gin(var x, y: item);
var
   done: boolean;
begin
   done := false;
   if iswaiting(y) then done := ginline(x);
   if not done then begin
      gaddr(y);
      grt('in      ', 2, 1);
      x.r := rh
   end
end;

{ x := x rel y, strings of n characters }
procedure gstrrel(op: symbol; var x, y: item; n: integer);
var
   o: integer;
begin
   gtwo(x, y);
   gconst(n);
   grt('scmp    ', 3, 1);
   x.r := rh;
   x.mode := mreg;
   x.pk := false;
   gconst(0);
   gopcode(op, false, o);
   ecmp(o);
   gpush(-1)
end;

{ write(f, x: w), x a string of n characters, w loaded above x }
procedure gwrstr(o: opname; var x, w: item; n: integer; var f: item);
begin
   { the width, then the address }
   if iswaiting(x) and (n > 6) and (n <= txtmax) then begin
      if txtnum = 0 then txtnum := gnewnum;
      eglob(oolag, txtnum, 0);
      gpush(1);
      gtext;
      x.adr := txtnum;
      x.lev := 0
   end;
   gaddr(x);
   gconst(n);
   gaddrcopy(f);
   grt(o, 4, 0)
end;

{ short-circuit and/or: x (loaded) decides alone when it is false (and)
  or true (or): to a label where nothing is on the stack.  Minus that is
  returned for or }
function gshortbegin(op: symbol; var x: item): integer;
var
   lab: integer;
begin
   lab := gnewlabel;
   condjump(lab, op <> sand);
   gpush(-1);
   if op = sand then gshortbegin := lab else gshortbegin := -lab
end;

procedure gshortend(var x, y: item; lab: integer);
begin
   gload(y);
   x.r := rh;
   if not cpend then begin
      cpend := true;
      cop := 0;
      nfalse := 0;
      ntrue := 0
   end;
   if (nfalse = condmax) or (ntrue = condmax) then error(48);
   if lab > 0 then begin
      nfalse := nfalse + 1;
      lfalse[nfalse] := lab
   end else begin
      ntrue := ntrue + 1;
      ltrue[ntrue] := -lab
   end
end;

{ -------------------------------------------------------------- reals }

{ the integer on top made a real }
procedure greal;
begin
   e0(ooi2l);
   e0(ool2d);
   usesreal := true;
   gpush(3)
end;

{ x, an integer, made a real }
procedure gtoreal(var x: item);
begin
   gloadword(x);
   greal;
   x.r := rh
end;

{ x := x op y, one of them at least a real or op a /; for a relation x
  becomes a boolean }
procedure grealop(op: symbol; var x, y: item);
var
   o, a, b: integer;
   t: item;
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
      if (op <> splus) and (op <> sstar) then begin   { exchanged }
         gtempn(t, 16);
         a := gtempoff(t.adr);
         b := a + 8;
         e1(oolal, a);
         e0(oodsa);
         e1(oolal, b);
         e0(oodsa);
         e1(oolal, a);
         e0(oodld);
         e1(oolal, b);
         e0(oodld);
         depth := depth - 16
      end
   end else if not isreal(x) then begin    { the integer under the real }
      gtempn(t, 8);
      a := gtempoff(t.adr);
      e1(oolal, a);
      e0(oodsa);
      gpush(-4);
      greal;
      e1(oolal, a);
      e0(oodld);
      gpush(4);
      depth := depth - 8
   end;
   usesreal := true;
   if op = splus then e0(oodadd)
   else if op = sminus then e0(oodsub)
   else if op = sstar then e0(oodmul)
   else if op = sslash then e0(ooddiv)
   else begin
      e0(oodcmp);
      e1(oocon, 0);
      gopcode(op, false, o);
      ecmp(o);
      gpush(-3)
   end;
   gpush(-4);
   x.mode := mreg;
   x.r := rh;
   x.pk := false
end;

procedure grealneg(var x: item);
begin
   gloadreal(x);
   e0(oodneg);
   usesreal := true
end;

{ abs (1) and sqr (2) of a real }
procedure grealfn(code: integer; var x: item);
begin
   gloadreal(x);
   if code = 1 then grt('rabs    ', 4, 4) else grt('rsqr    ', 4, 4)
end;

procedure gtrunc(var x: item);
begin
   gloadreal(x);
   grt('trunc   ', 4, 1);
   x.r := rh
end;

{ x := o(x), x a real; r: so is the result }
procedure grealcall(o: opname; var x: item; r: boolean);
begin
   gloadreal(x);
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
   e1(oolal, adr);
   gpush(1);
   gconst(n);
   grt(o, 2, 0)
end;

{ program parameter k names the file variable numbered lab }
procedure gfbind(lab, k: integer);
begin
   eglob(oolag, lab, 0);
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

{ goto label lab of the block at level tlev, whose variables end at
  low }
procedure gnonlocal(lab, tlev, low, dyn: integer);
begin
   labtarget[-lab] := true;
   gconst(-lab);
   if tlev = 0 then begin
      if mainbuf = 0 then mainbuf := gnewnum;
      eglob(oolag, mainbuf, 0);
      gpush(1)
   end else begin
      gframe(tlev);
      gmoveadr(low - jmpsize)
   end;
   grt('goto    ', 2, 0)
end;

{ procedure s as an argument: two words, its address and its static
  link }
procedure gprocarg(s: integer);
var
   x: item;
begin
   if syms[s].isformal then begin
      x.mode := mlocal;
      x.lev := syms[s].lev;
      x.adr := syms[s].adr + 2;
      x.typ := tint;
      x.pk := false;
      gload(x);
      x.mode := mlocal;
      x.lev := syms[s].lev;
      x.adr := syms[s].adr;
      gload(x)
   end else begin
      e1(oolap, syms[s].adr);
      gpush(1);
      if syms[s].lev > 0 then gframe(syms[s].lev) else gconst(0)
   end
end;

{ call the procedural parameter in slot adr of level l }
procedure gcallformal(l, adr, save, mark: integer; word: boolean);
var
   x: item;
   n: integer;
begin
   n := 2 * (rh - save);
   x.mode := mlocal;
   x.lev := l;
   x.adr := adr + 2;
   x.typ := tint;
   x.pk := false;
   gload(x);
   if word then n := n + 256;
   e1(oocalli, n);
   gaftercall(save, mark)
end;

{ pack and unpack: n elements from src to dst, of ss and ds bytes }
procedure gdojunk;
begin
   while junk > 0 do begin
      e0(oodrop);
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
      e1(oostl, gtempoff(t.adr));
      gpush(-1);
      if (junk > 0) and (src.mode in [mind, mreg]) and
         (dst.r = rh) and (src.r = rh - 2) then begin
         { unpack: the word left over lies between the two }
         e0(oodrop);
         gpush(-1);
         junk := junk - 1;
         dst.r := rh
      end;
      gtwo(src, dst);
      e1(ooldl, gtempoff(t.adr));
      gpush(1);
      e1(ooadi, 1);
      gconst(ss);
      gconst(ds);
      grt('pack    ', 5, 0);
      gdojunk
   end
end;

{ the set y (addressable) has no element outside lo..hi }
procedure gsetcheck(var y: item; lo, hi: integer);
var
   i: integer;
   wrong: boolean;
begin
   if rangecheck then
      if (setpend <> 0) and (y.mode = mtemp) and (y.adr = sett.adr) then
      begin
         setchk := true;
         setlo := lo;
         sethi := hi
      end else begin
         wrong := true;
         if iswaiting(y) then begin
            wrong := false;
            for i := 0 to setmax do
               if waitset[i] then
                  if (i < lo) or (i > hi) then wrong := true
         end;
         if wrong then begin
            gaddrcopy(y);
            gconst(lo);
            gconst(hi);
            grt('schk    ', 3, 0)
         end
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
      e1(oostl, gtempoff(t.adr));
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
      e1(ooldl, gtempoff(w.lev));
      gpush(1);
      x.r := rh;
      x.mode := mind
   end;
   gfield(x, off)
end;

{ a statement's label }
procedure glabelstmt(lab: integer);
begin
   glabel(lab)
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
