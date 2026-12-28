# Limits and differences {#limits}

## Limits {#limit-list}

| | At most | Beyond it |
|--------|-----|------|
| a line, with those that `_` adds | 255 characters | the compiler refuses it |
| a name | 40 characters | the same |
| names and labels in a program | 700, with 6,000 characters | the same |
| names under `basic` | 300, and 450 lines | the same |
| statements within one another | 24 | the same |
| indexes of an array | 8 | the same |
| a string | 32,767 characters, in practice about 22,000 (chapter 8) | error 14, or 6 for a larger number |
| all variables but large arrays | about 37K, less with pictures or DOUBLEs | error 7 or 14, or the program does not start |
| parts of strings that wait in one expression | 24 | error 16 |
| the code of one procedure, or of the main program | 5,600 instructions | the assembler refuses it |

## Differences from QBasic {#differences}

**What is not there.** The compiler refuses `CALL ABSOLUTE`, `CHAIN`, `COMMON`, `DEF SEG`, `KEY`, `ON KEY` and other events, `PCOPY`,
`PEEK`, `POKE`, `INP`, `OUT`, `RUN`, `SHELL`, `CLEAR`, `POS`, `CSRLIN`, `FRE`, `VARPTR`, `COMMAND$`, `ENVIRON`, `TRON`, `VIEW PRINT`, `PAINT` with a pattern,
`SCREEN` as a function, `WIDTH` for the screen, `LOCATE` with a cursor's shape, and `SLEEP` without a number.

**What must stand first.** The compiler goes through the program once, but for procedures and labels. So `DIM` must
come before the array's use in the text, and `DEF FN` before the function's.

**What behaves otherwise:**

- An array has at most 8 indexes; in QBasic 60. QBasic loads lines that are longer than 255 characters.
- After `DIM t AS INTEGER`, `t$` is another variable here, and refused by QBasic.
- A `CONST` may have `^`, and `+` for strings.
- Expressions of SINGLEs are worked out with 32 bits, not 64 (section 4.6).
- The bytes of numbers in files and from `MKI$` have the order of the CoCo (sections 8.4 and 11.3).
- A number that is too large for `INPUT`'s variable is error 6 (section 10.3).
- `INPUT ;` does not keep the cursor in the line.
- `WIDTH #` cuts a string that is longer than a line (section 11.2).
- Arrays may be larger than 64K without an option (section 5.3).
- The arrows are one character for `INKEY$` (section 10.3).
- Error 28 can be handled; error 19 does not come (chapter 12).
- Modes 8 and 13 have fewer colours, and there is one page (chapter 13).
- `TIMER` has whole seconds only (chapter 15).
- Sound does not play in the background (chapter 14).
- `STOP` with `brun` ends the program; there is no editor to go back to.
- `EXIT WHILE` works (section 6.2).
- A constant such as `1E39#` is taken as a DOUBLE; QBasic says `Overflow`.
- `PRINT USING "#"; 100000` writes `%1E+05`; QBasic writes `%1E+00`.
