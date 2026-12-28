# Files and the terminal: stdio.h {#stdio}

## Streams {#streams}

`FILE`
:   The type of an open file. Programs have pointers to it.

`stdin`, `stdout`, `stderr`
:   What is typed, the screen, and the screen again for errors. The shell can send each to a file.

`EOF`
:   -1: the end of a file, or an error.

What is written waits in memory until there are 256 bytes, or a line has ended if it goes to a terminal or a pipe. What waits for `stdout` is written before
something is read from a terminal, so a question without `\n` is seen. A program that ends, also with `exit`, writes all that waits.

```{.c .run input="Ada; 36"}
char name[20];
int age;

printf("Name? ");
gets(name);
printf("Age? ");
scanf("%d", &age);
printf("%s, %d\n", name, age);
```

```{.output}
Name? Age? Ada, 36
```

(What is typed at a terminal is also seen there, of course; here it comes from a file.)

## Opening and closing {#open}

`fopen(`*name*`,` *mode*`)`
:   Opens a file; `NULL` if that is not possible, and then `errno` says why (section 14.2).

| Mode | |
|-----|------------------------|
| `"r"` | to be read; it must be there |
| `"w"` | to be written; one with this name goes |
| `"a"` | to be written, behind what is there; made if it is not there |
| `"r+"` `"w+"` `"a+"` | the same, but both read and written |

A `b` in the mode changes nothing: OS-9 has only one kind of file. 14 files can be open beside the three.

`fclose(`*f*`)`
:   Writes what waits, and closes the file. 0 if all went well.

`freopen(`*name*`,` *mode*`,` *f*`)`
:   Closes *f*, and opens another file as *f*.

`fflush(`*f*`)`
:   Writes what waits; with `NULL` that of all files. 0 if all went well.

`setvbuf(`*f*`,` *memory*`,` *mode*`,` *size*`)`
:   *mode*: `_IOFBF` writes when the memory is full, `_IOLBF` also at the end of each line. `_IONBF`, nothing waits, is the
    same as `_IOLBF` here. *memory* is used instead of the 256 bytes that the file has, unless it is `NULL`; more makes
    files faster.

`setbuf(`*f*`,` *memory*`)`
:   The same with `_IOFBF` and `BUFSIZ` bytes.

`remove(`*name*`)`, `rename(`*old*`,` *new*`)`
:   Delete a file, and give it another name. 0 if that was done. The file stays
    in its folder: *new* is a name without folders, or has the same ones. If there is a file that is called so, it is an error.

`tmpfile()`, `tmpnam(`*s*`)`
:   A new file, `"w+"`, that is deleted when the program ends, 8 at most; and a name that no file has, in *s* or in memory of its own if *s* is
    `NULL`. Both are for the data directory.

```{.c .run}
FILE *f = fopen("note", "w");

if (!f) { perror("note"); return 1; }
fprintf(f, "first\n");
fclose(f);
f = fopen("note", "a");
fputs("second\n", f);
fclose(f);
f = fopen("note", "r");
{
    char line[80];

    while (fgets(line, 80, f)) printf("read: %s", line);
}
fclose(f);
printf("%d\n", remove("note"));
if (!fopen("note", "r")) puts("it is gone");
```

```{.output}
read: first
read: second
0
it is gone
```

`size_t` and `NULL` (section 14.5) are here, too.

`BUFSIZ`, `FOPEN_MAX`, `FILENAME_MAX`, `L_tmpnam`, `TMP_MAX`
:   How many bytes `setbuf` wants, 256; how many files can be open, 14; and how long a file's name can be, 80, and one of `tmpnam`, 20; how many different ones
    that makes, 1000.

## Characters and lines {#getc}

`fgetc(`*f*`)`, `getc(`*f*`)`, `getchar()`
:   The next character, 0 to 255, or `EOF`; `getchar` from `stdin`. Keep it in an `int`: a `char` cannot have both 255 and -1.

`fputc(`*c*`,` *f*`)`, `putc(`*c*`,` *f*`)`, `putchar(`*c*`)`
:   Write a character; `putchar` to `stdout`.

`ungetc(`*c*`,` *f*`)`
:   Puts a character back: it is read next. One is always possible.

`fgets(`*s*`,` *n*`,` *f*`)`
:   Reads a line into *s*, with its `\n`, but at most *n* - 1 characters; then the rest comes the next time. `NULL` at the end of the file.

`gets(`*s*`)`
:   Reads a line from `stdin`, without its `\n`. It does not know how large *s* is, so it is not safe.

