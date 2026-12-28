# One runner for all?

A study, 2026-12-27; at the end is what has been built since. C, ISLISP and xBase run on `crun`; Pascal has `prun`, BASIC `brun`. Could `crun` run those, too?

## What they share

The start, the pages, the jump table and much arithmetic are the same source, in `engine/`. Of the instructions, by name:

| | |
|---|---|
| in all three | 57 |
| only in Pascal and BASIC | 31 |
| only in C and one of the two | 4 |
| only in Pascal | 33 |
| only in BASIC | 30 |
| only in C | 65, and those of its second table |

A table has room for 128, `crun` uses 126, and it had 3 bytes left of 7,680; `brun` has none. So adding all instructions to one runner is impossible. That is not needed, either.

## Pascal: change what the compiler writes, not the runner

`p7` and `c1` write nearly the same language for their assemblers. A script of 150 lines turned `p7`'s output into what `c2` reads; a small runtime was written in C. Four programs then ran on `crun` as it is, with the
right results. What fits without effort: a routine of the runtime gets its arguments in the order in which C passes them; both have 16-bit integers and IEEE reals of 8 bytes; the frames differ by one byte. A routine inside another gets the
frame around it as one more argument.

The profit is `c2n`: it makes native code of the same input. Seconds in VCC, for the whole program:

| | `prun` | `crun`, P-code | `crun`, native |
|---|---|---|---|
| sieve, 10 times | 48.0 | 71.2 | 16.1 |
| quicksort, a routine inside another, `var` | 50.0 | 69.7 | 23.0 |
| `fib(22)` | 14.4 | 12.0 | 6.7 |
| 8 queens with sets | 39.8 | 58.4 | 27.6 |

Indexes and `nil` are checked in all columns. Not in the prototype, but in `prun`: overflow of `+` and `-`, the ranges of sets and of `for`, and `mod` as ISO wants it for negative numbers.

- As P-code Pascal would be up to half slower than now, as an index needs four instructions for its check. Without checks it is 55.7 and 58.9: an instruction for an index could not bring more than that. So P-code on `crun` is only
  for what is seldom run; native code is the point.
- Native code takes about a third more room than P-code (quicksort 2,194 bytes for 1,649, with the lists for the linker).
- `crun` would need: sums that find an overflow, an index with its check, and a way for the library to report an error with its line. Perhaps 60 to 100 bytes (a guess). They are there if what finds the line of an error (257 bytes) moves into a
  file of its own, as BASIC did.
- With two codes left in the table, one instruction must lead to several, as `lop` does.
- Then Pascal also gets C's linker, so programs of several files, and could call C's library: pictures, sound, NitrOS-9's calls.

What is left to do for it: a new end of `p7` (`src/pcode/gen.pas`, 2,200 lines, or a translator behind it), the runtime (files, sets, conversions: 2,800 bytes of `prun` and 3K for reals), and `basic`, which is a Pascal program and uses twelve routines of
`prun` that no other has.

## BASIC: later, if at all

`brun` has 3,200 bytes that are BASIC's own: numbers, strings that move, their temporary ones, `ON ERROR`, programs in memory that stop and go on for `basic`. `brunlib` has 53K more. It has nothing to gain by another runner of P-code. Native code could be worth
it, but strings, errors and pages of `brunlib` would all have to be known to `c2n`.

## In which order

1. Room in `crun`: the finding of lines moves out. The versions stay as they are. *Done 2026-12-27: it is behind `crunlib`'s page and read over the program's data; 164 bytes are free.*
2. The instructions for checks, in `crun` and `c2n`; a new version of programs. *Done 2026-12-27: `rng addv subv mulv negv`, written by `c89 -g`, too. Programs are version 5; 60 bytes and one code are free. The
   prototype with them, so with overflow checked as well: sieve 65.0 as P-code and 14.2 native, quicksort 63.4 and 22.1, `fib` 14.1 and 6.8, queens 59.0 and 27.6. Still missing are the ranges of `for` and
   ISO's `mod`.*
