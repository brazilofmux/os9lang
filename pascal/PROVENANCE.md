# Provenance

`src/head.pas`, `types.pas`, `vars.pas`, `scan.pas` and `parse.pas` are p7's
front end, unchanged, and `tests/` its tests, from the SLOW-32 tree
(`pascal/`, published in slow32-public) at commit
`12016cd5` on 2026-12-25. Fixes to them belong there first. One was made
here: `parse.pas` gives a block's statement sequences back at its end, so that a small table is enough for a
long program (December 2026). The real
constants' routines in `src/pcode/gen.pas` are p7's too; the rest of
`src/pcode/`, `engine/` and `tools/` are new here, as are the tests'
`.pas16` and `.exp16` files, for 16-bit integers.

`lib/math.pas` has the methods and constants of Sun's fdlibm; its notice is in
that file.
