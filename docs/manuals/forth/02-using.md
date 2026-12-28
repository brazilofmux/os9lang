# Using Forth {#using}

## Starting and leaving {#starting}

```
forth [#nnK] [words]
```

What follows on the command line is done first, as if it had been typed.
Then Forth reads its input. Here the first line is typed at the shell,
and the second at Forth's prompt:

```{.forth .run args="6 7 * ."}
8 .
```

```{.output}
42
8
```

`BYE` ( -- )
:   Leaves Forth and goes back to the shell. The blocks of memory that
    overlays took are given back to NitrOS-9.

The end of the input leaves Forth, too. The input may be a file, and the
output as well, as for any command of NitrOS-9:

```
forth <lines >results
```

An error in a file that is read this way does not end Forth. It goes on
with the next line.

## Break {#break}

The Break key stops a word that runs too long, at the next turn of any
loop, and Forth writes `Break` and is ready for the next line. The
stack is empty then. For the program it is an exception with the number
-28, which it can catch (chapter 9).

A word without a loop cannot be stopped; it ends by itself. While Forth
waits for a line, Break only gives a new one.

## Source files {#source-files}

A program is a text file, made with any editor, or it is kept in blocks,
for which Forth has an editor (chapter 12).

`INCLUDE` ( "name" -- )
:   Reads the file and does its lines as if they had been typed, but
    without an ` ok` for each.

`INCLUDED` ( c-addr u -- )
:   The same with the name as a text on the stack.

The file `hello.f` has these two lines:

```{.forth file="hello.f"}
: HELLO ." Hello from a file" CR ;
HELLO
```

Each of these lines writes the text once:

```{.forth .run}
INCLUDE hello.f
HELLO
S" hello.f" INCLUDED
```

```{.output}
Hello from a file
Hello from a file
Hello from a file
```

- A file may `INCLUDE` another, and that a third. A fourth level is
  refused with error -9.
- A line may have 128 characters. What a longer one has after them is
  read as the next line.
- A file that is not there gives error -38.
- An error in a file ends all files that are being read. What they
  defined before it stays.

```{.forth .run}
INCLUDE nothere.f
```

```{.output}
? error -38
```

```{.forth .hidden file="n1.f"}
.( one) INCLUDE n2.f .( back)
```

```{.forth .hidden file="n2.f"}
.( two) INCLUDE n3.f .( back)
```

```{.forth .hidden file="n3.f"}
.( three) INCLUDE n4.f .( back)
```

```{.forth .hidden file="n4.f"}
.( four)
```

```{.forth .hidden file="bad1.f"}
: KEPT 1 . ;
INCLUDE bad2.f
.( not reached)
```

```{.forth .hidden file="bad2.f"}
: KEPT2 2 . ;
NOWORD
.( nor this)
```

```{.forth .run .hidden}
INCLUDE n1.f
INCLUDE n2.f
INCLUDE bad1.f
KEPT KEPT2
```

```{.output}
onetwothree? error -9
twothreefourbackback
NOWORD ? error -13
1 2
```

## Memory {#memory}

```
0                  the kernel's variables
$0100              the kernel, then the dictionary: it grows upwards
HERE               the next free byte; PAD is 110 bytes above
...                free: UNUSED bytes
                   line buffers, return stack, data stack
$8000              the windows of overlays (chapter 14)
...                free, or the program itself
```

`UNUSED` ( -- u )
:   The bytes that are free for the dictionary. With `forth` just started
    these are nearly 14,000 on a 6309, and some 13,500 on a 6809.

`forth` has 32K for all this. That cannot be changed: its window begins
right above. More than 32K on the command line is an error, and less has
no effect:

```{.forth .run args="#40k"}
```

```{.output}
error 207
```

A Forth without overlays can have more. With `forth63`, `#nnK` says how
much; `core.f` takes about 3,400 bytes of that:

```{.forth .run cmd="forth63" args="#48k"}
INCLUDE core.f
UNUSED 30000 U> .
```

```{.output}
-1
```

Nothing guards the memory of the process itself. A word that writes to a
wrong address can spoil Forth, though not other processes.

## When Forth has gone wrong {#gone-wrong}

A word that spoils the return stack or Forth's own memory may end in
anything, also in a Forth that does not answer. If Break does not help,
the shell's `kill` from another window does. Save your source before you
try a word that writes to memory.
