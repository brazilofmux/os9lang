   { the prompt }
   changed: boolean;                      { the program is not saved }
   fit: boolean;                        { what RUN made is good as it is }
   okdue: boolean;                        { the next thing to say is OK }
   loading, runafter: boolean;
   lpath, lstep: integer;                 { LOAD: its path; numbers for lines without one }
   lastnum: integer;                      { the last line's key }
   fname, newname: names;                 { the program's file, up to a CR }
   p, len: integer;                       { the typed line, in m.page: where we are, its length }
   cb: integer;                           { the block that brun looks at, or 0 }
   hasgraph: boolean;                    { what runs has graph.asm }
   lib: array [0..liblast] of integer;          { those with brunlib }
   epage, eplace, eline: integer;         { where a program failed }
   efound: boolean;
   { a program that has run, or stopped, waits: brun, with all variables }
   alive: boolean;
   contok: boolean;                       { CONT can go on in it }
   pnew: boolean;                         { the program is not the one that it has seen }
   ctop: integer;                         { where its room for variables ends }
   kblk: integer;                         { the page of a statement that went into the program, or 0 }
   dstate: integer;                       { the statement that is held: 1, it is looked at; 2, all
                                            lines are compiled first; 3, and then it again }
   dtraps: boolean;
