# COBOL

COBOL-85 for a CoCo 3 with NitrOS-9 Level 2, a 6309 or a 6809: programs with screens to fill in, that work on the same tables as [our xBase](../xbase/README.md), sort, and print reports. The compiler runs on the CoCo and makes native code for `crun`.
The [design](docs/design.md) says how it is made, what each part does exactly, and how it was checked. The [reference manual](../docs/manuals/cobol/) describes every word, with examples, and names what is not as in the standard.

    cobol hello         compiles hello.cob
    crun hello          runs it

- **`SCREEN SECTION`:** forms with colours, `USING`, `FROM`, `TO`, `CRT STATUS`, cursor and function keys; `ACCEPT` and `DISPLAY` at a line and column.
- **Files:** sequential ones, with records or lines, `LINAGE`, printers; `INDEXED` and `RELATIVE` ones are tables of dBASE III PLUS (`.dbf`, `.ndx`). `cobol -fd table.dbf` writes the `FD` for a table that is there.
- **Several programs at one table:** `SHARING`, `LOCK MODE`, `READ WITH LOCK`, `RETRY`, `UNLOCK`; xBase 0.3 or later takes part.
- **`REPORT SECTION`, `SORT`, `MERGE`,** all of COBOL-85's.
- `CALL` of other programs, `COPY REPLACING`, `STRING`, `UNSTRING`, `INSPECT`, `SEARCH`, `EVALUATE`, `INITIALIZE`, parts of fields, functions, numbers of 18 digits, `COMP`, `COMP-3`, `COMP-5`.
- **Not there:** `ALTER`, segments, the communication and debugging modules, tables with records of several lengths, `GLOBAL` and `EXTERNAL` files. What the compiler does not know it refuses, and says in which line.

NIST's tests for COBOL-85, those that compile: no test fails. The [design](docs/design.md) has the numbers for each module, and what does not compile. Nothing was tried on a real CoCo yet.

`examples/`: `hello`; `sales`, a sorted report with totals; `roster`, a form for a table (`roster.prg` lists it in xBase); `tickets`, seats sold at several windows at once.
`disk.txt` is the text on the disk that `../tools/release-all.sh FOLDER` makes. `tools/build.sh` builds all of it, after C; `tools/test.sh` runs the tests, `tools/cobtest.sh` the compiler on the CoCo, `tools/sharetest.sh` several programs at one table, `tools/nist.sh` NIST's tests.
