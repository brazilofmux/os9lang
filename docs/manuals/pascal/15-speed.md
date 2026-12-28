# Speed and size {#speed}

## Machine code and P-code {#native}

`pc` makes machine code, and `c89 prog.pas` P-code, which `crun` plays. Both do the same and find the same errors. With `pc -f` *list* the choice is made for each procedure.

This is `sum.pas`:

```{.pascal file="sum.pas"}
program sum(output);
var
   s: real;

procedure add(n: integer);
var
   i: integer;
begin
   for i := 1 to n do s := s + i
end;

begin
   s := 0;
   add(1000);
   writeln(s:1:1)
end.
```

The file `busy` has the names, one in each line or with blanks between:

```{.pascal file="busy"}
add
```

```{.pascal .run .shell}
pc -f busy sum
crun sum
```

```{.output}
500500.0
```

How long some programs take, in seconds:

| | 6309: `pc` | `c89` | 6809: `pc` | `c89` |
|-------------------------------|---|---|---|---|
| sieve, 20 times | 28 | 131 | 34 | 203 |
| `fib(22)`, 4 times: calls | 22 | 53 | 28 | 79 |
| sorting 200 strings of 20 characters | 7 | 11 | 11 | 18 |
| 2,000 times `sin` | 38 | 39 | 91 | 91 |
| 100,000 times `+ * /` with reals | 197 | 198 | 375 | 377 |

Reals take the same time in both, as the library works them out: 2 milliseconds for one of these on a 6309, and nearly 4 on a 6809.

## What makes a program fast {#fast}

- `integer` instead of `real`, where that is possible.
- `for` instead of `while`: the bounds are worked out and looked at only once.
- `integer` for a variable that is given values often: with a subrange each one is looked at. An index is looked at always, whatever its type.
- `var` for arrays and records as parameters, which are copied otherwise.
- `with`, and a pointer kept in a variable, instead of working out the same record again and again.
- Writing whole strings instead of characters.

## Pages {#pages}

Code is in pages of 7,680 bytes. A procedure must fit into one. If it does not as machine code, it stays P-code, and `c2n:` *name* `stays P-code` says so; if that is too large as well it is refused.

Those pages that are in use are in windows of the program's memory, and there are the more of them, the less memory the program has for its variables. A call to a procedure whose page is not there takes longer. That matters only when it happens thousands of times.

The option `-p` *list* puts procedures that call one another into one page. Each line of *list* begins with `page`, and has names; those that are not named are added at the end.
