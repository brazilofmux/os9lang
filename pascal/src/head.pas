program p7(output, src, obj, ulib);

{ p7 -- an ISO 7185 Pascal compiler for SLOW-32, written in ISO 7185
  Pascal.

  build.sh makes p7.pas from these parts, in this order, because Pascal
  wants each declaration before its use and ISO 7185 has no modules:

     head.pas       the program heading, the front end's constants
     sizes.pas      the sizes of the compiler's tables, or for p7 on the
                    CoCo itself sizes6309.pas
     s32/const.pas  the code generator's constants
     types.pas      the front end's types
     s32/type.pas   the code generator's types
     vars.pas       the front end's variables
     s32/var.pas    the code generator's variables
     scan.pas       errors, the scanner, the symbol table
     s32/gen.pas    the code generator
     parse.pas      the parser, and the bodies of compiler and p7

  A port to another machine replaces the four files under s32/.

  The source keeps to ISO 7185 level 0, and away from what FPC 3.2.2
  -Miso gets wrong: label 0, a comment closed by the other kind of
  closer, and a goto from a procedure into the main program.  That is
  why everything but the program parameters lives inside the procedure
  compiler: an error anywhere leaves by a goto to compiler's label 99.

  Usage: p7 prog.pas prog.s [units]
  (the listing and the messages go to output; units, a library of Turbo
  units' sources, read only when the program asks for it with the
  directive $UNITLIB) }

var
   src, obj: text;
   ulib: text;          { the library a Turbo unit is found in by name }

procedure compiler;

label
   99;

const
   setmax = 255;       { the largest set element }
   nkw = 35;           { reserved words }
   nerr = 133;          { error messages }
   hashmax = 63;       { hashes of names: 0..hashmax }
   turbo = false;      { Turbo Pascal's dialect is not for this target:
                         what depends on it is never reached, and the
                         assembler leaves it out }
