   { until final: }
   xlag = xc0;         { the address of static storage, and an offset }
   xstm = xc1;         { a statement: where RESUME goes, or 0; where RESUME
                         NEXT does, or 0, or -1: it is none; ERL }
   xref = xconb;       { a word that is known at the end: ref..., of what }

   mark = 256;         { added to an operation: reached; a long branch }
   word = 32767;       { the largest integer on the CoCo }
   pagesize = 7680;
   data0 = 1408;       { where static storage begins }
   headsize = 26;

   codemax = 5600;     { words of a routine's instructions }
   labmax = 560;       { its labels }
   linemax = 440;      { its source lines }
   rtnmax = 100;       { routines }
   statmax = 340;      { variables }
   edgemax = 600;      { calls: who calls whom }
   handmax = 30;       { labels of ON ERROR }
   restmax = 60;       { and of RESTORE }
   piecemax = 160;
   chunkmax = 40;      { 1.5K of DATA each }
   candmax = 400;      { places for a cut }
   viamax = 200;       { fars of a piece }
   pagemax = 40;
   stkmax = 60;
   gfix = 2000;        { kinds of fixes, see fix }
   refhp = 1;          { a handler's page, its place }
   refho = 2;
   refdp = 3;          { those of DATA }
   refdo = 4;
   refstk = 5;         { the size of the stack }
   atline = 4000;      { no fix: a line begins }
   hashmax = 63;

type
   octet = 0..255;
   text44 = packed array [1..44] of char;
   operlist = array [1..4] of integer;
   operands = packed array [1..4] of char;
   doublerec = packed record case boolean of
                  true: (r: real);
                  false: (b: packed array [0..7] of octet)
               end;

var
   src: text;
   obj: file of char;
   bytes, lits, dats: file of char;
   fixes, lines: file of integer;

   { the memory for a routine's instructions, and then for a page }
   m: record case boolean of
         true: (code: array [0..codemax] of integer);
         false: (page: packed array [0..pagesize] of char)
      end;
   top: integer;                          { the first free word in it }

   spec: packed array [0..127] of operands;
   words, opsize: packed array [0..127] of octet;
   isjump, isend: packed array [0..127] of boolean;
   varies: packed array [0..127] of boolean;      { its size: see room }

   nmnem: integer;                        { mnemonics and routines: }
   mnkey, mnnext, mncode: array [1..mnemax] of integer;
   mnhead: array [0..hashmax] of integer;

   nlab, nord: integer;                   { labels: }
   labid: array [1..labmax] of integer;   { its number, while reading; then
                                            its place in its piece }
   labvia: array [1..labmax] of integer;  { the next with that hash, while
                                            reading; then its far, or 0 }
   labpos, laborder: array [1..labmax] of integer;
   labout: packed array [1..labmax] of octet;     { a handler's, or 0 }
   labpiece: packed array [1..labmax] of octet;
   labpend: packed array [1..labmax] of boolean;
   labhead: array [0..hashmax] of integer;

   nline, line: integer;                  { the lines: from where on }
   lnpos, lnval: array [1..linemax] of integer;

   nrtn: integer;                         { routines: }
   pid, pnext, pframe, pedge, pdepth, pfirst: array [1..rtnmax] of integer;
   pstate: packed array [1..rtnmax] of octet;
   plibs: packed array [1..rtnmax] of octet;      { parts of brunlib: bits }
   phead: array [0..hashmax] of integer;
   cur: integer;                          { this one }
   recursive: boolean;

   npiece: integer;                       { pieces: }
   pcfrom: array [1..piecemax] of integer;        { where its code begins }
   pcsize, pcbase, pctab: array [1..piecemax] of integer;
   pcrtn, pcpage: packed array [1..piecemax] of octet;
   nvia, codeend: integer;                { this one's fars }
   vialab: array [1..viamax] of integer;

   nedge: integer;                        { the calls of each, then 0 }
   edge: array [1..edgemax] of integer;

   nstat: integer;                        { static storage: }
   gid, gnext, gsize, gadr, glist: array [1..statmax] of integer;
   galias: packed array [1..statmax] of boolean;  { an offset, gsize, in glist }
   ghead: array [0..hashmax] of integer;
   vfirst, vlast: integer;

   nhand: integer;                        { ON ERROR's: label, piece, place }
   hlab, hpiece, hoff: array [1..handmax] of integer;
   nrest: integer;                        { RESTORE's: label, chunk, place }
   rlab, rchunk, rplace: array [0..restmax] of integer;
   nchunk: integer;                       { DATA }
   chlen, chbase: array [1..chunkmax] of integer;
   chpage: packed array [1..chunkmax] of octet;

   litlen, stk: integer;
   npage: integer;
   pagelen, tablen: array [0..pagemax] of integer;
   txt: text44;                           { for wtext }
   done, marked, bigend: boolean;

{ ------------------------------------------------------------ errors }

procedure fail(e, n: integer);
begin
   write('bcasm: ');
   case e of
      1: write('too many instructions in the tables');
      2: write('too many SUBs and FUNCTIONs');
      3: write('too many variables');
      4: write('too many lines and jumps in a routine');
      5: write('a routine cannot be cut into pages');
      6: write('operand too large');
      7: write('bcasm is wrong about a size');
      8: write('too many calls');
      9: write('endp without proc');
      10: write('a label is missing');
      11: write('the main program, or a routine, is too large');
      13: write('a number was expected');
      14: write('no such instruction');
      15: write('an instruction outside a routine');
      16: write('too many lines in a routine');
      17: write('no such routine in the engine');
      18: write('an operand is missing');
      19: write('too many labels in ON ERROR');
      20: write('too many labels in RESTORE');
      21: write('an operand too many');
      22: write('too much DATA');
      23: write('a routine without its end');
      24: write('too many pages');
      25: write('the variables need too much memory');
      26: write('number too large');
      27: write('too many pieces');
      28: write('the compiler did not finish')
   end;
   if n <> 0 then write(', line ', n:1, ' of the program');
   writeln;
   halt(1)
end;

procedure full(e: integer);
begin
   fail(e, line)
end;