`fputs(`*s*`,` *f*`)`, `puts(`*s*`)`
:   Write a string; `puts` to `stdout`, with a `\n` behind it.

```{.c .run input="two words; 12+30"}
int c, a, b;

while ((c = getchar()) != '\n') putchar(toupper(c));
putchar('\n');
a = b = 0;
while (isdigit(c = getchar())) a = a * 10 + c - '0';
ungetc(c, stdin);
if (getchar() == '+') scanf("%d", &b);
printf("%d\n", a + b);
```

```{.output}
TWO WORDS
42
```

## Blocks and places {#fread}

`fread(`*p*`,` *size*`,` *n*`,` *f*`)`, `fwrite(`*p*`,` *size*`,` *n*`,` *f*`)`
:   Read or write *n* things of *size* bytes. The result is how many it was. All together must be less than 32768 bytes.

`fseek(`*f*`,` *at*`,` *from*`)`
:   The next byte is number *at*, a `long`, counted as *from* says. 0 if that is possible.

`SEEK_SET`, `SEEK_CUR`, `SEEK_END`
:   For *from*: from the beginning, from here, or from the end, where *at* is then mostly negative.

`ftell(`*f*`)`, `rewind(`*f*`)`
:   Where it is, a `long`; and back to the beginning.

`fgetpos(`*f*`,` *&at*`)`, `fsetpos(`*f*`,` *&at*`)`
:   The same with a variable of the type `fpos_t`.

In a file that is both read and written there must be an `fseek`, or one of its relatives, between the two.

```{.c .run}
struct part { int number; char name[10]; } p, in;
FILE *f = fopen("parts", "w+");
int k;

for (k = 0; k < 5; k++) {
    p.number = 100 + k;
    sprintf(p.name, "part %c", 'A' + k);
    fwrite(&p, sizeof p, 1, f);
}
fseek(f, 3L * sizeof p, SEEK_SET);
printf("%d", (int)fread(&in, sizeof in, 1, f));
printf(" %d %s\n", in.number, in.name);
printf("%d", ftell(f) == 4L * sizeof p);
printf(" %d\n", fseek(f, 0L, SEEK_END));
printf("%d\n", (int)fread(&in, sizeof in, 1, f));
fclose(f);
remove("parts");
```

```{.output}
1 103 part D
1 0
0
```

After an `fseek` in a file that was opened with `"a"` or `"a+"`, what is written goes to that place; the standard wants it always at the end.

## The end and errors {#feof}

`feof(`*f*`)`, `ferror(`*f*`)`
:   Not 0 if something was to be read behind the end; and if there was an error. `feof` is true only *after* a function has failed.

`clearerr(`*f*`)`
:   Forgets both.

`perror(`*s*`)`
:   Writes *s*, a colon and what `errno` means to `stderr`.

```{.c .run .differs}
if (!fopen("nowhere", "r")) perror("nowhere");
```

```{.output}
nowhere: file not found
```

`fileno(`*f*`)`
:   The path number that OS-9 knows, for its calls (section 15.2). Not of the standard.

## printf {#printf}

`printf(`*format*`,` ...`)`, `fprintf(`*f*`,` *format*`,` ...`)`, `sprintf(`*s*`,` *format*`,` ...`)`
:   Write to `stdout`, to a file, and into a string with a 0 at its end. The result is the number of characters.

`vprintf(`*format*`,` *args*`)`, `vfprintf(`*f*`,` *format*`,` *args*`)`, `vsprintf(`*s*`,` *format*`,` *args*`)`
:   The same for functions that have the arguments as a `va_list` (section 14.3).

The format is written as it stands, but what begins with `%` takes the next argument:

`%` [*flags*] [*width*] [`.`*precision*] [`h` | `l` | `L`] *letter*

| Letter | Argument | Written |
|---|------------|-----------------------------|
| `d` `i` | `int` | decimal |
| `u` | `unsigned` | decimal |
| `o` `x` `X` | `unsigned` | octal, hexadecimal, that with capitals |
| `c` | `int` | the character |
| `s` | `char *` | the string |
| `f` | `double` | with a point, 6 digits behind it |
| `e` `E` | `double` | with an exponent: `1.500000e+03` |
| `g` `G` | `double` | the shorter of the two, 6 digits in all, without zeros at the end |
| `p` | `void *` | the address, 4 hexadecimal digits |
| `n` | `int *` | nothing: how many characters there were so far goes there |
| `%` | | `%` |

