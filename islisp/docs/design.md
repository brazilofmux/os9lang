# ISLISP: the design

All seven steps (see the end) are built: `tools/build.sh`, `tools/test.sh`, `tools/pictest.sh`. Two measurements were made before anything else, in VCC (2026-12-26), as
everything rests on them; the figures of what is built are beside them.

ISLISP is the small ISO Lisp (ISO/IEC 13816): functions and variables are apart, integers have any size, there are classes with
generic functions, conditions and handlers, `format`. We work from the public domain draft 23.0 of the standard, 2007, 134 pages.
The aim is all of it, in a process of 64K, with a live prompt: what is typed is compiled at once and runs.

## Values

A value is a word of 16 bits.

    nnnnnnnn nnnnnnn1       an integer, -16384 to 16383
    bbbbcccc ccccccc0       a cell of 4 bytes: number c in block b of 16

So there are 128K of cells outside the program's 64K. What is in them goes by blocks, not by cells: a block has only pairs, or only
symbols, floats or other objects. A table with an entry for each first byte of a value says which block it is, or 0 if it has
no pairs. One look there tells whether a value is a pair and where it is.

- **A pair** is one cell, two values, nothing else: a list of 1,000 takes 4K.
- **A symbol** is 4 cells: name, function, value, properties; and what a call wants to know of the function (see below).
- **A float** is 2 cells, a `double`.
- **All else** is 2 cells: what it is, and up to 6 bytes. Integers with 31 bits and a sign are there entirely; characters need no cell (see Sequences).
- **What has a length** (strings, vectors, compiled functions, long integers) is in blocks of its own, as many as there are. Its object
  says where. Nobody else knows, so these can be moved together when room is short.

With 512K NitrOS-9 has 416K free. The program is larger than was planned, 183K; so some 160K are left when all 128K of cells are not in use, or 22 strings of 7,000 characters. What strings had
and nobody uses any more goes to cells when they need it, and the other way. A machine with 2 MB has a megabyte and more for strings and vectors,
but not more cells.

**To reach a cell** its block goes into a window for a moment, by the MMU's register, with interrupts masked; the system never sees it, as with
BASIC's large arrays. Unlike there nothing is put back: whoever wants a cell sets the window first. Measured, for each element of a list
of 1,000 scattered over four blocks:

| | cycles |
|---|---|
| in the program's own memory, nothing checked | 29 |
| in blocks, checked, `car` and `cdr` together | 73 |
| the same, `car` and `cdr` one by one | 123 |

A checked `car` is about 50 cycles.

## Code

A form is compiled to codes of a byte for a stack machine, as our other languages are. The compiler is a part of the program: there is no interpreter
beside it, so what is typed and what is loaded behave the same. A macro is run when the compiler meets it.

- D has the top of the stack, S the rest, U the frame, Y the next code; E is the page of the table, which leaves F for a cell's block.
- The code of the running function has a window, its constants before it. A call into another block changes that window as `crun` changes pages.
- Integers are added and compared in the codes; up to 31 bits and a sign without leaving the machine; what is longer, and floats, go to a routine.
- A variable that a closure takes along and that is set again is in a cell of its own; other variables are copied into the closure. The compiler knows which is which.
- A call at a function's end takes the place of its caller's frame, so a loop can be written as a recursion.
- `block`, `catch`, `tagbody`, `unwind-protect`, `dynamic-let` and, later, handlers are marks on the stack, in a chain.

How step 2 is made:

- A `return-from` or `go` that stays in its function, and out of forms with marks, is a jump. Only one from another function (a closure), or out of a `catch` or
  such, needs a mark; then the block has one, known by a fresh pair, so that an exit to a block that is left already is found out.
- An exit walks the marks from the newest. Dynamic variables get back their values, `unwind-protect`'s cleanup forms run, and marks on the way are no places to go to
  any more, as the standard wants it. An error is an exit to the prompt, so it does the same.
- C calls Lisp for a macro and for `eval`. Each such call keeps a `jmp_buf`, and an exit through it leaves C's functions, too.
- A dynamic variable has a symbol of its own beside the one with its name; its value is there, the older ones are in the marks.
- A call at a function's end moves its arguments over its caller's, if it calls a function of Lisp with a fixed number of arguments; else it is an ordinary call.
  In a `block` with a mark, a `catch` and so on there is no end, as the mark must go first.
- `defun` has no block of its own, and `defconstant`'s name can be a local variable's: both by the standard. Built-in functions and special forms cannot be defined again.

How step 3 is made:

