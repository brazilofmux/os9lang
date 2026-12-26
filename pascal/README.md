# Pascal: p7 for NitrOS-9

p7, an ISO 7185 Pascal compiler, making P-code for the 6309 (`docs/pcode.md`),
and `prun`, which runs it. For now p7 itself runs on the Mac or Linux and the
programs run on the CoCo.

    tools/build.sh                     build/p7 and build/prun (needs Free Pascal, podman)
    build/p7 prog.pas prog.p           compile
    tools/pasm.py -l prog.p prog       assemble
    prun prog                          on the CoCo
    tools/test.sh [NAME ...]           compile and run the tests in VCC

Works: integers (16 bits), booleans, characters, enumerations, subranges,
arrays, strings, records, sets, pointers, all statements, nested procedures and
functions, `goto` out of them, code larger than memory (paged), writing to `output`. Not yet: reals, reading, files, conformant
arrays, Turbo Pascal's extensions, and p7
itself on the CoCo. What is missing is refused when a program is compiled or
assembled.
