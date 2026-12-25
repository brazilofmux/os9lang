# os9lang

Languages for NitrOS-9 Level 2 on the 6309 (Tandy Color Computer 3), written
for small memory. In order: a Forth, Pascal P-code, a BASIC, and C.

- `forth/kernel.asm`: the Forth's kernel, direct threaded, with 16-bit cells.
  It runs at `$0100` in the process's data area.
- `forth/boot.asm`: the OS-9 module that puts it there.
- `forth/core.f`: the rest of the core words. `INCLUDE core.f` first.
- `forth/save.f`: `SAVE name` writes the whole loaded Forth as an OS-9 command;
  `' word TURNKEY name` writes a program that starts with that word.
- `forth/stub.asm`: what starts a saved module.
- `tools/build.sh`: assembles `build/forth63` (lwasm, in the cmoc container).
- `tools/run.sh FRAMES FILE...`: runs Forth source under NitrOS-9 in VCC.
- `tools/test.sh`: runs all the tests.

It needs a 6309 and Level 2, where a process's data starts at address 0.

## State

Of the Forth 2012 test suite, these sets run without an error: preliminary,
core, core plus, core extensions, exception. Not there yet: double numbers,
strings, files, search order, floating point; code in
mapped memory blocks; blocks and an editor. A saved program still carries the
whole Forth with it.
