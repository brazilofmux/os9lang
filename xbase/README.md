# xBase

A database language as dBASE III PLUS had it, for a CoCo 3 with a 6309 and NitrOS-9 Level 2. The [design](docs/design.md) says what it will be; step 1 of 7 is
there: the prompt with expressions, variables and dates. No tables yet.

    . price = 19.99
             19.99
    . ? price * 3, date() + 30
             59.97 01/25/27

- **Commands:** `?`, `??`, `name = ...` (also `+=`, `-=`, `*=`, `/=`), `STORE`, `ACCEPT`, `INPUT`, `WAIT`, `PUBLIC`, `RELEASE`, `LIST MEMORY`, `DISPLAY MEMORY`, `SAVE TO`, `RESTORE FROM`,
  `CLEAR`, `CLEAR MEMORY`, `RUN` or `!`, `DO` (a program without `IF` and loops), `NOTE`, `*`, `&&`, `QUIT`.
- **`SET`:** `CENTURY`, `DATE`, `DECIMALS`, `DEFAULT TO`, `EPOCH`, `EXACT`, `FIXED`, `SAFETY`, `TALK`.
- **Functions:** see `src/funcs.h`. Four letters of a command or a function are enough.
- `&name` puts what the variable has into the line, before it is read.

How to build and test it, after `../c/tools/build.sh`:

- `tools/build.sh`: `build/xbase` for this computer, `build/xbase.pc` and `build/command` for the CoCo. There they are `xbase0` and `xbase` in `CMDS`, with `crun` and `crunlib` from C.
- `tools/test.sh`: the programs in `tests/`, here and under NitrOS-9 in VCC. `RANDOM_FROM=1`: random ones, too.
- `tools/oracle.sh tests/numbers.prg`, or with `RANDOM_FROM=1`: what Harbour says to the same program. It needs a container with Harbour.
