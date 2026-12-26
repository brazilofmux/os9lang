{ ----------------------------------------------------- lines in the store }

{ lflag: 1: it is not compiled; 2: it needs or leaves statements that are not ended;
  4: it declares something; 8: it ends in a procedure or a TYPE; 16: it has code in a
  procedure; 32: DATA; 64: perhaps ON ERROR; 128: it begins in a procedure }

{ may this line have an ON ERROR? As prescan sees it }
function rro: boolean;
var i: integer; yes: boolean;
begin
   yes := false;
   for i := 3 to llen - 2 do
      if caps[i] = 'R' then if caps[i - 1] = 'R' then
         if (caps[i + 1] = 'O') and (caps[i + 2] = 'R') and (caps[i - 2] = 'E') then yes := true;
   rro := yes
end;

{ the record of line i is not needed any more }
procedure gone(i: integer);
begin
   if lblk[i] > 0 then begin
      gethead(i);
      sdead[lblk[i]] := sdead[lblk[i]] + recsize; lblk[i] := 0
   end
end;

{ line li, just compiled if good, goes to the store: line has its text }
procedure keep(good: boolean);
var
   i, f, n, b, at, k, nc, nf, nd, ns, ni, no, nx, was, dead: integer;
   hs: header;

procedure bit(yes: boolean; v: integer);
begin
   if yes then f := f + v
end;

{ a statement not ended }
procedure state(b: block; top, exit, const1: integer);
begin
   hdput(0, ord(b)); hdput(2, top); hdput(4, exit); hdput(6, const1)
end;

begin
   ltext := llen;
   if good then begin
      lcur := startcur;
      nin := nest0 - floor;
      nout := nest - floor
   end else begin
      for i := 1 to 2 do begin
         csize[i] := 0;
         nfix[i] := 0;
         ndef[i] := 0;
         nst[i] := 0;
         tabs[i] := 0
      end;
      ncode := 0;
      afix := 0;
      adef := 0;
      ast := 0;
      ndat := 0;
      nin := 0;
      nout := 0;
      lcur := 0;
      tail := -1
   end;
   f := 0;
   bit(not good, 1);
   bit(nin + nout > 0, 2);
   bit(good and declaring, 4);
   bit(good and ((cur > 0) or (intype > 0)), 8);
   bit((csize[2] > 0) or (ndef[2] > 0), 16);
   bit(ndat > 0, 32);
   bit(rro, 64);
   bit(good and (startcur > 0), 128);
   n := recsize;
   puthead;
   hs := hd;                              { gone and blockfor look at others }
   nc := ncode;
   nf := afix;
   nd := adef;
   ns := ast;
   ni := nin;
   no := nout;
   nx := ndat;
   was := lblk[li];
   if was > 0 then dead := sdead[was];
   gone(li);
   b := 0;
   if n <= blksize then b := blockfor(n);
   if b = 0 then begin                    { it stays as it was }
      nomemory := true;
      dirty := true;
      lblk[li] := was;
      if was > 0 then sdead[was] := dead
   end else begin
      k := sblk[b];
      at := sused[b];
      lblk[li] := b;
      loff[li] := at;
      lflag[li] := f;
      sused[b] := at + n;
      blkput(k, at, hs[0], 0, headlen);
      at := at + headlen;
      blkput(k, at, fixes[1], 0, 5 * nf);
      at := at + 5 * nf;
      blkput(k, at, dfs[1], 0, 5 * nd);
      at := at + 5 * nd;
      blkput(k, at, sts[1], 0, 10 * ns);
      at := at + 10 * ns;
      blkput(k, at, w.cb[0], 0, nc);
      at := at + nc;
      blkput(k, at, line[1], 0, llen);
      at := at + llen;
      blkput(k, at, dat[1], 0, nx);
      at := at + nx;
      for i := floor + 1 to floor + ni do begin
         state(ikind[i], itop[i], iexit[i], iconst[i]);
         blkput(k, at, hd[0], 0, inlen);
         at := at + inlen
      end;
      for i := floor + 1 to floor + no do begin
         state(bkind[i], btop[i], bexit[i], bconst[i]);
         hdput(8, bvar[i]); hdput(10, blim[i]); hdput(12, bstep[i]);
         hdput(14, bfrom[i]); hdput(16, ord(bty[i]));
         blkput(k, at, hd[0], 0, outlen);
         at := at + outlen
      end
   end
end;

{ the kinds of numbers }
function blockof(n: integer): block;
var b: block;
begin b := bif; while ord(b) < n do b := succ(b); blockof := b end;

{ what line i does to the statements that are not ended, as far as it is known; false if
  that needs others than there are now }
