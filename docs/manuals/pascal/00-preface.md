# Preface {-}

This is the manual of the Pascal in os9lang, a set of languages for NitrOS-9
Level 2 on the Tandy Color Computer 3. It says what the language does here, what
happens at the edges, and what is left to the compiler. It is for someone who has programmed
before; it does not teach Pascal, but it has an example for nearly everything.

## What decides {-}

The language is that of the standard ISO 7185 of 1990, all of it: level 1, with
conformant arrays. What the standard says decides what is right here. It wants
each compiler to have a document that says how errors are treated, and what the compiler
decides itself: chapters 14 and 16 are that. A difference that is not named is a
defect: please report it at `github.com/brazilofmux/os9lang`.

Turbo Pascal's extensions, such as `string` and `unit`, are not part of it.

## How this manual is checked {-}

Most examples here are followed by what they write. All of those are
compiled and run under NitrOS-9 in an emulator, once on a 6309 and once on
a 6809, and must write exactly that (`tools/manual.py check pascal`).

They are also given to Free Pascal, another compiler, in its ISO mode on another computer
(`tools/manual.py referee pascal`), and where it does something else that was looked up in the standard. Its integers
have 32 bits, it writes reals with other widths, and it lets some things pass that the standard forbids.
The compiler also passes the Pascal Acceptance Test of Pascal-P5, one program that goes
through all features of ISO 7185 (`pascal/tools/pat.sh`). Nothing here has been tried on a real CoCo yet.

## Conventions {-}

Programs have a grey ground, and what they write a bar at its side:

```{.pascal .run}
program hello(output);
begin
   writeln('Hello, ', 2 + 3:1)
end.
```

```{.output}
Hello, 5
```

Many examples have no heading. Before their first line belongs:

```{.pascal}
program prog(input, output);
```

| Written | Is |
|-----|------------------------|
| `while` | to be typed as it is |
| *name* | to be replaced with something of yours |
| [ ... ] | may be left out |
| ... | may be repeated |
