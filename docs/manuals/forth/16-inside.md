# Inside {#inside}

This chapter is for those who want to extend the kernel's side of things. A
program that uses what is said here works with this Forth only.

## Registers {#registers}

| Register | Holds |
|-------|------------------------|
| D | the top of the data stack |
| S | points to the rest of the data stack |
| U | points to the return stack |
| Y | the next cell of the definition that is running |
| X, W | free inside a word (W is the 6309's) |
| DP | 0: Forth's variables are in the first 256 bytes |

A definition is a list of cells, each the address of machine code. A word
ends with `jmp [,y++]`, which goes on with the next one.

## A word in memory {#headers}

| Bytes | |
|------|------------------------|
| 2 | the header of the word before it, 0 for the first |
| 1 | the length of the name; bit 7 is set in an immediate word, bit 6 while a word is being defined |
| 1-31 | the name, in capitals |
| ... | machine code: the execution token is its address |

A word that was made with `:` begins with a `jsr` of 3 bytes to the code that
all of them share, and then comes its list. `CREATE` makes a `jsr`, too, and then
come the data; so `>BODY` adds 3.

`LASTXT` ( -- addr )
:   A variable with the token of the newest definition.

`HEADER` ( c-addr u -- )
:   Makes a header at `HERE`, with nothing after it.

## Machine code {#machine-code}

There is no assembler, but with `HEADER` and `C,` short words can be made from
bytes. This one exchanges the two bytes of a cell:

```{.forth .run}
: CODE PARSE-NAME HEADER ;
HEX
CODE FLIP  1E C, 89 C,  6E C, B1 C,   \ exg a,b   jmp [,y++]
1234 FLIP U.
```

```{.output}
3412
```

A word may change X, CC, and W on a 6309. It must keep Y, U and DP.

## Memory maps {#maps}

From the top of the data memory downwards: the parameters of the command, the
data stack (256 bytes), the return stack (512), four line buffers of 130 bytes,
and the free room. `TOP @` is where that ends and `HERE` where it begins. `S0 @`
is the bottom of the data stack.

Nothing guards the borders between the stacks. The data stack grows
into the return stack, and that into the line buffers.
