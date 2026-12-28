# How fast it is {#speed}

A program is compiled when it is read, to codes that a small machine in assembler runs. These times were measured in the emulator, in thousandths of a second, on a CoCo 3 at 1.79 MHz with nothing else running:

| Form | 6309 | 6809 |
|----------------------------------|------|------|
| `(+ x y)`, integers up to 16383 | 0.06 | 0.08 |
| `(+ x y)`, larger ones with 31 bits | 0.7 | 1.0 |
| `(* x x)` with 100 figures | 47 | 86 |
| `(+ x y)`, floats | 4 | 6 |
| `(quotient x y)`, floats | 13 | 25 |
| `(sin x)` | 21 | 65 |
| `(car l)` | 0.08 | 0.12 |
| `(cons x y)` | 0.3 | 0.4 |
| `(aref v x)`, a vector | 0.2 | 0.3 |
| `(aref a x y)` | 1.7 | 4 |
| `(f x)` | 0.3 | 0.4 |
| `(funcall f x)`, *f* a variable | 0.3 | 0.4 |
| `#'f`, a function with a name | 0.9 | 2.8 |
| `(lambda () x)`, making it | 2.3 | 4.7 |
| a generic function with one argument | 0.7 | 0.9 |
| `(create (class <p>) 'x x)`, one slot | 11 | 18 |
| `(catch 'a (throw 'a 1))` | 2.3 | 3.1 |
| an error that `ignore-errors` takes | 10 | 17 |
| `(mapcar f l)`, 10 elements | 11 | 18 |
| `(format s "~D" x)` to a new string | 13 | 20 |

`(fib 15)`, which is 1,973 calls, takes 0.6 seconds, and 0.8 on a 6809.

**Collecting memory** takes 1.4 seconds (2.0) with nearly nothing in it, 2.2 (3.0) with a list of 10,000 pairs. It happens when no room is left. A program that makes less new objects has fewer pauses.

What helps:

- Integers up to 16383 rather than large ones, and these rather than floats.
- `while` and `for`, or a function that calls itself at the end, rather than `mapcar` or `map-into` with a small function. `map-into` takes 10 ms for each element, and more if the vector is large.
- `#'f` once before a loop, in a variable, rather than in it.
- A vector rather than a list if elements are wanted by number: `elt` walks along a list.
- `setf` of an element rather than a new list; `nreverse` for a list that was just made.
- For a large program `compile-file` (section 2.5) or an image (section 2.6): it starts sooner. It does not run faster.
