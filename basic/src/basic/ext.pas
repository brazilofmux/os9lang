{ blocks of memory: routines of prun }
function blknew(n: integer): integer; external;
procedure blkfree(b, n: integer); external;
procedure blkget(b, o: integer; var into: char; i, n: integer); external;
procedure blkput(b, o: integer; var from: char; i, n: integer); external;
