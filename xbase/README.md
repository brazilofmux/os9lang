# xBase

A database language as dBASE III PLUS had it, for a CoCo 3 with NitrOS-9 Level 2, a 6309 or a 6809. The [design](docs/design.md) says how it is made, the [reference manual](../docs/manuals/xbase/) describes every command and function, with examples, and names what is not as in dBASE and Clipper. All seven steps of it are
there: the prompt with expressions, variables and dates, tables in `.dbf` files as dBASE III writes them, programs, indexes in `.ndx` files, screens, memos in `.dbt` files, reports and labels, and tables that several processes use at once.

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
  or two dimensions), `RETURN`, `CANCEL`, `SET PROCEDURE TO`, `TEXT`, `BEGIN SEQUENCE`, `BREAK`, `RECOVER`, `ON ERROR`, `ON ESCAPE`, `ON KEY`, `RETRY`,
  `SUSPEND`, `RESUME`, `STATIC` (a variable that keeps its value from one call to the next: `static n := 0`; without a value it has none yet, as with `LOCAL`). `xbase name` runs `name.prg`.
- **Tables:** `CREATE` (with the fields in the line, or `FROM` a table that describes them), `USE`, `SELECT`, `CLOSE`, `LIST`, `DISPLAY`, `DISPLAY STRUCTURE`, `GO`, `SKIP`, `LOCATE`, `CONTINUE`,
  `APPEND BLANK`, `APPEND FROM`, `REPLACE`, `DELETE`, `RECALL`, `PACK`, `ZAP`, `COUNT`, `SUM`, `AVERAGE`, `COPY TO`, `COPY STRUCTURE`, `ERASE`, `RENAME`; with `ALL`, `NEXT`, `RECORD`, `REST`, `FOR`, `WHILE`.
- **Order:** `INDEX ON ... TO ... UNIQUE`, `USE ... INDEX`, `SET INDEX TO`, `SET ORDER TO`, `REINDEX`, `SEEK`, `FIND`, `SET FILTER TO`, `SET RELATION TO ... INTO`, `SORT`, `TOTAL`, `UPDATE`, `JOIN`, `DISPLAY STATUS`.
- **Screens:** `@ row, column SAY ... GET ...` with `PICTURE`, `FUNCTION`, `RANGE`, `VALID`, `WHEN`, `MESSAGE`; `@ ... CLEAR`, `TO`, `BOX`, `PROMPT`; `READ`, `MENU TO`, `CLEAR GETS`, `KEYBOARD`, `SET FORMAT TO`;
  `APPEND`, `EDIT`, `INSERT` and `BROWSE` to look at a table and change it, `CREATE name` with a form for the fields. `BROWSE FIELDS a, b` shows only these, in this order.
  The arrows go from letter to letter and from field to field, with `SHIFT` up and down by pages, with `CTRL` by words; `CTRL-W` ends and keeps, `BREAK` leaves; the box on the screen says the rest.
- **Memos:** fields of type `M`. `CTRL-O` (`CTRL-Home` on a PC) in such a field opens the text editor; `REPLACE note WITH ...`, `APPEND MEMO note FROM file`, `COPY MEMO note TO file`, `MEMOLINE()`, `MLCOUNT()`,
  `SET MEMOWIDTH TO`; `LEN()`, `LEFT()`, `SUBSTR()`, `AT()`, `EMPTY()` and `$` take a memo of any length. As an ordinary text value it has at most 254 characters, in the editor 5,000.
- **Paper and files:** `SET PRINT ON`, `SET DEVICE TO PRINT`, `EJECT`, `SET MARGIN TO`, `SET PRINTER TO file`; `TO PRINT` or `TO FILE name` behind `LIST`, `DISPLAY`, `TYPE`, `REPORT`, `LABEL`; `SET ALTERNATE TO file`, `SET CONSOLE OFF`;
  `COPY TO` and `APPEND FROM` with `SDF` or `DELIMITED`; `TYPE`, `COPY FILE`, `MODIFY COMMAND` and `MODIFY FILE`. The printer is `/p`; a system without that device says so.
- **Reports and labels:** `CREATE REPORT name`, `MODIFY REPORT name`: a form for the page and one for each column. `REPORT FORM name` prints it, with the scopes, `FOR`, `PLAIN`, `NOEJECT`, `SUMMARY`, `HEADING text`. The same with
  `LABEL`, and `SAMPLE`. The files, `.frm` and `.lbl`, are those of dBASE III PLUS.
- **`SET`:** `COLOR TO`, `CONFIRM`, `CURSOR`, `DELIMITERS`, `INTENSITY`, `MENU`, `MESSAGE TO`, `SCOREBOARD`, `STATUS`, `WRAP`, `CENTURY`, `DATE`, `DECIMALS`, `DEFAULT TO`, `DELETED`, `EPOCH`, `EXACT`, `FIXED`, `HEADING`, `SAFETY`, `SOFTSEEK`, `TALK`, `UNIQUE`.
- **Several users:** `SET EXCLUSIVE OFF`, or `USE name SHARED`: a table that more than one xBase has open at once. `RLOCK()` (or `LOCK()`) for a record, `FLOCK()` for the file, `UNLOCK`, `UNLOCK ALL`, `NETERR()`.
  What is not locked cannot be changed (error 130); `APPEND BLANK` locks the new record; `REPLACE ALL`, `DELETE FOR ...`, `APPEND FROM`, `UPDATE` lock the file while they run; `EDIT` and `BROWSE` lock a record when it is
  changed for the first time. `PACK`, `ZAP`, `REINDEX` and `INSERT` need the table alone. Two at once need more than 512K.
  Everybody who shares a table needs xBase 0.3 or later: older ones could damage it when one opened or closed it while another wrote.
- **Functions:** see `src/funcs.h`. Four letters of a command or a function are enough.
- **Examples** are in `examples/`; `disk.txt` is the text on the disk that `../tools/release-xbase.sh FOLDER` makes. `examples/members.frm` is a report made with `tools/forms.py`.
- `&name` puts what the variable has into the line, before it is read.

How to build and test it, after `../c/tools/build.sh`:

- `tools/build.sh`: `build/xbase` for this computer, `build/xbase.pc` and `build/command` for the CoCo. There they are `xbase0` and `xbase` in `CMDS`, with `crun` and `crunlib` from C.
- `tools/test.sh`: the programs in `tests/`, here and under NitrOS-9 in VCC. `RANDOM_FROM=1`: random ones, too; `TABLES_FROM=1`: random ones with tables; `PROGRAMS_FROM=1`: with loops and calls; `INDEXES_FROM=1`: with indexes.
- `tools/sharetest.sh 1 24 4 3000`: random programs, four at a time, that change one table. What they say they did must be in it.
- `tools/memocheck.py TABLE.dbf`: looks at the memos of a table: blocks that are used twice, or have no end.
- `tools/indexcheck.py FILE.ndx`: walks an index's tree and says if something is wrong with it.
- `tools/dbase.sh 1 60`: random programs with indexes, compared with dBASE III PLUS in an emulator of a PC. It needs both; the script says how.
- `tools/screentest.sh`: the programs in `tests/screen/` with their keys, on this computer; the screen before each key must be the one in `NAME.scr`.
- `tools/dbasescreen.sh 1 50`: random programs with screens and random keys, compared with dBASE III PLUS key by key.
- `tools/dbaseforms.sh report 1 50`, or `label`: random forms, printed here and by dBASE III PLUS.
- `tools/oracle.sh tests/numbers.prg`, or with `RANDOM_FROM=1`: what Harbour says to the same program. It needs a container with Harbour, whose name is in `ORACLE`.
