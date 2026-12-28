# Does the compiler call each function of the library with the result that it has? One that is said to have none, and has one, leaves it on
# the stack: a program with a loop runs until the stack is full. In cobol/: python3 tools/calls.py
import re, glob, sys
defs = {}
for f in glob.glob('lib/*.c'):
    for m in re.finditer(r'^((?:unsigned |struct \w+ )*\w+) (\**)(cb_\w+)\([^;{]*\)\s*(\{|$)', open(f).read(), re.M): defs[m[3]] = m[1] + m[2]
bad = 0
for f in glob.glob('src/*.c'):
    for m in re.finditer(r'\bcall\(([^;]*)\)', open(f).read()):
        last = m[1].split(',')[-1].strip()
        for n in re.findall(r'"(cb_\w+)"', m[1]):
            if n in defs and last in '01' and (defs[n] == 'void') != (last == '0'): print(f, n, 'is', defs[n], 'and is called with', last); bad = 1
sys.exit(bad)
