# os9lang

Languages for NitrOS-9 Level 2 on the Tandy Color Computer 3, written for small
memory, for a 6309 and for a [6809](docs/6809.md). In order: a Forth, Pascal P-code, a BASIC, C, ISLISP, xBase, and COBOL.

- `forth/kernel.asm`: the Forth's kernel, direct threaded, with 16-bit cells.
  It runs at `$0100` in the process's data area.
- `forth/boot.asm`: the OS-9 module that puts it there.
- `forth/core.f`: the rest of the core words. `INCLUDE core.f` first.
- `forth/save.f`: `SAVE name` writes the whole loaded Forth as an OS-9 command;
  `' word TURNKEY name` writes a program that starts with that word,
  without the words that it cannot reach.
- `forth/overlay.f`: words in 8K blocks outside the process's 64K; see below.
- `forth/ovsave.f`: saving programs that have overlays.
- `forth/block.f`: blocks, 1K pages of source or data in an OS-9 file.
- `forth/edit.f`: a screen editor for them, in an overlay.
- `forth/double.f`, `forth/string.f`, `forth/file.f`: the standard's words for
  double numbers, strings and OS-9 files; INCLUDE what a program needs.
- `forth/system.f`: loads all of it and saves the command `forth`.
- `forth/stub.asm`: what starts a saved module.
- `tools/build.sh`: assembles `build/forth63`, and `build/9/forth63` for a 6809
  (lwasm, in the cmoc container).
- `tools/run.sh FRAMES FILE...`: runs Forth source under NitrOS-9 in VCC.
- `tools/test.sh`: runs all the tests; with `CPU=9` on a 6809.
- `tools/disk.sh [DISK]`: makes an OS-9 disk with the command `forth` on it.
- `tools/release.sh FOLDER`: makes the disks for a release, 160K and 720K.
- `tools/blocks.py`: turns text into blocks and back.

`pascal/` is the Pascal, `basic/` the BASIC, `c/` the C, which compiles itself on the CoCo, and `engine/` what
their P-code engines share. Each has a README of its own.
`islisp/` is an ISLISP, the small ISO standard Lisp: a prompt that compiles what is typed. Functions, closures, macros, all
special forms, conditions and handlers, integers of any size, floats, characters, strings, vectors, arrays, classes, generic
functions, streams, files, `format`, a garbage collector with 128K of cells; `compile-file`, `save-image`, pictures and sound.
`tools/release-islisp.sh FOLDER` makes the disks, `islisp/disk.txt` is their readme. See its [design](islisp/docs/design.md).

`xbase/` is a database language as dBASE III PLUS had it, with much of Clipper: the prompt with expressions, variables and dates, tables in `.dbf` files, programs, indexes, screens, memos, reports, labels, and locks for several users. See its [README](xbase/README.md) and [design](xbase/docs/design.md).

`cobol/` is a COBOL-85 with screens, reports and sorting, whose indexed files are xBase's tables. See its [README](cobol/README.md) and [design](cobol/docs/design.md). `sort/` is [`dsort`](sort/README.md), a command that sorts, merges, selects, sums, joins and splits files.

`docs/manuals/` has the reference manuals; those of Forth, BASIC, C, Pascal, COBOL and xBase are written. `tools/manual.py check basic` runs the examples of one under NitrOS-9 on both processors, `tools/manual.py referee basic` runs BASIC's in QBasic 1.1 itself (which you must have), and `tools/manual.py build basic` makes HTML and PDF with pandoc.

`tools/release-all.sh FOLDER` makes four 720K disks with all the languages (the third is Pascal, the fourth COBOL and `dsort`), which can be installed together on a larger disk: one `CMDS`, one `crun`
for C, ISLISP, Pascal, xBase and COBOL; and four for a CoCo with a 6809 (the last is BASIC and Forth). `tools/disks/` has their texts.

It needs Level 2, where a process's data starts at address 0.

## State

Of the Forth 2012 test suite, these sets run without an error: preliminary,
core, core plus, core extensions, exception, block,
double, string, file; on a 6809, too. Not there yet:
search order, floating point.

## Overlays

    OVERLAY SHAPES
    : HELPER ... ;            private
    : DRAW ... HELPER ... ;
    PUBLIC DRAW               callable from everywhere
    END-OVERLAY

Each overlay is an 8K block of the machine's memory, and overlays take turns in
the windows of the process's address space (`#WINDOWS`: 2, up to 4;
the command `forth` has 1, and more memory for the dictionary instead). A block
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

## Writing programs on the CoCo

On the disk from `tools/disk.sh`, in drive 1 and on an 80 column screen:

    chd /d1
    chx /d1/cmds
    forth
    1 EDIT        write in block 1 of the file "blocks"; Break saves and leaves
    1 LOAD        compile it
    1 LIST        show it

`USING file` and `CREATE-BLOCKS file` go to another file of blocks. In the
editor the arrows move; with Shift, left and right delete, down opens a line
and up removes one; Ctrl-down and Ctrl-up go to the next and the last block.

## Pascal

In `pascal/`: p7, an ISO 7185 Pascal, with a P-code of our own; see its README.

## BASIC

In `basic/`: `bc`, a compiler for QuickBASIC's language, and `brun`, which runs its
programs; see its README.

## Licence

MIT; see `LICENSE`.
