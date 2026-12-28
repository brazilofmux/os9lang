# Time and the system {#system}

`TIMER`
:   The seconds since midnight, a SINGLE, but always a whole number here: NitrOS-9 tells no parts of
    a second. (QBasic's changes 18 times in a second.)

`DATE$`, `TIME$`
:   The date as `12-28-2026`, and the time as `07:13:40`. They cannot be set here; NitrOS-9's `setime` does it.

`SLEEP` *seconds*
:   Waits so long. In QBasic a key ends it earlier, and without a number it waits for a key; here the compiler wants
    the number.

```{.basic .run .noqb}
PRINT LEN(DATE$); LEN(TIME$); MID$(TIME$, 3, 1)
PRINT TIMER = INT(TIMER): SLEEP 1: PRINT "a second later"
```

```{.output}
 10  8 :
-1
a second later
```

Memory cannot be reached with `PEEK` and `POKE`, and other programs not be started: `SHELL`, `CHAIN`, `RUN` and `COMMAND$` are not there yet.
