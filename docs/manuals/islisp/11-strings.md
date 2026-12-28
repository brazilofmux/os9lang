# Characters and strings {#strings}

## Characters {#characters}

A character is an object of its own class, not a number, and not a string with one element. There are 256 of them, with the codes 0 to 255. How they are written is in section 3.4.

`(characterp` *object*`)`
:   `t` if it is a character.

`(char=` *a* *b*`)`, `(char/=` *a* *b*`)`
:   `t` if they are the same, or not the same. Large and small letters are not the same.

`(char<` *a* *b*`)`, `(char>` *a* *b*`)`, `(char<=` *a* *b*`)`, `(char>=` *a* *b*`)`
:   They compare by the code, which is ASCII: figures come before large letters, and these before small ones.

```{.islisp .run .values}
(list (char< #\a #\b) (char< #\a #\B) (char< #\9 #\A))   ⇒ (t nil t)
(char= #\a "a")                  ⇒ error: not a character: "a"
```

`(convert` *character* `<integer>)` is the code, and `(convert` *code* `<character>)` the way back. There is no function that makes a large letter of a small one. This does it:

```{.islisp .run .values}
(defun upcase (c)
  (if (and (char>= c #\a) (char<= c #\z))
      (convert (- (convert c <integer>) 32) <character>)
    c))
(list (upcase #\q) (upcase #\!))         ⇒ (#\Q #\!)
```

## Strings {#stringfunctions}

A string is a vector that has only characters, up to 8,188 of them. All functions for sequences take it (chapter 14), and `aref`. So these do much of the work: `length`, `elt`, `(setf (elt` ..., `subseq`.

`(stringp` *object*`)`
:   `t` if it is a string.

`(create-string` *n* [*character*]`)`
:   A new string with *n* characters, all of them *character*, or blanks.

`(string-append` *string* ...`)`
:   A new string: all of these, one after the other.

```{.islisp .run .values}
(string-append "Color" " " "Computer")   ⇒ "Color Computer"
(create-string 3 #\*)            ⇒ "***"
(let ((s (create-string 3 #\.))) (setf (elt s 1) #\o) s)     ⇒ ".o."
(subseq "NitrOS-9" 5 8)          ⇒ "S-9"
(elt "abc" 0)                    ⇒ #\a
(length "")                      ⇒ 0
```

A string that stands in the program must not be changed; the standard says so, but nothing prevents it here.

## Comparing strings {#stringcompare}

`(string=` *a* *b*`)`, `(string/=` *a* *b*`)`
:   `t` if both strings have the same characters, or if they do not.

`(string<` *a* *b*`)`, `(string>` *a* *b*`)`, `(string<=` *a* *b*`)`, `(string>=` *a* *b*`)`
:   They compare character by character, as `char<` does. A string is less than one that begins with it and goes on.

All of these return `t` or `nil`; the standard would allow any other object for true.

```{.islisp .run .values}
(string= "abc" "ABC")            ⇒ nil
(list (string< "abc" "abd") (string< "ab" "abc") (string< "b" "abc"))
                                 ⇒ (t t nil)
(string= 'abc "abc")             ⇒ error: not a string: abc
```

## Looking for something {#stringindex}

`(char-index` *character* *string* [*start*]`)`
:   The number of the first place, from *start* on, that has the character, or `nil`. It counts from the beginning of the string, whatever *start* is.

`(string-index` *part* *string* [*start*]`)`
:   The same for a string in a string: where it begins.

```{.islisp .run .values}
(char-index #\o "Color Computer")        ⇒ 1
(char-index #\o "Color Computer" 2)      ⇒ 3
(char-index #\z "Color Computer")        ⇒ nil
(string-index "Comp" "Color Computer")   ⇒ 6
```

*start* can be the string's length, too: then there is nothing to find. More is a `<program-error>`.

```{.islisp .run .values .differs}
(char-index #\a "abc" 3)         ⇒ nil
(char-index #\a "abc" 4)         ⇒ error: there is no element: 4
```
