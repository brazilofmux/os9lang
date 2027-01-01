#!/bin/sh
# Run a command that uses lwasm and os9, in a folder: tools/box.sh FOLDER COMMAND ...
# With - for the folder: in a new, empty one that is removed afterwards, and with the standard input (tar goes in and out).
# The programs are those of this computer, if it has them (lwtools, ToolShed), else those of the container cmoc.
# OS9TOOLS=native: only the former; OS9TOOLS=localhost/cmoc:latest, or another image: that, with podman.
# The folder is the current one for the command; it must not count on its name, which is /w in a container.
[ $# -ge 2 ] || { echo "Usage: box.sh FOLDER|- COMMAND ..." >&2; exit 2; }
d=$1; shift; t=
if [ "$OS9TOOLS" = native ]; then t=native
elif [ -z "$OS9TOOLS" ]; then t=native; for p in lwasm os9 timeout; do command -v $p > /dev/null || t=localhost/cmoc:latest; done
else t=$OS9TOOLS; fi
i=; if [ "$d" = - ]; then i=-i; d=$(mktemp -d) || exit 1; trap 'rm -rf "$d"' EXIT; trap 'exit 1' HUP INT TERM; else exec < /dev/null; fi
d=$(cd "$d" && pwd) || exit 1
if [ $t = native ]; then (cd "$d" && LC_ALL=C exec "$@")
else podman run $i --rm --user 0:0 -v "$d":/w -w /w "$t" "$@"; fi
