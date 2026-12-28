# Words that are not for programs {#internal}

These words can be seen, since Forth is written in itself, but are parts of
others. They may change with any version. They are listed so that you know the
names: a word of yours with one of them hides it, which does no harm to what
was defined before.

| In | Words |
|------|----------------------------|
| the kernel | `LIT` `BRANCH` `0BRANCH` `(DO)` `(?DO)` `(LOOP)` `(+LOOP)` `(DOES>)` `(S")` `SP!` `DP` `LEAVES` `HLD` `S0` `TOP` `DOCOL` `DOVAR` `DOCON` `DODOES` `DODEFER` `'SOURCE` `#SOURCE` `'SOURCE-ID` `UVARS` `LEVEL` `SKIP` `FRESH` `READ-CRLN` `(OPEN)` `(CLOSE)` `(CREATE)` `(WRITE)` `(CRC)` `IMAGE` `STUB` `KERNEL-END` `KERNEL-LATEST` `(WINDOW)` `WINDOWS` `OVERLAYS` `DOOVL` `ATBYE` `INTERPRET` `SOURCE>R` `R>SOURCE` |
| `core.f` | `>LEAVES` `FITS` `S,` `SBUFS` `>SBUF` `EP` `E,` `SRC/` `HEXD` `ESC` `(S\")` `(ABORT")` `UC` `SAME?` |
| `save.f` | `MCRC` `MHEAD` `MFD` `OUT` `PARITY` `SAVE-OVERLAYS` `NOTHING` `SCAN-OVERLAYS` `ROOM` `UNSAVE` `#PIECES` `#SEGS` `ALL` `PIECE` `PIECES` `PIECE-END` `WHICH` `BY-NAME` `CODES` `AMONG?` `MARK` `OURS?` `CODE?` `JSR?` `XT?` `JUMPS` `FAR` `START` `THREAD-END` `INSIDE?` `REACH` `EXACT` `CELLS-OF` `MAKER` `SCAN` `TRACE` `SEG` `+SEG` `PLAN` `SEG-SIZES` `OUT-CELL` `OUT-SEGS` `FORGET-IT` `MODULE` |
| `overlay.f` | `ALLRAM` `DELRAM` `CLRBLK` `OTURN` `OKEEP` `WINDOW` `>BLOCK` `>WINDOW` `>STUBS` `>LENGTH` `>LATEST` `MAPBLK` `MEMTOP` `FILLS` `WANTED` `FILLER` `PLACE` `OPEN-WINDOWS` `FREE-OVERLAYS` `SWITCH` `KEEP` `KEPT` `OWIN` `OTOP` `OXT` `OHERE` |
| `ovsave.f` | `ONAME` `OFD` `EACH` `SHOWN` `HIDDEN` `PLACED` `PUT-OVERLAY` `GET-OVERLAY` `NO-BLOCK` `GET-OVERLAYS` `PUT-OVERLAYS` `SCAN-OVERLAY` |
| `block.f` | `BFD` `BCUR` `#BUFS` `BUFS` `BNAME` `>BNAME` `BUF` `OPEN-BLOCKS` `PATH` `SIZE` `SEEK` `BWRITE` `EXTEND` `BREAD` `PUT` `HIT` `VICTIM` `BFRESH` `FROM-BLOCK` |
| `edit.f` | `EDITOR` |
| `double.f` | `(2VALUE)` `2VALUE?` |
| `string.f` | `SUBSTS` `SUBST` `SDEST` `SLEFT` `SCOUNT` `>DEST` `UPTO%` `PERCENT` `ONE%` `OVERLAP?` |
| `file.f` | `E-EOF` `>PATH` `DREGS` `STATUS` `DENTRY` `DFD` `NEWNAME` `DIR-PART` `LEAF` `DNAME` `PUT-NAME` `LINES` `FILE-INPUT?` `LOADED` `LOADED?` |
