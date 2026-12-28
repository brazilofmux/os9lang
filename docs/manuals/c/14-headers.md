# The other headers of the standard {#headers}

## assert.h {#assert-h}

`assert(`*a*`)`
:   If *a* is 0, writes where that was to `stderr`, and ends the program with the status 1. If the macro `NDEBUG` is defined before the header is included, `assert` is nothing.

```{.c .run .differs}
int n = 3;

assert(n > 0);
puts("so far");
assert(n < 3);
```

```{.output}
so far
prog.c, line 5: assertion failed: n < 3
```

`NDEBUG`
:   For the program to define: `c89 -DNDEBUG prog.c`.

## errno.h {#errno-h}

`errno`
:   An `int` in which functions leave what went wrong. Nothing sets it to 0 but the program.

It is the number that OS-9 gives, or one of the first two:

`EDOM`, `ERANGE`
:   1 and 2: an argument that a function of `math.h` cannot take; a result that is too large.

`ENOENT`, `EEXIST`, `EACCES`
:   216, 218, 214: there is no such file; there is one already; it may not be read or written.

`ENOMEM`, `ENOSPC`
:   207, 248: no memory; the disk is full.

```{.c .run .noqb}
int k;

fopen("nothere", "r");
printf("%d %s\n", errno, strerror(errno));
for (k = 207; k < 254; k++)
    if (strncmp(strerror(k), "error", 5)) printf("%d %s\n", k, strerror(k));
printf("%s\n", strerror(200));
```

```{.output}
216 file not found
207 out of memory
211 end of file
214 no permission
215 bad path name
216 file not found
218 file exists already
242 write protected
244 read error
245 write error
246 device not ready
248 disk full
250 file in use
error #200
```

## stdarg.h {#stdarg-h}

For functions with `...`:

`va_list`
:   The type of a variable that knows which argument comes next.

`va_start(`*list*`,` *last*`)`
:   Begins, behind the last parameter that has a name.

`va_arg(`*list*`,` *type*`)`
:   The next argument. It must have this type: `int` for anything smaller, and `double` for a `float`.

`va_end(`*list*`)`
:   At the end.

```{.c .run}
#include <stdio.h>
#include <stdarg.h>

int largest(int n, ...)
{
    va_list a;
    int k, most = -32767;

    va_start(a, n);
    while (n--) if ((k = va_arg(a, int)) > most) most = k;
    va_end(a);
    return most;
}

void note(char *form, ...)
{
    va_list a;

    va_start(a, form);
    printf("note: ");
    vprintf(form, a);
    va_end(a);
}

int main(void)
{
    note("%d %s\n", largest(4, 3, 17, -5, 8), "is it");
    return 0;
}
```

```{.output}
note: 17 is it
```

## setjmp.h {#setjmp-h}

`jmp_buf`
:   The type of a variable that keeps a place in the program.

`setjmp(`*b*`)`
:   Keeps this place, and gives 0.

`longjmp(`*b*`,` *n*`)`
:   Goes back there, out of any number of functions: that `setjmp` gives *n* now, or 1 if *n* is 0. The function with the `setjmp` must still be running.

```{.c .run}
#include <stdio.h>
#include <setjmp.h>

static jmp_buf top;

static void check(int n)
{
    if (n > 100) longjmp(top, n);
    printf("%d is fine\n", n);
}

int main(void)
{
    int n = setjmp(top);

    if (n) { printf("%d is too much\n", n); return 0; }
    check(5);
    check(500);
    check(6);
    return 0;
}
```

```{.output}
5 is fine
500 is too much
```

The variables have the values that they had at the `longjmp`, also those that are not `volatile`.

## stddef.h {#stddef-h}

`size_t`
:   `unsigned`: the type of what `sizeof` gives. `printf` wants `%u` for it here, elsewhere perhaps `%lu`; a cast to `int` is right everywhere.

`ptrdiff_t`
:   `int`: that of the difference of two pointers.

`wchar_t`
:   `char`, as there are no wide characters.

`NULL`
:   `((void *)0)`: a pointer to nothing.

`offsetof(`*type*`,` *field*`)`
:   How many bytes a field is behind the beginning of its struct.

```{.c .run}
struct pair { char a[3]; int b; };

printf("%d\n", (int)offsetof(struct pair, a[2]));
```

```{.output}
2
```

## time.h {#time-h}

NitrOS-9's clock has the time of the day where you are. There are no time zones, and no summer time. If nobody has set the clock it is wrong, of course.

`time_t`, `clock_t`
:   An `unsigned long`, the seconds since the beginning of 1970, up to the year 2105; and a `long`.

`time(`*&t*`)`
:   The time now. It also goes to *t*, if that is not `NULL`.

`clock()`
:   A time in sixtieths of a second, `CLOCKS_PER_SEC`, for the difference of two of them: it is not 0 when the program begins. It counts all time that passes, also that of other programs and of waiting.

`CLOCKS_PER_SEC`
:   How many of these are a second, 60.

`difftime(`*b*`,` *a*`)`
:   *b* - *a* in seconds, a `double`.

`struct tm`
:   A time in parts: `tm_sec`, `tm_min`, `tm_hour`, `tm_mday` (from 1), `tm_mon` (from 0), `tm_year` (from 1900), `tm_wday` (0 is Sunday), `tm_yday` (from 0), `tm_isdst` (always 0).

`localtime(`*&t*`)`, `gmtime(`*&t*`)`
:   The parts of a time, as the address of a `struct tm` which the next call changes. Both are the same here.

`mktime(`*&parts*`)`
:   The time of such parts. They need not be in their ranges, and are put right: day 40 of a month is one in the next month. `(time_t)-1` if it is before 1970 or after 2105.

`asctime(`*&parts*`)`, `ctime(`*&t*`)`
:   A string of 26 characters, such as `"Mon Dec 28 15:04:09 2026\n"`, of the parts or of a time. The next call changes it.

`strftime(`*s*`,` *n*`,` *format*`,` *&parts*`)`
:   Writes the parts into *s*, at most *n* characters with the 0. The result is how many without the 0; 0 if they were too many.

| In the format | |
|------|--------------------------------|
| `%a` `%A` | the day of the week, short and in full |
| `%b` `%B` | the month, short and in full |
| `%d` `%j` | the day of the month, and of the year |
| `%m` `%y` `%Y` | the month, the year with 2 and 4 digits |
| `%H` `%I` `%p` | the hour to 23, to 12, and `AM` or `PM` |
| `%M` `%S` | minute and second |
| `%U` `%W` `%w` | the week, beginning on Sunday or on Monday, and the day of the week from 0 |
| `%x` `%X` `%c` | the date, the time, and both |
| `%Z` `%%` | nothing, as there are no zones; and `%` |

```{.c .run}
struct tm t = { 0 };
time_t now;
char s[80];

t.tm_year = 126; t.tm_mon = 11; t.tm_mday = 28 + 4; t.tm_hour = 9;
now = mktime(&t);
printf("%s", ctime(&now));
strftime(s, 80, "%A, %d %B %Y, day %j, %I:%M %p|%x|%X", localtime(&now));
puts(s);
t.tm_mday++;
printf("%.0f\n", difftime(mktime(&t), now));
```

```{.output}
Fri Jan  1 09:00:00 2027
Friday, 01 January 2027, day 001, 09:00 AM|01/01/27|09:00:00
86400
```

## What is missing {#missing-headers}

`signal.h` and `locale.h` are not there. For the Break key see `_catch` in section 15.3; the locale is always `"C"`.
