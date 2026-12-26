   { sizes6309.pas -- the tables of p7 on the CoCo }
   maxidlen = 63;     { significant characters in an identifier: all of
                         them }
   linemax = 128;      { characters of a source line read at a time;
                         a longer line comes in pieces }
   strmax = 255;      { characters in a string constant }
   poolmax = 2000;   { characters of all identifiers in scope }
   symmax = 300;      { identifiers in scope }
   typmax = 130;      { types }
   parmax = 140;      { formal parameters, all procedures }
   labmax = 20;      { labels in scope }
   scopemax = 16;      { nested scopes }
   casemax = 600;     { constants of the case statements being
                         compiled }
   fldmax = 140;      { record fields, all records }
   fwdmax = 20;       { pointer types naming a type not yet declared }
   withmax = 10;       { nested with statements }
   realmax = 70;     { real constants }
   pcmax = 1;       { PChar strings in one typed constant }
   incmax = 8;       { files included by one text }
   incpoolmax = 120;  { the characters of their names }
   ppmax = 10;         { program parameters }
   plistmax = 16;      { parameters in one list }
   seqmax = 500;    { statement sequences, all the program }
   pendmax = 30;     { gotos to labels not yet defined }
   formax = 16;        { nested for statements }
   unitmax = 1;       { Turbo units, one compilation's }
   loopmax = 24;       { nested loops: BP 7's break and continue }
   defmax = 3;       { $DEFINEd names }
   tpmax = 1;        { Turbo's string[n] types }