- The active handler is the value of a dynamic variable without a name: a list, the newest first. `with-handler` is a `dynamic-let` of it, so every exit brings back
  the right one. While a handler runs the variable has the rest of the list, as the standard wants it. `ignore-errors` is a `catch` whose tag is in that list.
- A handler is called by C on top of what was running. `signal-condition` with something to continue leaves a mark, and `continue-condition` is an exit to it, which
  goes on as if the function had returned. A handler that returns has continued if that was possible; if not, the program ends.
- A condition is an object with a list: its class, two things that belong to the class, and what continuing means. Errors of our own have a number, too. All errors are
  in `src/texts.h`: text, class, the class that was expected. The texts (of functions, special forms and classes, too) are beside a function in a page of code, and take
  nothing of the program's memory.
- When memory is full there is one condition that was made at the start. When the stack is full a handler has 200 words more.
- BREAK is no condition: it ends a program whatever handlers there are, but the cleanup forms run.

A trial machine with 13 codes, functions found by way of their symbol, all checked: `(fib 20)` 7.3 seconds, which is 600 cycles for each call with its comparison and
three sums. That is half as fast as C's P-code, which checks nothing. It reads two cells for each call, the symbol and the function object; with
what is needed of the function in the symbol it will be one.

The machine as it is built, with that and with frames that remember their block (seconds in VCC, a 6309 at 1.79 MHz, without the start of 2.5 to 3.5 seconds, most of which is
the disk):

| | seconds |
|---|---|
| `(fib 20)`, 21,891 calls, 580 cycles each | 7.1 |
| `(tak 14 8 3)` and `(tak 12 8 4)` | 6.9 |
| 7 queens, all solutions, with lists | 6.9 |
| 1,000 random numbers made and sorted by merging | 6.5 |
| a loop that counts to 16,000: 200 cycles each time | 1.8 |
| a list of 10,000 | 4.5 |
| a loop as a function that calls itself at its end, 32,000 times: 560 cycles each | 10.0 |
| `throw` to a `catch`, 500 times: 4,300 cycles | 1.2 |
| `return-from` in the same function, 5,000 times, with the loop | 1.4 |
| `dynamic-let`, 2,000 times, with the loop | 0.9 |
| `(ignore-errors (car i))`, 300 times: an error and its end | 4.0 |
| `cerror`, a handler, `continue-condition`, 300 times | 9.4 |

**After 0.1** nine programs were looked at with a profile: where the 6309 is at each line of the screen. The machine was no problem, the calls from C function to C function were.
Seconds in VCC, all with the start:

| | 0.1 | now | |
|---|---|---|---|
| the start | 5.6 | 5.4 | |
| `fib` and `tak` | 22.9 | 22.4 | only the machine |
| lists: sorting, `assoc`, `append`, `mapcar` | 90.0 | 64.8 | |
| strings, character by character and in pieces | 32.3 | 15.1 | |
| methods, slots, errors handled | 52.8 | 32.9 | |
| `format` and `print` | 17.3 | 10.8 | |
| loading a program of 42 definitions | 23.1 | 16.2 | |
| the same with `compile-file` | 35.8 | 20.5 | |

- `crun` finds a page that is in a window by a table (`../../c/docs/design.md`).
- `fetch`, `store` and `cons` (`src/fetch.asm`) are in every page of code, so a call is a `bsr`, without a frame. The program did not grow by that: the calls are shorter.
- `char=` and the like, `eql`, `length`, `characterp`, `listp`, `integerp`, `numberp`, `symbolp` and `stringp` are done by the machine when nothing is unusual about the arguments;
  otherwise C does it, and says what is wrong. `tests/direct.lsp` compares both ways, as `funcall` still takes the other one.
- A stream is read in parts, not by the character: what is in the file's buffer, or the string. What was not used goes back, before an error, too. Output goes in longer pieces.
- After 0.2: the machine's table of its codes has addresses. When its page came up in another window, the table was made again; now only the upper bytes
  are changed. That is 1 to 4% where C and the machine take turns.
- Still slow, in milliseconds: a method with a `:before` 13, `create` with a value 12, an error and its handler 17.

- A function that is written in C costs about 2,500 cycles, ten times a code of the machine. `div`, `mod`, `set-car`, `set-cdr` became codes for that reason.
- Compiling: some 340 characters of source in a second. It was 110 at first. Most of the time went into calls from C into the machine, so what C does with
  many cells is one call now: a pair, a symbol looked up by name, a list searched, a list's length. `tools/pages.sh` puts what is
  called together into the same page.

## How it is made

With our C. The machine is one function in assembler, as `gfx.asm` is; reader, printer, compiler, numbers and the rest are C, in pages. The machine returns to C
when a code wants something slow, and is called again. Memory:

