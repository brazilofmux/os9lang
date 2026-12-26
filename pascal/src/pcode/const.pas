   { pcode/const.pas -- the P-code generator's constants }
   maxint = 32767;     { an integer is 16 bits: this hides the host's
                         own maxint from the whole compiler }
   hdrsize = 7;        { a frame's header, from the frame pointer up: the
                         caller's frame pointer, the page and the place to
                         return to, the static link; then the
                         arguments }
   cfcode = 1000;      { see gparword }
   offres = -8;        { frame: a function's result, 8 bytes }
   { storage the target decides; the front end lays out types with
     these }
   scalarsize = 2;     { integer, boolean, char, enumeration, subrange,
                         pointer }
   realsize = 8;       { real }
   setsize = 32;       { a set: 256 bits }
   filehdr = 20;       { a file variable's run-time state, before its
                         buffer }
   tprec = 256;        { Turbo's; not used here }
   cpusym = 'cpu6309         ';
   extlen = 31;
   unitlen = 31;
