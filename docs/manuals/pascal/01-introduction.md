# Introduction {#introduction}

## What it is {#what}

`pc` compiles Pascal into a program for `crun`, which also runs the programs of the other languages of os9lang.
It makes machine code, for the processor of its disk: a 6309 or a 6809. A program can have much more code than fits in 64K, as code is in pages of 8K outside, which come and go by
themselves.

What goes wrong while a program runs, such as an index outside of its array, is noticed, and named with its line.

The compiler is written in the Pascal that it compiles, and compiles itself.

It needs a CoCo 3 with 512K and NitrOS-9 Level 2, version 3. There are two disks, one for a 6309 and one for a 6809. The programs that they make are only for that processor.

## The first program {#first}

With the disk in drive 1, on a screen of 80 columns:

```
chd /d1
chx /d1/cmds
pc hello
crun hello
```

`pc` makes `hello` from the file `hello.pas`, in about a quarter of a minute, and `crun` runs it. A program of your own can be
written with any editor, such as NitrOS-9's `edit`. This is `area.pas`:

```{.pascal file="area.pas"}
program area(input, output);
const
   pi = 3.14159265;
var
   r: real;
begin
   write('Radius? ');
   read(r);
   writeln('The area is ', pi * r * r:1:2)
end.
```

The file `two` has only this line:

```{.pascal file="two"}
2
```

```{.pascal .run .shell}
pc area
crun area <two
```

```{.output}
Radius? The area is 12.57
```

(`<two` takes from that file what would be typed.) If there is a mistake, `pc` names the first one, and makes no program:

```{.pascal .run}
begin
   writeln('one')
   writeln('two')
end.
```

```{.output}
p7: line 3: "end" expected
```

`p7` is the part that reads the language. Chapter 17 lists all messages.

## On your own disk {#install}

The commands `pc`, `cc0`, `p7n`, `c2`, `c2n`, `c3`, `crun` and `crunlib` of the folder `CMDS` go to where your commands are. The file `p7lib` of the folder `CC` is looked for in the
folder `CC` of `/dd`, `/d0` and `/d1`, in this order. A finished program needs only `crun`, and `crunlib` beside it.