3. The runtime, in C and assembler, tested by itself. *Done, 27 December 2026.* It is in `pascal/lib/rt`: files, `read` and
   `write`, sets, the heap, reals, conformant arrays and `goto` out of a procedure; `ops.asm` has what programs do most. Pascal's
   error messages are in the page behind `crunlib`. `pascal/tools/tocrun.py` makes C's input from the P-code that `p7` writes for
   `prun`, so the runtime could be tried with all tests before the compiler changes: `RUN=crunt tools/test.sh` (128 of 128 pass, in
   native code and in P-code). Reals are written as by `prun`, in 200 lines of different numbers and formats. Seconds, on the
   emulator, native code against `prun`: sieve 14.2 (48.0), queens 20.6 (39.8), writing and reading a text file 24.6 (28.1),
   `sin`, `exp` and the like 9.6 (20.4). **Slower still**: writing reals by 20 %, reading them by up to 17 %, and a small program
   starts 0.1 to 0.3 s later, because its file is larger (3,000 bytes at least; `prun`'s 700). `mathlib`'s functions are not
   needed any more: `crunlib` has them, and where the last digit differs it was the better one in all 7 cases of 520 numbers.
4. `p7` for `crun`, beside the one for `prun`, until all tests of Pascal pass with both and it is nowhere slower. *Built, 27 December 2026.* The compiler has a second generator, `pascal/src/crun`, which writes what `c2` and `c2n` read. On the CoCo `c89 -n prog.pas`
   compiles a program, with `p7n` in the place of `c1` and `CC/p7lib` in that of C's library. The tests pass in native code and in P-code, and for
   each of the 132 test programs `p7n`, `c2n` and `c3` make the same files on the CoCo as here (`RUN=crun tools/selftest.sh`). Random
   programs (`tools/random.sh`) do the same on both runners, run-time errors included. Seconds, on the emulator:

   | | `prun` | `crun`, native |
   |---|---|---|
   | sieve, 10 times | 48.0 | 14.2 |
   | 8 queens with sets | 39.8 | 6.4 |
   | sine wave | 4.0 | 2.5 |
   | words of a file | 1.1 | 1.4 |
   | writing many reals in 14 formats | 33.1 | 16.5 |
   | reading reals | 4.0 | 3.0 |
   | compile queens (57 lines) | 21.6 | 19.7 |
   | compile words | 20.2 | 22.0 |
   | compile wave, with `sin` | 38.1 | 18.2 |
   | compile a random program of 791 lines | 326.9 | 191.9 |

   **Slower still**: only very small programs, by a few tenths of a second to start, as more must be loaded, and by up to two seconds to compile. Reals
   gained by `engine/dec4.asm`: `crunlib` turns long numbers into text and back with four digits in a word. `p7n` has 203K, `p7` 124K; 100 of its
   541 routines take 98 % of its time, and only these are native code.
   A limit: `c2` and `c2n` on the CoCo took 1,500 instructions for one routine. The largest in the examples and tests has 1,327, but some in random
   programs have 2,000 and more, and so have three of `p7`'s own. Since the evening of 27 December 2026 it is about 3,000: an instruction in the
   table has 9 bytes, not 14 or 16, which gives 2,000 in 40K; and if that is too few, `c89` calls `c2` once more with 48K, which is slower. `c2` and `c2n`
   make the same of all of `p7` there as here. In P-code a routine must fit in a page of 7.5K
   as with `prun`, whose P-code is denser, so one that just fits there may be refused.
5. Only then `basic` and the end of `prun`. *`basic`, 27 December 2026*: it, `bc` and `bcasm` are compiled by `p7n` and run on `crun`. `prun`'s twelve
   routines for `basic` are now 1,400 bytes of the runtime (`pascal/lib/rt/basic.c`), so `crun` did not have to change. The tests give what
   they gave before, and `bc` and `bcasm` write the same files on the CoCo as here for all 149. Seconds, on the emulator, for a game of 211 lines:

   | | `prun` | `crun`, partly native |
   |---|---|---|
   | `basic`: start | 3.9 | 4.2 |
   | `LOAD` | 98.8 | 43.4 |
   | `LOAD`, `RUN`, a new `DIM`, `RUN` | 201.8 | 89.9 |
   | `bc`'s compiler | 63.0 | 30.3 |
   | its assembler | 13.0 | 9.9 |
   | the command `bc`, with loading both | 87.2 | 50.4 |
   | `bc sales`, 34 lines | 20.6 | 20.6 |

   The price is memory: `basic` takes 4 or 5 blocks more, so on 512K the very largest programs (more than 50K of text) do not run from `basic` any more.
   Pascal's files got faster on the way: the usual cases of `f^`, `get` and `put` are short machine code.
   *`pc`, 27 December 2026*: it is `c89` under another name (`c/engine/cc.asm`): `pc prog` does what `c89 -n prog.pas` does. `prun` and the P-code for it
   are on no disk any more; they stay in `pascal/` to compare with (`tools/random.sh`).
   *Messages, 27 December 2026*: a run-time error says as exactly as with `prun` what it was (`pascal/tools/errors.sh`: 45 errors, each on both). `crun` has one
   instruction, `rng`, for the index of an array and for a value; `c2` writes among the lines of the program's file which one it was, and only what
   reports errors, behind `crunlib`'s page, reads that. So `crun` did not change, and old and new programs, `crun` and `crunlib` go together.
   *Small programs, 27 December 2026*: `pc hello` takes 14.4 s, 15.0 before, and 10.8 with `prun`. Where they go: 3.4 s to load `p7n` (21 pages, 0.15 s each;
   `p7` had 124K, `p7n` has 201K), 0.7 for `c2n`, 0.5 for `c3`; and more than half of `c3`'s 5 s is NitrOS-9 opening, making and writing files. Tried and not
   better: fewer routines of `p7n` in native code (`hello` 0.3 s slower with 50 of the 100, the program of 791 lines 6 s). Loading a page only when it is
   needed would save 0.9 s at most, and the disk would have to stay in its drive.

If 4 shows that it is not better, 1 and 2 are useful for C all the same: `c89 -g` checks sums and indexes.
