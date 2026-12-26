   { sizes.pas -- the tables, on a machine with room }
   maxidlen = 250;     { significant characters in an identifier: all of
                         them }
   linemax = 256;      { characters of a source line read at a time;
                         a longer line comes in pieces }
   strmax = 1024;      { characters in a string constant }
   poolmax = 200000;   { characters of all identifiers in scope }
   symmax = 8000;      { identifiers in scope }
   typmax = 4000;      { types }
   parmax = 8000;      { formal parameters, all procedures }
   labmax = 1000;      { labels in scope }
   scopemax = 64;      { nested scopes }
   casemax = 4000;     { constants of the case statements being
                         compiled }
   fldmax = 8000;      { record fields, all records }
   fwdmax = 200;       { pointer types naming a type not yet declared }
   withmax = 32;       { nested with statements }
   realmax = 4000;     { real constants }
   pcmax = 2000;       { PChar strings in one typed constant }
   incmax = 200;       { files included by one text }
   incpoolmax = 8000;  { the characters of their names }
   ppmax = 32;         { program parameters }
   plistmax = 64;      { parameters in one list }
   seqmax = 200000;    { statement sequences, all the program }
   pendmax = 1000;     { gotos to labels not yet defined }
   formax = 64;        { nested for statements }
   unitmax = 32;       { Turbo units, one compilation's }
   loopmax = 64;       { nested loops: BP 7's break and continue }
   defmax = 32;       { $DEFINEd names }
   tpmax = 255;        { Turbo's string[n] types }
