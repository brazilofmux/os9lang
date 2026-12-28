# Limits, and what the compiler decides {#limits}

## Limits {#limit-list}

| | At most |
|---------------------------|---------------------|
| names that are known at one place | 254 |
| a name | 63 characters |
| all characters of these names | 2000 |
| types | 119; a `set of 1..9` counts as two |
| fields of all records | 140 |
| parameters: of one procedure, of all | 16; 140 |
| labels that are known at one place | 20 |
| constants of `case`s within one another | 599 |
| `begin`, `repeat`, `case` and the like in one procedure | 500 |
| gotos in one block to labels that follow | 30 |
| real numbers in a program, different or not | 69 |
| a string | 255 characters |
| `with` within one another | 10 |
| `for` within one another | 16 |
| procedures within one another | 14 |
| names in the heading | 10, with `input` and `output` |
| one variable | 32767 bytes |
| all variables, `new` and the calls together | 40K, or 48K (section 2.2) |
| a procedure | 7,680 bytes as P-code; often some 600 lines |
| code of a program | 64 pages of 7,680 bytes, if there is as much memory |
| open files | 13, besides `input` and `output` |

If one is not enough the compiler says so. If the variables need more memory than there is, only the shell says it, when the program is started: `ERROR #207`. Names inside of procedures are forgotten at the end of them, so a program with many procedures and few global names can be long. The names that are there already do not count.

```{.pascal .run .differs}
var
   a: array [1..20000] of integer;
begin
end.
```

```{.output}
p7: line 2: type too large
```

A program is one source: there are no units, and no `include`.

## Beyond the standard {#differences}

The compiler refuses all that the standard forbids and that can be seen in the source, but for this:

- -32768 can be calculated (section 7.2).
- A comment that begins with `$` can have a meaning, and with `{$E+}` there are the extensions of chapter 13.
- A string may have tabs and other characters that cannot be seen.

## What the standard leaves to the compiler {#implementation}

The numbers are those of the standard's lists E and F.

| | |
|------|-----------------------------------------------|
| E.1, E.4, E.5 | A `char` has the numbers 0 to 255, as the CoCo's text screen shows them; 32 to 126 are ASCII's. |
| E.2 | `^`, `[`, `]`, `{`, `}` and all their substitutes are there, and `@` for `^`. |
| E.3, E.9 | Reals are IEEE 754's with 64 bits, rounded to the nearest; no infinity. The functions are within one unit of the last place. |
| E.6 | A text file should not have the character 13, which ends a line. |
| E.7 | `rewrite` and `reset` are done at once, a `put` when 256 bytes are together or the file is closed, and a `get` when *f*`^`, `eof` or `eoln` is used next. |
| E.8 | `maxint` is 32767. |
| E.10 to E.12 | Widths: integer 11, real 22, boolean 5. |
| E.13, E.14 | An exponent has two digits, or three if it needs them, after `e`. |
| E.15 | `True` and `False`. |
| E.16 | `page` writes the character 12. |
| E.17 | A file of the heading is that on the command line, in the same order. |
| E.18 | `rewrite(output)` and `reset(input)` change nothing. |
| F.1 | A 13 that is written into a text file is the end of a line when it is read. |
| F.2 to F.8 | From the left to the right. In an assignment to an element the index is worked out first. |
| F.9 | The character 12 is read as any other. |
| F.10 | A variable of the heading that is no file is as if it were not there. |
