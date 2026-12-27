   { crun/const.pas -- the constants of the generator for crun }
   maxint = 32767;     { an integer is 16 bits: this hides the host's
                         own maxint from the whole compiler }
   hdrsize = 6;        { a frame's header, from the frame pointer up;
                         then the arguments, the last one lowest, and
                         above them, of a routine in a routine, the
                         static link }
   cfcode = 1000;      { see gparword }
   offres = -8;        { frame: a function's result, 8 bytes }
   { storage the target decides; the front end lays out types with
     these }
   scalarsize = 2;     { integer, boolean, char, enumeration, subrange,
                         pointer }
   realsize = 8;       { real }
   setsize = 32;       { a set: 256 bits }
   filehdr = 22;       { a file variable's run-time state, before its
                         buffer: ../lib/rt/rt.h }
   tprec = 256;        { Turbo's; not used here }
   cpusym = 'cpu6309         ';
   extlen = 31;
   unitlen = 31;
   rtmax = 80;         { routines of the runtime one program uses }
   condmax = 50;       { and/or in brackets in and/or }
   litmax = 1000;      { bytes of constants under one number }
   txtmax = 256;       { a longer string is written from memory }
   jmpsize = 8;        { C's jmp_buf }
