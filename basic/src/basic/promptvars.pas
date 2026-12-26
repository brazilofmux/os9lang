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
   lib: array [0..3] of integer;          { those with brunlib }
   epage, eplace, eline: integer;         { where a program failed }
   efound: boolean;
