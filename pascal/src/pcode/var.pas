   { pcode/var.pas -- the P-code generator's variables }
   rh: integer;        { words on the evaluation stack }
   labcnt: integer;    { labels made }
   pc: integer;        { only counted: the assembler sizes the code }
   depth: integer;     { bytes of temporaries in use, below the frame's
                         variables }
   maxdepth: integer;  { the most this block has used: its frame's size
                         is told to the assembler at its end }
   curframe: integer;  { the bytes of the block's variables }
   curnw: integer;     { the block's argument words }
   lastline: integer;  { the source line last told to the assembler }
   stdlab: array [1..2] of integer;   { input and output }
   stdsize: integer;
   quietdata: boolean;
   curdyn: integer;    { the frame word with the stack pointer below the
                         copies of value conformant arrays; 0: none }
   junk: integer;      { words left under pack's or unpack's }
