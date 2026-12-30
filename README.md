# os9lang

Seven programming languages, and a sort, for NitrOS-9 Level 2 on the Tandy Color Computer 3. They compile and run on the CoCo itself, with 512K, on a 6309 or on the [6809](docs/6809.md) that it came with.

| | | on the CoCo | manual |
|---|---|---|---|
| [Forth](forth/README.md) | Forth 2012's core and more, with a screen editor and code outside the 64K | `forth` | [forth](docs/manuals/forth/) |
| [Pascal](pascal/README.md) | ISO 7185, compiled to native code | `pc prog` | [pascal](docs/manuals/pascal/) |
| [BASIC](basic/README.md) | QuickBASIC's language, with graphics and sound; a prompt and a compiler | `basic`, `bc prog` | [basic](docs/manuals/basic/) |
| [C](c/README.md) | with `float`, `double` and the library, to P-code or native code; it compiles itself | `c89 prog.c` | [c](docs/manuals/c/) |
| [ISLISP](islisp/README.md) | the small ISO standard Lisp: classes, conditions, integers of any size | `islisp` | [islisp](docs/manuals/islisp/) |
| [xBase](xbase/README.md) | dBASE III PLUS's language with much of Clipper: tables, screens, reports, several users | `xbase` | [xbase](docs/manuals/xbase/) |
| [COBOL](cobol/README.md) | COBOL-85 with `SCREEN SECTION`, `REPORT SECTION`, `SORT`; its indexed files are xBase's tables | `cobol prog` | [cobol](docs/manuals/cobol/) |
| [dsort](sort/README.md) | sorts, merges, selects, sums, joins and splits files, as DFSORT does | `dsort in out` | |

## Getting it

The [releases](https://github.com/brazilofmux/os9lang/releases) have 720K disks (80 tracks, two sides) and the manuals as PDF:

| Disk | for a 6309 | for a 6809 |
|---|---|---|
| 1 | C, ISLISP | C, ISLISP |
| 2 | BASIC, xBase, Forth | Pascal, xBase |
| 3 | Pascal | COBOL, dsort |
| 4 | COBOL, dsort | BASIC, Forth |

With one of them in drive 1, on an 80 column screen:

    chd /d1
    chx /d1/cmds
    list readme

The `readme` says how to start each language, and how to put all of them on a larger disk, where they share one `CMDS`. The programs of C, Pascal, COBOL, xBase and ISLISP are run by one runner: `crun prog`.

## What it can do

The programs are much larger than 64K, and so can data be: code, tables and work files are in the CoCo's other memory, and on the disk. The largest test so far: twenty COBOL programs that work together, on a hard disk image, with files of 57,000 records, indexes, sorts of 7 megabytes and printed reports. What they printed was the same, byte for byte, as from another COBOL on a modern computer.

All of this was tried in an emulator, [VCC](https://github.com/brazilofmux/VCC), and not yet on a real CoCo. If you do that, please tell.

## How it is tested

Each language has its tests, which run under NitrOS-9 on both processors: standard suites where there are some (Forth 2012, NIST's COBOL-85), our own, and random programs compared with other compilers. The examples of the manuals are tests, too: each is run and must write what the book says. The README of each language, and its design where there is one, have the numbers and say what is missing.

## The sources

| | |
|---|---|
| `forth/`, `pascal/`, `basic/`, `c/`, `islisp/`, `xbase/`, `cobol/`, `sort/` | one each, most with `src/`, `lib/`, `tests/`, `examples/`, `tools/` and `docs/design.md` |
| `engine/` | what the runners share |
| `docs/manuals/` | the reference manuals |
| `docs/6809.md`, `docs/one-runner.md` | how the 6809 and the one runner came about |
| `tools/` | tests and disks |

They are built on a Mac, with `clang`, Python, and `lwasm` and `os9` from [lwtools](http://www.lwtools.ca) and [ToolShed](https://github.com/nitros9project/toolshed): those installed here or, if there are none, those in the container `cmoc`, with `podman` (`tools/box.sh`); Pascal's compiler also needs Free Pascal. The tests need VCC's `vcc-headless`, NitrOS-9 and the CoCo 3's ROM, which are not here. C comes first, as most others are written in it:

    c/tools/build.sh
    cobol/tools/build.sh                     xbase, islisp and sort in the same way
    cobol/tools/test.sh                      CPU=9 for the 6809
    tools/manual.py check cobol              runs the examples of a manual
    tools/manual.py build cobol              makes it as HTML and PDF, with pandoc
    tools/release-all.sh FOLDER              makes the eight disks

## Licence

MIT; see `LICENSE`.
