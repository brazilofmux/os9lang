# os9lang

Languages for NitrOS-9 Level 2 on the 6309 (Tandy Color Computer 3), written
for small memory. In order: a Forth, Pascal P-code, a BASIC, and C.

- `forth/kernel.asm`: the Forth's kernel, direct threaded, with 16-bit cells.
  It runs at `$0100` in the process's data area.
- `forth/boot.asm`: the OS-9 module that puts it there.
- `forth/core.f`: the rest of the core words. `INCLUDE core.f` first.
- `forth/save.f`: `SAVE name` writes the whole loaded Forth as an OS-9 command;
  `' word TURNKEY name` writes a program that starts with that word.
- `forth/overlay.f`: words in 8K blocks outside the process's 64K; see below.
- `forth/ovsave.f`: saving programs that have overlays.
- `forth/stub.asm`: what starts a saved module.
- `tools/build.sh`: assembles `build/forth63` (lwasm, in the cmoc container).
- `tools/run.sh FRAMES FILE...`: runs Forth source under NitrOS-9 in VCC.
- `tools/test.sh`: runs all the tests.

It needs a 6309 and Level 2, where a process's data starts at address 0.

## State

Of the Forth 2012 test suite, these sets run without an error: preliminary,
core, core plus, core extensions, exception. Not there yet: double numbers,
strings, files, search order, floating point; blocks
and an editor. A saved program still carries the
whole Forth with it.

## Overlays

    OVERLAY SHAPES
    : HELPER ... ;            private
    : DRAW ... HELPER ... ;
    PUBLIC DRAW               callable from everywhere
    END-OVERLAY

Each overlay is an 8K block of the machine's memory, and overlays take turns in
the windows of the process's address space (`#WINDOWS`: 2, up to 4). A block
stays in its window until another one needs it. Measured in VCC, in cycles:

| Call | About |
|---|---|
| an ordinary word | 45 |
| an overlay's word, its block in the window | 260 |
| the same, its block not there | 2,800 |

Overlays that call each other often should have different windows. Give another
overlay numbers or resident addresses, not an address in this one. `n IN-WINDOW` before
`OVERLAY` chooses the window.

With `ovsave.f` loaded, `SAVE name` and `TURNKEY name` write the overlays to
`name.ovl` beside the program, which needs it there, in the execution
directory, when it starts. Don't give such a program more memory with `#nnK`:
the windows are at the addresses right above its data.

The blocks go back to OS-9 at `BYE`, and after an error or the Break key in a
saved program. If the process is killed outright, they stay taken until a reset.

## The Break key

Break stops any loop and returns to the prompt (`-28 THROW`, so a program can
catch it). `BYE`, or the end of the input, leaves the Forth.
