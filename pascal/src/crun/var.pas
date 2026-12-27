   { crun/var.pas -- the variables of the generator for crun }
   rh: integer;        { words on the evaluation stack }
   labcnt: integer;    { jumps' labels made }
   numcnt: integer;    { numbers given to routines and storage }
   pc: integer;        { instructions made }
   poshi, poslo: integer;   { bytes written: 32768 poshi + poslo }
   depth: integer;     { bytes of temporaries in use, below the frame's
                         variables }
   maxdepth: integer;  { the most this block has used }
   curframe: integer;  { the bytes of the block's variables }
   curnw: integer;     { the block's argument words }
   lastline: integer;  { the source line last written }
   stdlab: array [1..2] of integer;   { input and output }
   stdsize: integer;
   junk: integer;      { words left under pack's or unpack's }
   usesreal: boolean;  { this block calls the engine's arithmetic for
                         reals }
   confs: integer;     { value conformant arrays it copied }
   nrt: integer;       { the runtime's routines used so far }
   rtname: array [1..rtmax] of opname;
   rtnum: array [1..rtmax] of integer;
   { a condition that is not a value on the stack yet, but counted as
     one: the comparison to make, or 0 when a boolean is there; and the
     labels to which jumps go that know already }
   cpend: boolean;
   cop, nfalse, ntrue: integer;
   lfalse, ltrue: array [1..condmax] of integer;
   { constants: the number they are under in this block (0: none yet),
     and how many bytes }
   litnum, litlen: integer;
   realoff: array [1..realmax] of integer;
   { the last constant set or string, of waitlen bytes, when it is not
     written yet: perhaps nothing needs it as data }
   waiting, waitstr: boolean;
   waitlen: integer;
   waitset: setbits;
   waitbuf: packed array [1..strmax] of char;
   txtnum: integer;    { txtmax bytes for strings that are written }
   { a set of one element, see setmake }
   setpend, setlo, sethi: integer;
   setempty, setminus, setchk: boolean;
   setx, sett: item;
   { labels which a goto in an inner routine goes to }
   labtarget: array [1..labmax] of boolean;
   mainbuf: integer;   { the number of the program block's jmp_buf }