function replayed(i: integer; exactly: boolean): boolean;
var
   k, j, b, at: integer;
   same: boolean;
begin
   gethead(i);
   b := sblk[lblk[i]];
   at := loff[i] + atnest;
   same := nest >= nin;
   if same then begin
      k := nest - nin;
      for j := k + 1 to nest do begin
         if exactly and same then begin
            blkget(b, at, hd[0], 0, inlen);
            same := (hdget(0) = ord(bkind[j])) and (hdget(2) = btop[j]) and
                    (hdget(4) = bexit[j]) and (hdget(6) = bconst[j])
         end;
         at := at + inlen
      end
   end;
   if same then begin
      nest := k;
      for j := 1 to nout do begin
         nest := nest + 1;
         blkget(b, at, hd[0], 0, outlen);
         at := at + outlen;
         bkind[nest] := blockof(hdget(0)); btop[nest] := hdget(2);
         bexit[nest] := hdget(4); bconst[nest] := hdget(6);
         bvar[nest] := hdget(8); blim[nest] := hdget(10); bstep[nest] := hdget(12);
         bfrom[nest] := hdget(14); bty[nest] := kind(hdget(16))
      end
   end;
   replayed := same
end;

{ the first line from key k on }
function lineat(k: integer): integer;
var
   lo, hi, mid: integer;
begin
   lo := 1;
   hi := nl + 1;
   while lo < hi do begin
      mid := (lo + hi) div 2;
      if lkey[mid] < k then lo := mid + 1 else hi := mid
   end;
   lineat := lo
end;

{ does it begin a SUB or a FUNCTION? Those must be known before all else, so RUN compiles }
function procline: boolean;
var i: integer;
begin
   i := 1;
   while (i < llen) and (line[i] = ' ') do i := i + 1;
   procline := false;
   if i + 4 <= llen then
      if caps[i] = 'S' then procline := (caps[i + 1] = 'U') and (caps[i + 2] = 'B') and (caps[i + 3] = ' ')
      else if caps[i] = 'F' then if i + 8 <= llen then
         procline := (caps[i + 1] = 'U') and (caps[i + 2] = 'N') and (caps[i + 3] = 'C') and
                     (caps[i + 4] = 'T') and (caps[i + 7] = 'N')
end;

{ line i goes from the list }
procedure dropped(i: integer);
var j: integer;
begin
   for j := i to nl - 1 do begin
      lkey[j] := lkey[j + 1]; lblk[j] := lblk[j + 1]; loff[j] := loff[j + 1];
      lflag[j] := lflag[j + 1]
   end;
   nl := nl - 1
end;

{ the text in line is line k's, or that goes if there is none.  busy: it can be
  compiled now }
procedure enterline(k: integer);
var
   i, j: integer;
   found, ok: boolean;
begin
   i := lineat(k);
   found := false;
   if i <= nl then found := lkey[i] = k;
   if found then begin
      if has(i, 4) or has(i, 8) or has(i, 128) then dirty := true;
      if has(i, 64) then begin
         nrro := nrro - 1;
         if nrro = 0 then dirty := true
      end
   end;
   if llen = 0 then begin
      if found then begin
         gone(i);
         dropped(i)
      end
   end
   else if not found and (nl = linesmax) then nomemory := true
   else begin
      if not found then begin
         for j := nl downto i do begin
            lkey[j + 1] := lkey[j]; lblk[j + 1] := lblk[j]; loff[j + 1] := loff[j];
            lflag[j + 1] := lflag[j]
         end;
         nl := nl + 1;
         lkey[i] := k; lblk[i] := 0; lflag[i] := 1
      end;
      if rro then begin
         nrro := nrro + 1;
         if not traps then if nl = 1 then traps := true else dirty := true
      end;
      if i > 1 then if has(i - 1, 8) then dirty := true;
      if (k <= defline) or procline then dirty := true;
      li := i; lineno := k; nest := 0; ok := not dirty;
      if ok then
         for j := 1 to i - 1 do
            if ok then if has(j, 2) then ok := replayed(j, false);
      lp := 1; told := false; nlit := 0; consting := false;
      busy := ok;
      if not ok then keep(false)
   end
end;

{ what is left of the last run goes }
procedure endchild; forward;

{ a new program }
procedure empty;
var i: integer;
begin
   endchild;
   for i := 1 to nblk do blkfree(sblk[i], 1);
   nblk := 0; cblk := 0; nl := 0;
   clear; pass := 2; gtop := data0; defline := minint; nrro := 0; dirty := false
end;

{ RUN has to compile all lines }
procedure restart;
begin
   endchild;                              { (its variables get other places) }
   dirty := true; clear; gtop := data0; defline := minint; nrro := 0;
   phase := scanning; li := 0
end;
