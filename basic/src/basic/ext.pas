{ blocks of memory: routines of ../../../pascal/lib/rt/basic.c }
function blknew(n: integer): integer; external;
procedure blkfree(b, n: integer); external;
procedure blkget(b, o: integer; var into: char; i, n: integer); external;
procedure blkput(b, o: integer; var from: char; i, n: integer); external;
{ and for files, signals and programs, that basic needs }
function osio(what, path: integer; var buffer: char; i, n: integer): integer; external;
function fopen(how: integer; var name: char; i: integer): integer; external;
function breaks: integer; external;
procedure cmdline(var into: char; i: integer); external;
function runit(var line: names): integer; external;
function stkleft: integer; external;
{ the program that runit started: it can pause, 1000, and goes on with goon(0); 1000 again, or its status }
function goon(n: integer): integer; external;
function myid: integer; external;