| | |
|---|---|
| `crun` | 8K |
| windows: the machine, its code, cells, C | 4 x 8K |
| Lisp's stack (4.4K), C's stack, marks for the collector, tables, buffers | 24K |

- C uses cells by small routines in assembler (`car`, `cons`), which cost more than the machine's own codes. So what runs often is in the machine or
  in Lisp; C has what is long and rare.
- The same C is built on the Mac, with the machine and the cells written in C again, simply. Values have 16 bits there, too, so both must print the same.
- What is best written in Lisp is; it is compiled when we build, and `islisp` loads the blocks as they were (an image, see below). `save-image` does that for a program.

## The collector

It marks and sweeps. Cells never move, so a word that only looks like a value does no harm, and the stacks, Lisp's and C's, are searched
without knowing what is what. The marks are bits in the program's memory, 4K for all cells; a block's marks are read to find free cells, so nothing is
swept at once. Then strings and vectors are moved together if there is a need. How long it takes must be measured in step 1: for 5,000 live cells
the estimate is half a second.

Measured: 1.7 seconds with a list of 10,000 pairs, strings and code moved together as well; 0.6 with nearly nothing. It took 2.6 with nearly nothing when marking was in C.
256 pairs are kept back for the reader and the compiler, so that after "no room" there can be a command that makes some. They are closed again before a program runs.
A handler for "no room" may use them, too.

One thing to know when changing it: a word that only looks like a value can bring back a cell that was free, with what it had long ago. For pairs and symbols that
does no harm. An object that says it is a function is believed only if its code says the same.

Another: when memory is full of one long list, nearly every word looks like one of its pairs, and holds the rest of it; the 300 bytes of C's stack once held 27,162 of
27,200 pairs. So C's stack is searched only where values can be (`cstacks` in `cells.c`), and the pairs kept back are cleared. What remains: a block goes to
another kind of cell only when it is empty. The Mac's addresses have such words, too: there a program may be told "no room" for a while after
memory was full, where the CoCo's goes on. After memory was full of pairs, a program that needs many closures may be told "no room" once although there are pairs.

## Numbers

- **An integer** is a value itself up to 14 bits and a sign, an object up to 31, and longer ones have digits of 16 bits in a block, up to 800 of them: 3,800
  figures, so 1000! can be had. Each integer has one form only, the shortest. A longer one is a `<storage-exhausted>`.
- Long division is Knuth's algorithm D. The loops over the digits are machine code, `src/bigs.asm`.
- **Comparing** an integer with a float is exact, nothing is rounded. A long integer as a float, and quotients and roots of long integers, are rounded once (below
  2.2e-308 maybe twice, then the last bit can be wrong).
- `(quotient 10 5)` and `(sqrt 4)` are integers, when they are exact. What is too large for a float is a `<floating-point-overflow>`; what is too small is 0, no error.
- There is no -0.0, as in our C. `exp`, `sin` and so on are those of C's `math.h`: the last figure can be wrong.

Measured as above, with the loop around it:

| | ms |
|---|---|
| `(+ y y)`, the result beyond 16,383 | 1.2 |
| `(* y y)`, floats | 5.7 |
| 200!, 375 figures | 2,800 |
| printing them | 1,000 |

Floats are `double` by the routines of `crunlib`, printed with as few digits as read back the same.

## Characters, strings, vectors, arrays

- A character is an address inside of one of the first symbols, where no symbol begins: 256 of them, as the CoCo has, no Unicode. They need no cell, `eq` compares them,
  and marking one marks a symbol that is there anyway.
- A string is its characters in a block, up to 8,188. A vector is words in a block, up to 4,094; a longer one is made of parts of 2,044, and so is an
  array with other than one dimension, which has a list of them, too. Up to 59,999 elements. More is a `<storage-exhausted>`.
- The collector follows vectors in vectors on the machine's stack 8 deep; what is deeper waits.
- `elt` and `aref` of a string or a vector in one piece, and storing there, are codes of the machine: 0.3 ms with the loop around. `aref` with two
  indices is a call of C: about 4 ms.
- `mapcar` and all others that call a function for each element are written in Lisp, as text in `texts.h` that is compiled when it is first wanted. When they were in C, each one that was
  inside of another took some of C's small stack, and a tree 60 deep was too much. Now it is Lisp's stack that says how deep.
