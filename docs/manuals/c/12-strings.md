# Strings and characters: string.h, ctype.h {#string}

## Copying {#strcpy}

`strcpy(`*to*`,` *from*`)`, `strcat(`*to*`,` *from*`)`
:   Copy a string, and add one behind another. The result is *to*. Nothing checks that there is enough room.

`strncpy(`*to*`,` *from*`,` *n*`)`
:   Copies *n* characters. If the string is shorter, the rest is filled with 0; if it is longer, **there is no 0 at the end**.

`strncat(`*to*`,` *from*`,` *n*`)`
:   Adds at most *n* characters, and always a 0.

`memcpy(`*to*`,` *from*`,` *n*`)`, `memmove(`*to*`,` *from*`,` *n*`)`
:   Copy *n* bytes, also those after a 0. If the two overlap it must be `memmove`.

`memset(`*to*`,` *c*`,` *n*`)`
:   Fills *n* bytes with *c*.

```{.c .run}
char s[20] = "one", t[6];

strcat(s, "-two");
strncat(s, "-three", 3);
puts(s);
strncpy(t, "ab", 5);
printf("%s %d\n", t, t[4]);
memmove(s + 1, s, 5);
puts(s);
memset(s, '*', 3);
puts(s);
```

```{.output}
one-two-th
ab 0
oone-to-th
***e-to-th
```

## Comparing and searching {#strcmp}

`strlen(`*s*`)`
:   How many characters it has, without the 0.

`strcmp(`*a*`,` *b*`)`, `strncmp(`*a*`,` *b*`,` *n*`)`, `memcmp(`*a*`,` *b*`,` *n*`)`
:   Below 0 if *a* comes before *b*, 0 if they are the same, above 0 if it comes after. Characters are compared as numbers from 0 to 255: `"Z"` comes
    before `"a"`. `strncmp` looks at *n* characters at most, `memcmp` at *n* bytes.

`strcoll(`*a*`,` *b*`)`, `strxfrm(`*to*`,` *from*`,` *n*`)`
:   As `strcmp`, and as `strcpy` with room for *n*, whose result is the length. There are no other alphabets here.

`strchr(`*s*`,` *c*`)`, `strrchr(`*s*`,` *c*`)`, `memchr(`*s*`,` *c*`,` *n*`)`
:   The address of the first *c*, the last one, and the first in *n* bytes; `NULL` if there is none. The 0 at the end can be looked for, too.

`strstr(`*s*`,` *what*`)`
:   Where the string *what* is in *s*, or `NULL`.

`strspn(`*s*`,` *set*`)`, `strcspn(`*s*`,` *set*`)`, `strpbrk(`*s*`,` *set*`)`
:   How many characters at the beginning are all in *set*; how many are all not in it; and the address of the first one that is, or `NULL`.

```{.c .run}
char *s = "hello, world";

printf("%d %d %d\n", (int)strlen(s), strcmp("abc", "abd") < 0,
    strncmp("abc", "abd", 2));
printf("%s | %s | %s\n", strchr(s, 'o'), strrchr(s, 'o'), strstr(s, "wor"));
printf("%d %d %s\n", (int)strspn(s, "ehl"), (int)strcspn(s, " ,"),
    strpbrk(s, "xyzw"));
printf("%d\n", strchr(s, 'q') == NULL);
```

```{.output}
12 1 0
o, world | orld | world
4 5 world
1
```

## Words {#strtok}

`strtok(`*s*`,` *set*`)`
:   The next word of *s*, whose words are separated by characters of *set*. The first call has the string, the others `NULL`. At the end `NULL`. The string
    is changed: each word gets a 0 behind it.

`strerror(`*n*`)`
:   What an `errno` means, a string (section 14.2).

```{.c .run}
char line[] = " set  x, 5";
char *p;

for (p = strtok(line, " ,"); p; p = strtok(NULL, " ,")) printf("<%s>", p);
puts("");
```

```{.output}
<set><x><5>
```

## Kinds of characters: ctype.h {#ctype}

*c* must be from 0 to 255, or `EOF`: a `char` that can be negative needs `(unsigned char)` before it. Characters above 127 are of no kind.

`isalpha(`*c*`)`, `isupper(`*c*`)`, `islower(`*c*`)`
:   Is it a letter, a capital, a small one? Not 0 if so, but not always 1.

`isdigit(`*c*`)`, `isxdigit(`*c*`)`, `isalnum(`*c*`)`
:   A digit, a hexadecimal digit, a letter or digit?

`isspace(`*c*`)`, `iscntrl(`*c*`)`
:   A blank, `\t`, `\n`, `\v`, `\f` or `\r`? One from 0 to 31, or 127?

`isprint(`*c*`)`, `isgraph(`*c*`)`, `ispunct(`*c*`)`
:   Something to be seen, or a blank? Without the blank? Neither letter nor digit?

`toupper(`*c*`)`, `tolower(`*c*`)`
:   The capital, or the small letter; what is no such letter stays.

```{.c .run}
char *p;

for (p = "Ab 3!"; *p; p++)
    printf("%c%s%s%s%s", toupper(*p), isalpha(*p) ? " letter" : "",
        isdigit(*p) ? " digit" : "", isspace(*p) ? " blank" : "",
        ispunct(*p) ? " mark\n" : "; ");
```

```{.output}
A letter; B letter;   blank; 3 digit; ! mark
```
