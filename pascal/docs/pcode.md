# p7's P-code for the 6309

A stack machine, made for a 6309 in native mode and for OS-9's 64K of address
space. The parts of the engine that BASIC uses too are in `../engine/`. `engine/pcode.txt` lists the instructions; the assembler
(`tools/pasm.py`) and the engine's jump table are both made from it.

## The machine

- The evaluation stack holds 16-bit words. Its top is in D, the rest under S.
- Y is the next instruction, U the frame, and E the page of the jump table,
  so that going to the next instruction is `ldf ,y+` and `jmp [,w]`.
  Instruction codes are even, which leaves room for 128.
- Integers, booleans, characters and pointers are words. An element of a
  packed array of characters, booleans or small enumerations is a byte. A set
  is 32 bytes, element k at bit k mod 8 of byte k div 8.
- Integer overflow, indexes, subranges, nil and case are always checked.

## A frame, from U

| offset | what |
|---|---|
| 7 up | the arguments, the last one lowest |
| 5 | the static link: the frame of the routine around this one |
| 3 | where to go on in the caller, from the start of its page |
| 2 | the caller's page |
| 0 | the caller's frame |
| -8 | a function's result |
| below | variables, then temporaries |

A routine's code begins with the size of what is below U. Temporaries have
fixed places there, so making one takes no time. The caller pushes the
arguments, and `ret` takes them away.

A routine declared `external` (with `{$E+}`) is one of the engine's own: a call of it is `rt` and its
name (`blknew` to `myid` in `engine/pcode.txt`; `prun.asm` says what each does. `basic` used them; it runs on `crun` now, with `lib/rt/basic.c`). Its arguments are on the stack, the last one on top, and it takes them away. An element of a packed array may be a `var` argument here. `basic/tests/runner.pas`
has all that are meant for that.

## Pages

Code is in pages of 7.5K. The assembler cuts a routine that is bigger than a
page into pieces, each ending with a `far` to the next. Each
page is an 8K block of memory outside the program's 64K; its last 512 bytes
stay unused, because where the top block is mapped they are the hardware's.
Up to four are mapped at a
time (`MAXWIN` in the engine); a call or a return to a page that is not mapped
puts it in place of another one. So code may be larger than 64K, and it takes
at most 32K of the address space.

A string constant that is used at once (written, compared, assigned) is in the
code, after a `lac`, which gives its address there: the page stays mapped until
the next instructions have used it. Other constants are static data.

The assembler also fuses common sequences into one instruction, such as a
comparison with a constant and the jump after it (`jieq`), or an index and the
array's address (`ixg2`). `fuse` in `tools/pasm.py` has the list.

The routines for reals are not in the engine but in `engine/reals.asm`, 3K that
the assembler puts at the start of the data of a program that uses them. They
reach the engine through a few jumps that `rfix` fills in at the start.

Static storage, the heap and the stack share the program's own memory, from
$0500 up. A program gets at least 24K. It gets 16K of heap and stack beside its
static storage if that comes to no more than 40K in all, which leaves two
windows. If its longest chain of calls needs more (the assembler works that out,
counting a recursive routine once, and puts it in the file), it gets that. More
comes with the shell's `#nnK`, at the cost of windows.

A call to a page that is in no window costs about 2,600 cycles by way of the system's `F$ClrBlk` and `F$MapBlk`. So `prun`, as
`crun`, changes the block itself, in the process descriptor and the MMU, if at the start it finds all where NitrOS-9 has it; else it asks
the system. Measured in VCC (2026-12-26), compiling is 3 to 6% faster for small programs and 10 to 12% for large ones. `brun` still asks
the system: of 24 BASIC programs 23 spent less than 3% of their time on it, 21 of them less than 1%. The one that suffers, 16%,
draws with `DRAW` all the time.

`crun` also has a table that says at once which window has a page. Pascal and BASIC would gain little by it: a profile of `pc words` spends 0.8%
of its time in `setpage`, one of `bc picture` 2.4%, and a BASIC program with strings that fits in one page nothing.

## Conformant arrays

The arguments are the array's address, then each dimension's low and high
bound. A routine that has them by value copies them under its frame, and a
word in the frame says where the stack is after that, for labels (`setd`).

## Files

A file variable has 22 bytes of state before its element, and a 256-byte buffer
in the heap once it is open. A temporary file gets a place on the disk only when
its buffer is full, so small ones cost no path and no disk access; of the others
up to 13 can be open at once, as OS-9 gives a process 16 paths.

A name that begins with `@` is that of a file in the execution directory, for
`reset` and for prun's program.

An element that is a character, a boolean or a number in 0..255 takes one byte in
the file, so a `file of char` or `file of 0..255` can hold any OS-9 file. In the
variable it is a word, as everywhere: element size 1 means its low byte.

## Errors

An error's source line is found in a table at the end of the program's file,
read only when there is an error, so line numbers cost nothing otherwise.
