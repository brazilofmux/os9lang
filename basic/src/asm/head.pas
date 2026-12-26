{$E+}
program bcasm(output, src, obj);

{ bcasm -- BASIC's assembler: bc's P-code text into a program for brun.  It
  runs on the CoCo, and does what pascal/tools/pasm.py -B does: the same file
  comes out, byte for byte (tools/asmtest.sh).

  Usage: bcasm prog.p prog

  It is made like the Pascal's, pascal/src/asm, of which it uses arith.pas
  and fuse.pas: a routine at a time is read, made simpler, laid out
  and written to the file bytes, with its places that are not known yet in the
  file fixes; then a page at a time is put together.  What is different:

     The text is read twice, as the program's own part goes on after a SUB:
     the routines first, with everything that has an order of its own (DATA,
     storage), then the program.

     A routine that is too large for a page is cut into pieces, where the
     fewest branches cross.  A branch to another piece goes by way of a far
     at its own's end.

     If there is ON ERROR, a statement's begin is an instruction, stm, that
     has no bytes; a page ends with a table of them.

     Strings wait in the file lits, DATA in the file dats. }

const
