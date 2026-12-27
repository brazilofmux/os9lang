# xBase

A database language as dBASE III PLUS had it, for a CoCo 3 with a 6309 and NitrOS-9 Level 2. The [design](docs/design.md) says what it will be; steps 1 to 5 of 7 are
there: the prompt with expressions, variables and dates, tables in `.dbf` files as dBASE III writes them, programs, indexes in `.ndx` files, and screens. No memos or reports yet.

    . price = 19.99
             19.99
    . ? price * 3, date() + 30
             59.97 01/25/27
    . create staff (name C 20, age N 3, pay N 8 2)
    . append blank
    . replace name with "Ada", age with 36, pay with 1234.5
          1 record replaced
    . list for age > 30
    Record#  NAME                 AGE      PAY
          1  Ada                   36  1234.50

- **Commands:** `?`, `??`, `name = ...` (also `+=`, `-=`, `*=`, `/=`), `STORE`, `ACCEPT`, `INPUT`, `WAIT`, `PUBLIC`, `RELEASE`, `LIST MEMORY`, `DISPLAY MEMORY`, `SAVE TO`, `RESTORE FROM`,
  `CLEAR`, `CLEAR MEMORY`, `RUN` or `!`, `NOTE`, `*`, `&&`, `QUIT`.
- **Programs:** `DO name WITH ...`, `IF`, `ELSEIF`, `ELSE`, `DO CASE`, `DO WHILE`, `FOR`, `LOOP`, `EXIT`, `PROCEDURE`, `FUNCTION`, `PARAMETERS`, `PRIVATE`, `LOCAL`, `PUBLIC`, `DECLARE` (arrays of one
  or two dimensions), `RETURN`, `CANCEL`, `SET PROCEDURE TO`, `TEXT`, `BEGIN SEQUENCE`, `BREAK`, `RECOVER`, `ON ERROR`, `RETRY`. `xbase name` runs `name.prg`. No `STATIC`, `SUSPEND` or `ON KEY` yet.
- **Tables:** `CREATE` (with the fields in the line, or `FROM` a table that describes them), `USE`, `SELECT`, `CLOSE`, `LIST`, `DISPLAY`, `DISPLAY STRUCTURE`, `GO`, `SKIP`, `LOCATE`, `CONTINUE`,
  `APPEND BLANK`, `APPEND FROM`, `REPLACE`, `DELETE`, `RECALL`, `PACK`, `ZAP`, `COUNT`, `SUM`, `AVERAGE`, `COPY TO`, `COPY STRUCTURE`, `ERASE`, `RENAME`; with `ALL`, `NEXT`, `RECORD`, `REST`, `FOR`, `WHILE`.
- **Order:** `INDEX ON ... TO ... UNIQUE`, `USE ... INDEX`, `SET INDEX TO`, `SET ORDER TO`, `REINDEX`, `SEEK`, `FIND`, `SET FILTER TO`, `SET RELATION TO ... INTO`, `SORT`, `TOTAL`, `UPDATE`, `JOIN`, `DISPLAY STATUS`.
- **Screens:** `@ row, column SAY ... GET ...` with `PICTURE`, `FUNCTION`, `RANGE`, `VALID`, `WHEN`, `MESSAGE`; `@ ... CLEAR`, `TO`, `BOX`, `PROMPT`; `READ`, `MENU TO`, `CLEAR GETS`, `KEYBOARD`, `SET FORMAT TO`;
  `APPEND`, `EDIT`, `INSERT` and `BROWSE` to look at a table and change it, `CREATE name` with a form for the fields. No `BROWSE FIELDS` and no memos in them yet.
  The arrows go from letter to letter and from field to field, with `SHIFT` up and down by pages, with `CTRL` by words; `CTRL-W` ends and keeps, `BREAK` leaves; the box on the screen says the rest.
- **`SET`:** `COLOR TO`, `CONFIRM`, `CURSOR`, `DELIMITERS`, `INTENSITY`, `MENU`, `MESSAGE TO`, `SCOREBOARD`, `STATUS`, `WRAP`, `CENTURY`, `DATE`, `DECIMALS`, `DEFAULT TO`, `DELETED`, `EPOCH`, `EXACT`, `FIXED`, `HEADING`, `SAFETY`, `SOFTSEEK`, `TALK`, `UNIQUE`.
- **Functions:** see `src/funcs.h`. Four letters of a command or a function are enough.
- `&name` puts what the variable has into the line, before it is read.

How to build and test it, after `../c/tools/build.sh`:

- `tools/build.sh`: `build/xbase` for this computer, `build/xbase.pc` and `build/command` for the CoCo. There they are `xbase0` and `xbase` in `CMDS`, with `crun` and `crunlib` from C.
- `tools/test.sh`: the programs in `tests/`, here and under NitrOS-9 in VCC. `RANDOM_FROM=1`: random ones, too; `TABLES_FROM=1`: random ones with tables; `PROGRAMS_FROM=1`: with loops and calls; `INDEXES_FROM=1`: with indexes.
- `tools/indexcheck.py FILE.ndx`: walks an index's tree and says if something is wrong with it.
- `tools/dbase.sh 1 60`: random programs with indexes, compared with dBASE III PLUS in an emulator of a PC. It needs both; the script says how.
- `tools/screentest.sh`: the programs in `tests/screen/` with their keys, on this computer; the screen before each key must be the one in `NAME.scr`.
- `tools/dbasescreen.sh 1 50`: random programs with screens and random keys, compared with dBASE III PLUS key by key.
- `tools/oracle.sh tests/numbers.prg`, or with `RANDOM_FROM=1`: what Harbour says to the same program. It needs a container with Harbour, whose name is in `ORACLE`.
