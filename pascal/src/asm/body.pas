   xlag = xc0;         { until final: the address of static storage, }
   xlap = xc1;         { and a routine's descriptor }
   mark = 256;         { added to an operation: reached; a long branch }
   word = 32767;       { the largest integer on the CoCo }
   pagesize = 7680;
   data0 = 1280;       { where static storage begins }
   libfirst = 20000;   { the numbers in mathlib begin after this }

   codemax = 5000;     { words of a routine's instructions }
   constmax = 1500;    { characters of its constants }
   labmax = 300;       { its labels }
   linemax = 300;      { its source lines }
   rtnmax = 200;       { routines }
   statmax = 450;      { variables and constants with static storage }
   edgemax = 1000;     { calls: who calls whom }
   gotomax = 30;       { labels that gotos leave a routine for }
   descmax = 40;       { routines that are parameters }
   mnemax = 170;       { mnemonics }
   pagemax = 40;
   stkmax = 60;
   gfix = 2000;        { kinds of fixes, see fix }
   hashmax = 63;

   kop = 0;            { kinds of mnemonics }
   krt = 1;
   krr = 2;
   kmath = 3;

type
   octet = 0..255;
   name = packed array [1..8] of char;
   text40 = packed array [1..40] of char;
   operlist = array [1..4] of integer;
   operands = packed array [1..4] of char;
   chain = packed array [0..hashmax] of octet;
   doublerec = packed record case boolean of
                  true: (r: real);
                  false: (b: packed array [0..7] of octet)
               end;

var
   src, mathlib: text;
   obj, reals: file of char;
   bytes, consts: file of char;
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

   nmnem: integer;                        { the mnemonics }
   mnname: array [1..mnemax] of name;
   mnnext, mnkind: packed array [1..mnemax] of octet;
   mncode: array [1..mnemax] of integer;
   mnhead: chain;
   blank: name;

   nlab, nord: integer;                   { labels: }
   labid, labpos, laboff: array [1..labmax] of integer;
   labnext, laborder: array [1..labmax] of integer;
   labout: packed array [1..labmax] of octet;     { a goto's, or 0 }
   labpend: packed array [1..labmax] of boolean;
   labhead: array [0..hashmax] of integer;

   nline, line: integer;                  { the lines: from where on }
   lnpos, lnval: array [1..linemax] of integer;

   nrtn, nproc: integer;                  { routines: }
   serial: integer;                       { this one's number, for grtn }
   pid, pnext, pframe, psize, pbase, pedge, pdepth, pdesc, porder:
      array [1..rtnmax] of integer;
   ppage, pstate: packed array [1..rtnmax] of octet;
   phead: array [0..hashmax] of integer;
   cur: integer;                          { this one }

   nedge: integer;                        { the calls of each, then 0; a
                                            descriptor's is negative }
   edge: array [1..edgemax] of integer;

   nstat: integer;                        { static storage: }
   gid, gnext, gsize, gadr, glist, grtn: array [1..statmax] of integer;
   ghead: array [0..hashmax] of integer;
   cfirst, clast, vfirst, vlast: integer; { constants, variables }
   ndesc: integer;                        { routines with descriptors }
   desc: array [1..descmax] of integer;

   ctop: integer;                         { this routine's constants }
   cbuf: packed array [1..constmax] of char;

   ngoto: integer;
   gotolab, gotortn, gotooff: array [1..gotomax] of integer;

   npage: integer;
   pagelen: array [0..pagemax] of integer;
   rradr: array [0..31] of integer;       { reals' own routines }
   txt: text40;                           { for wtext }
   done, usereal, math, bigend: boolean;

{ ------------------------------------------------------------ errors }

procedure fail(e, n: integer);
begin
   write('pasm: ');
   case e of
      1: write('too many mnemonics');
      2: write('too many routines');
      3: write('too much static storage');
      4: write('too many labels in a routine');
      5: write('the routine is too large for a page');
      6: write('operand too large');
      7: write('pasm is wrong about a size');
      8: write('too many calls');
      9: write('endp without proc');
      10: write('a label is missing');
      11: write('the routine is too large');
      12: write('a constant without data');
      13: write('a number was expected');
      14: write('no such instruction');
      15: write('an instruction outside a routine');
      16: write('too many lines in a routine');
      17: write('no such routine in the engine');
      18: write('an operand is missing');
      19: write('too many gotos out of routines');
      20: write('too many procedural parameters');
      21: write('an operand too many');
      22: write('the program is too large');
      23: write('a routine without its end');
      24: write('too many pages');
      25: write('the storage is too large');
      26: write('too many constants');
      27: write('the file reals is missing or wrong');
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