`l` before `d i u o x X` is for a `long`, and must not be forgotten: a `long` has two words here, and all arguments after it would be wrong.
`h`, for `short`, and `L`, for `long double`, change nothing.

- The **width** is the least number of characters; blanks come at the left.
- The **precision** is the least number of digits of a whole number, the number behind the point for `f` and `e`, all digits for `g`,
  and the most characters of a string.
- For both, `*` takes an `int` from the arguments.

| Flag | |
|---|----------------------------------|
| `-` | the blanks come at the right |
| `0` | zeros instead of blanks |
| `+` | a `+` before numbers that are not negative; a blank as the flag: a blank there |
| `#` | `0` before octal, `0x` before hexadecimal; the point stays, and with `g` the zeros |

```{.c .run}
printf("[%5d] [%-5d] [%05d] [%+d] [%.3d]\n", 42, 42, -42, 42, 7);
printf("[%x] [%#X] [%o] [%ld] [%lu]\n", 255, 255, 8, 100000L, 3000000000UL);
printf("[%s] [%6s] [%-6s] [%.2s] [%c]\n", "abc", "abc", "abc", "abc", 'x');
printf("[%f] [%.2f] [%8.1f] [%e]\n", 1.5, 2.0 / 3, 99.95, 12345.678);
printf("[%g] [%g] [%g] [%g]\n", 0.0001, 1e-5, 100000.0, 1e6);
printf("[%*d] [%.*f] 100%%\n", 6, 42, 1, 0.25);
```

```{.output}
[   42] [42   ] [-0042] [+42] [007]
[ff] [0XFF] [10] [100000] [3000000000]
[abc] [   abc] [abc   ] [ab] [x]
[1.500000] [0.67] [   100.0] [1.234568e+04]
[0.0001] [1e-05] [100000] [1e+06]
[    42] [0.2] 100%
```

Numbers are rounded exactly, from all their digits: `0.25` with one digit is `0.2`, as the last digit becomes even when it is just between, and 99.95 is a little
above that in fact.

The part of `printf` for numbers with a point, 1K, is only in programs that have a `float` or a `double` somewhere.

## scanf {#scanf}

`scanf(`*format*`,` ...`)`, `fscanf(`*f*`,` *format*`,` ...`)`, `sscanf(`*s*`,` *format*`,` ...`)`
:   Read from `stdin`, a file, a string. The arguments are addresses. The result is how many of them got something, or `EOF` if
    the end came before the first.

A blank in the format stands for any number of blanks and ends of lines, also none. Any other character must come just so; else `scanf` ends. What begins with `%`:

`%` [`*`] [*width*] [`h` | `l` | `L`] *letter*

| Letter | Address of | Reads |
|---|------------|-----------------------------|
| `d` | `int` | a decimal number |
| `i` | `int` | the same, or octal or hexadecimal with `0` or `0x` before it |
| `u` `o` `x` | `unsigned` | decimal, octal, hexadecimal |
| `e` `f` `g` | `float` | a number with a point, an exponent, or neither |
| `s` | `char` | a word, up to a blank; a 0 is added |
| `c` | `char` | one character, or as many as the width says, also blanks; no 0 is added |
| `[`*set*`]` | `char` | characters as long as they are in the set; `[^`*set*`]`: as long as they are not. `a-z` are all between; a 0 is added |
| `n` | `int` | nothing: how many characters were read so far goes there |
| `%` | | `%` |

`l` is for a `long`, and with `e f g` for a `double`; `L` for a `long double`. The width is the most characters that are taken. With `*` what was read goes nowhere.
All but `c`, `[` and `n` skip blanks first.

```{.c .run}
int day, n, used;
long l;
double d;
char word[20], rest[20];

n = sscanf("28 Dec 2.5e3 -70000", "%d %s %lf %ld", &day, word, &d, &l);
printf("%d: %d %s %g %ld\n", n, day, word, d, l);
n = sscanf("key = some value;", "%[a-z] = %[^;]%n", word, rest, &used);
printf("%d: <%s> <%s> %d\n", n, word, rest, used);
n = sscanf("12345 x", "%2d%*2d%d%d", &day, &n, &used);
printf("%d %d\n", n, day);
printf("%d\n", sscanf("", "%d", &n));
```

```{.output}
4: 28 Dec 2500 -70000
2: <key> <some value> 16
2 12
-1
```

For what a person types, it is better to read a line with `fgets` and then use `sscanf` on that: what `scanf` does not want stays there, and is read again the next time.
