# Limits {#limits}

| | Limit | Beyond it |
|------------------|--------------|--------------|
| a name | 31 characters | error -19 |
| a line, typed or in a file | 128 characters | the rest is the next line |
| a text at the prompt | 128 characters | error -18 |
| a text in a definition | 255 characters | error -18 |
| files that include each other | 3 | error -9 |
| the data stack | about 110 cells | not checked |
| the return stack | 512 bytes | not checked, but error -5 in calls of overlays |
| the dictionary of `forth` | about 13,300 bytes | error -8 |
| an overlay | 8192 bytes | error -8 |
| windows | 4 | not checked |
| blocks in memory | 2 | |
| the name of a block file | 38 characters | error -38 |
| what `REPLACES` takes | 32 characters | error -78 |
| the name of a saved program | 30 characters, 24 with overlays | error -19 |
| a cell | 16 bits | higher bits are lost |

```{.forth .run .hidden}
USING a2345678901234567890123456789012345678
USING a23456789012345678901234567890123456789
OVERLAY FULL 8192 ALLOT UNUSED . 1 ALLOT
END-OVERLAY
' 1+ 7 .
' DUP TURNKEY a1234567890123456789012345678901
```

```{.output}
? error -38
0 ? error -8
7
? error -19
```

## Differences from the standard {#differences}

All of these are described in their places:

- `KEY` shows the character (8.4).
- There is no message when a word is redefined, or when `IF` and `THEN` do not
  match; the standard asks for neither.
- `ENVIRONMENT?` knows nothing (7.4).
- `[COMPILE]` is missing, and so are the word sets that section 1.2 names.
- `CREATE-FILE` deletes a file with the same name instead of emptying it
  (11.1). That gives it new attributes.
- `BYE` does not write changed blocks (12.3).