- `(list a b c)` is compiled as three `cons`.
- An index that is too large, or too many of them, is a `<program-error>`, one below 0 a `<domain-error>`. `char-index` and `string-index` may start at
  the end of the string: the answer is `nil`. (Easy-ISLisp's suite wants an error there.)

## Classes and generic functions

- A class is a number, if it is built in, or an object: its slots, its precedence list, its name. An instance is a list, its class and the values of the slots, so
  one with 2 slots takes 20 bytes. Conditions look the same: a program can make classes below `<error>` and the others, give them slots, and methods for `report-condition`.
- `initialize-object` and `report-condition` are generic functions with a method of ours that nobody can replace. `create` is not open to methods; a class can only have the
  metaclass `<standard-class>`.
- A generic function keeps, for each combination of classes it was called with, which methods are to be called, in order. A new method makes it forget them.
- A method that uses `call-next-method` or `next-method-p` has one argument more, the methods after it and all arguments; the compiler sees whether it does. Others cost what a function does.
- With `:before` or `:after` methods, a small function in Lisp calls all of them, so nothing is on C's stack.
- The methods that `defclass` makes for slots are no code, only the slot's name.
- When the methods are known already, and the arguments that decide are instances, integers or pairs, the machine calls the first one itself, or gets the slot.

| | ms, with the loop around |
|---|---|
| a slot's value | 1.0 |
| `(g p n)`, a method for two classes | 1.7 |
| a method and `(call-next-method)` | 22 |
| `:before` and a method | 30 |
| `create`, 2 slots | 35 |

- The same method again takes the place of the old one, which is good at the prompt. `defclass` again makes a new class; what was made with the old one keeps that.

One fault that was found here had been there for long: after strings and codes were moved together, closures still had the old place of their code. Tests that collect from the start
do not see that, because nothing moves then: `tests/moved.lsp`, and the random programs now throw things away first.

## Streams

- All that is written goes through one buffer in C, which knows the column; then to the file, or to the string stream's pieces of 64 characters.
- The prompt and unhandled errors write to the screen, whatever `with-standard-output` says.
- Seven files can be open at once, each takes 257 bytes that C's stack does not have then. A stream that nobody has any more is closed by the collector, and when no place is left
  the collector runs.
- The only elements are characters and bytes of 8 bits. The three streams of the beginning cannot be closed.
- `open-output-file` makes a new file, `open-io-file` takes the one that is there. A file's name has 63 characters at most, a string in a program 2,000.
- On the CoCo a line of 12 characters takes 35 ms to `format`, 34 to `read`, 20 to `read-line`, and 37 to `read-char` one by one.
- After something was typed at the prompt, input functions begin with the next line.
- `~D` and the others are errors with the wrong thing, or with none; but in the text of a condition they are written as they are, as there must be no error in telling of one.
- An integer with more than some 3,000 figures can be too long for the radixes from 33 to 36.
- `get-internal-real-time` counts 60ths of a second since the start, from the system's clock; `get-internal-run-time` is the same, as NitrOS-9 does not say what a process used.
  `get-universal-time` is the time that the clock was set to, with no time zone.

Two faults that were found here were older. Pairs could take all blocks for cells, and then there was no room for a new symbol with 23,000 pairs free: now the collector runs before one of the
last blocks is given away, and pairs never get the last. And `append` took anything as its last argument.

## Images and compiled files

- **An image** (`src/image.c`) is all cells and blocks in a file: which kinds the blocks have, C's variables that are values, the marks, what is marked, in pieces of 256 bytes, and
  the strings and codes. Cells keep their numbers; only what has the number of a block of memory is corrected. It is the same file on the Mac and on the CoCo, and each reads the other's.
  `islisp` begins with `islisp.img`, from where the commands are, 16K; without it, it makes all that anew. From a floppy the prompt is there after 5.2 seconds, 3.5 of them
  for the program itself; without the image it was 7. C's `fread` was the slowest part of reading it, so the image has a buffer of its own.
- `(save-image "x.img" f)` collects first. It is an error inside of a catch, a handler or a binding, as they are on the stack and that is not in the image. Files are closed in it.
- A function's codes have 2,000 bytes at most, before as now; so has a form in a file.
- **A compiled file**: `(compile-file "x.lsp" "x.o")` runs a program form by form, as `load` does, and writes the codes of each, with the constants by name: symbols, functions of
  ours, classes. A symbol has a number in the file, so its name is there once. `load` knows such a file by its first byte. A file of 42 definitions takes 2 seconds instead of 11; to compile
  it takes 15. A constant that is in two forms is two things afterwards, as in the text; classes that a macro puts into a program itself are looked up by name when it is loaded.
- Both are only for the islisp that wrote them: they have a number that is made from the source.

## Pictures and sound

The functions of C's `graph.h` and `sound.h`, with their names (`src/draw.c`); a program that uses none of them pays 0.3 seconds at the start for the longer program. A piece of a picture is a string.
Coordinates go from -8000 to 8000, all else must be right or it is an error. An error that ends a program closes the picture first, or nobody could read it; at the prompt it stays.
`gpaint` needs 1,600 bytes from C, and gets the compiler's room for codes: from `malloc` they would be gone for C's stack for ever, and soon everything "goes too deep". A test found that.

## Is it right

- The verification suite of the standard's working group, as Easy-ISLisp has it: some 9,600 checks. It stays outside this repository. All of it on the Mac, and in parts
  at the same time in VCC. A part that we leave out is named here.
- What of that suite needs only steps 1 and 2 was tried: `block`, `control`, `cond`, `formeval`, `unwind`, `macro`, `list`, `pred`, `symbol`. After step 4 also
  `char`, `string`, `array`, `vector`, `seq`, `declare`, `number`. What differs: a million elements do not fit; `(convert nil <string>)` is "nil" here, not "NIL"; and some
  errors have another class, or floats that are too small are 0 without one. After step 5 `object` and `ilos`: what differs there is class names that only Easy-ISLisp has, and that it does not let
  a program `create` conditions.
- After step 6 all of its parts but those for Easy-ISLisp's own libraries and Unicode (`elixir`, `hiroi`, `matrix`, `noble`, `unicode`) and the `stress` programs, which only end without
  an error here: 9,649 checks are right, 350 differ, in the ways above; `stream`, `io`, `files` and `misc` all right. Left out are 8, with `sleep`, infinities and
  the like. Under NitrOS-9 each part gives what it gives on the Mac, but for the last digit of 35 results of `tan`, `sinh` and such. Its `$argc`, `$type` and `$predicate`, which
  Easy-ISLisp skips, were run on the Mac, too: 4,257 checks, 89 differ, mostly forms that were given something odd and names that were not defined.
- In step 7 it turned out that two files of the suite, `unwind` and `arvyy`, had been read but their tests never started. Run as a whole, `unwind` was right; `arvyy` found that a quasiquote
  did nothing inside of a vector. Now both are right, and a quasiquote makes one flat call instead of one inside of the other: 60 elements were too deep for C's stack.
- Random programs (`tools/randomlisp.py`), whose results a separate evaluator in Python knows, on the CoCo and on the Mac; the collector running at every
  allocation, and moving everything each time.
- Random programs with strings, vectors, arrays and lists that are in one another (`tools/randomseq.py`), in the same ways.
- Random classes and generic functions (`tools/randomobj.py`): which methods run, in which order, and what is in the slots, as Python has it by the rules of the standard.
- Random calls of `format` to strings and files (`tools/randomstream.py`), and what is read back.
- Every program of the tests is also run by `compile-file`, and then what that wrote, on both; and without the image.
- Pictures by chance (`tools/pictest.sh`): 8, dot for dot what C's library draws on the Mac. Sound was only called, and heard by nobody; C's tests have measured the same functions.
- All tests with 512K, too, not only with 2 MB; and the disk was started and used as its readme says.
- The examples of the [reference manual](../../docs/manuals/islisp/), on both processors (`tools/manual.py check islisp`), and those with one right answer in Easy-ISLisp, too. Writing it
  found: `funcall` took a symbol; a `|` in a symbol's name was written so that it could not be read; `parse-number` with more than 255 characters wrote over C's stack; a handler could never
  run for `this goes too deep`; `map-into` went wrong from element 16,384 on; `(convert '(1 . 2) <general-vector>)` forgot the 2; `compile-file` to its own source destroyed it; and now and then
  a float with 15 figures and no point got the exponent of the one written before.
- As always, no real machine until somebody tries.

## Steps

1. (Done, 2026-12-26.) Cells, collector, reader, printer; the machine; the compiler with `quote`, `if`, `let`, `setq`, `lambda`, `defun`, `defglobal`, `while`, small integers. The prompt.
   Then times: `fib`, `tak`, queens, sorting a list, the collector. If a design figure is wrong, it is changed here.
2. (Done, 2026-12-26.) All special forms but those of steps 3 and 5, macros, dynamic variables, non-local exits, tail calls.
3. (Done, 2026-12-26.) Conditions and handlers; errors with their classes. The prompt lives on after any of them.
4. (Done, 2026-12-26.) Integers of any size, floats, characters, strings, vectors, arrays, sequences.
5. (Done, 2026-12-26.) Classes, generic functions, methods.
6. (Done, 2026-12-26.) Streams, files, `format`. The whole suite.
7. (Done, 2026-12-26.) The image, `save-image`, compiled files; graphics and sound from C's library. The disk: `tools/release-islisp.sh`.
