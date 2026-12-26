{$E+}
program pasm(output, src, obj, mathlib, reals);

{ pasm -- the assembler: p7's P-code text into a program for prun.  It
  runs on the CoCo, and does what tools/pasm.py does: the same file
  comes out, byte for byte (tools/selftest.sh).

  Usage: pasm prog.p prog mathlib reals

  mathlib and reals are build/mathlib.p, for sin and the like, and
  build/reals, the engine's arithmetic for reals; both are read only for
  programs that need them.

  There is no room for a whole program, so it is done by the routine:

     reading   each routine's instructions go into code, are simplified,
               fused into shorter ones and laid out, and go to the file
               bytes, with zeros for the addresses not known yet, and
               those places to the file fixes.  Constants go to consts.
     between   the routines that are used get a page each, the first
               with room; static storage gets its addresses.
     writing   a page at a time is read back, its addresses filled in.

  An instruction in code is a word for its operation, xnnn, and one for
  each operand.  While it is worked on it has the long form of those that
  have two; final picks the short ones.  A label is its index in the
  lab... arrays, a routine its index in p..., static storage in g... . }

const
