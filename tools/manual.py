#!/usr/bin/env python3
"""The manuals, docs/manuals/NAME: their examples run, their books made.

  tools/manual.py check NAME [--cpu 6|9] [CHAPTER ...]   run the examples (both processors, or one)
  tools/manual.py words NAME                             what the language has and the manual does not name
  tools/manual.py build NAME [html|pdf|all]              build/manuals/NAME.html and .pdf
  tools/manual.py try NAME FILE ... [--cpu 6|9]          run files like an example, print what they write
  tools/manual.py referee NAME [CHAPTER ... | FILE ...]  run the examples in another compiler, too: clang, Free Pascal,
                                                         or for BASIC QBasic 1.1 itself: DOSMON is the
                                                         folder of github.com/brazilofmux/x86, QBASIC a QBASIC.EXE

A manual is a folder with manual.yaml (title, subtitle, status, chapters:)
and its chapters. An example is a block whose first class is the language:

  ```{.forth .run}         what it writes is in the ```{.output} block after it
  ```{.forth}              a fragment: shown, not run

  ```{.forth .run .hidden} run, but not in the book: for what the text only says

and with attributes, for .run:
  with="double.f file.f"   INCLUDE these of forth/ first
  args="#20k"              on the command line; cmd="forth63" instead of forth
  then="hi 1 2"            commands for the shell afterwards (; between two),
                           what they write follows in the same output
  file="name"              the block is a file that the next example needs

For C an example is a program, or, if it has no main, what stands in main:
  ```{.c .run .shell}      commands for the shell; the files before it are there
  opt="-g -n"  args="a b"  the compiler's options, the program's arguments
  also="two.c"             compiled and linked with it, a file="" from before; also in assembler, "two.asm"
  .whole                   a whole file, though it has no main
  .differs, .noqb          clang, the referee, writes something else; not for it
  NATIVE=1 in the environment: all in native code

For BASIC an example is a program, compiled here with bc and run with brun; if
bc refuses it, what it says is the output. More for it:
  ```{.basic .run .prompt} lines typed at basic, not a program
  input="Ada; 42"          what is typed at its INPUTs (; between two lines)
  .differs                 QBasic writes something else, and the text says so
  .noqb                    not for QBasic: files of OS-9, pictures, the clock

For Pascal an example without a program heading gets one, and is compiled here
with p7n and c2n; what p7 says is the output if it refuses it. More for it:
  .pcode                   not native code; PCODE=1 in the environment: all
  .differs, .noqb          Free Pascal, the referee, does something else; not for it

For COBOL an example without PROGRAM-ID is what stands in WORKING-STORAGE, a line
PROCEDURE DIVISION. and the statements, or only these; in free form. More for it:
  also="two.cob"           other programs that this one CALLs, a file="" from before
  .screen  keys="Ada<down> <enter>"  what is on the window at the end is the
                           output; .look: and the places that look otherwise
  .differs, .noqb          GnuCOBOL, the referee, does something else; not for it. GNUCOBOL
                           names a container with it, else cobc is taken; S32COB
                           names slow32-public's s32-cobol, to ask that one instead

For xBase an example is a program. More for it:
  .prompt                  what is typed at the prompt; the output is without its dots
  .screen  keys="Ada<down> <enter>"  the output is the screen at the end
  input="a; b"             lines for ACCEPT and the like; table="name" (preface): makes
                           a table, that each example has which names it
  as="dbase"               only dBASE III PLUS does the same (or clipper, none; else both must).
                           DBASE3 is a folder with it, DOSMON as above, ORACLE a container with Harbour
  .noqb                    not for these two; .wide: 80 characters in a line

For ISLISP an example is a program, or what is typed at the prompt. More for it:
  .values                  forms, each with ⇒ and its value, or what the error says, after it;
                           there is no ```{.output}. A form without ⇒ must not be an error
  .prompt                  typed at the prompt; the output is without its "> "
  .shell                   commands for the shell; the files before it are there
  input="Ada; 42"          what the program reads from the keyboard; also="two.lsp" a file="" from
                           before; one whose name is in the example is there anyway
  .differs, .noqb          Easy-ISLisp, the referee, does something else; not for it. EISL names a container with it

Forth's " ok" at the end of a line is left out. Needs what tools/run.sh
needs; for the 6809 NOS9 names a NitrOS-9 disk for it."""
import os, re, shutil, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor
from threading import Lock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MAN = os.path.join(ROOT, "docs", "manuals")
OUT = os.path.join(ROOT, "build", "manuals")
HOME = os.path.expanduser("~")
IMAGE = "localhost/cmoc:latest"
BATCH = 24                      # examples on one machine
WIDTH = 76                      # what fits a line of the book


def config(name):
    meta, chapters, inlist = {}, [], False
    for line in open(os.path.join(MAN, name, "manual.yaml"), encoding="utf-8"):
        line = line.split(" #")[0].rstrip()
        if not line or line.startswith("#"): continue
        if line == "chapters:": inlist = True
        elif inlist and line.strip().startswith("- "): chapters.append(line.strip()[2:])
        else:
            k, _, v = line.partition(":"); meta[k.strip()] = v.strip().strip('"')
    return meta, chapters


FENCE = re.compile(r"^```(?:\{([^}\n]*)\})?[ \t]*\n(.*?)^```[ \t]*$", re.M | re.S)
ATTR = re.compile(r'\.([\w-]+)|([\w-]+)="([^"]*)"')


class Example: pass


def examples(name, chapter):
    text = open(os.path.join(MAN, name, chapter), encoding="utf-8").read()
    blocks, found, files, bad = list(FENCE.finditer(text)), [], {}, []
    for i, m in enumerate(blocks):
        line = text.count("\n", 0, m.start()) + 1
        for k, l in enumerate(m[2].split("\n")):
            if len(l) > (WIDTH if ".wide" not in (m[1] or "") else 80): bad.append(f"{chapter}:{line + k + 1}: longer than {WIDTH} characters")
        classes = [c for c, _, _ in ATTR.findall(m[1] or "") if c]
        attrs = {k: v for _, k, v in ATTR.findall(m[1] or "") if k}
        if "file" in attrs: files[attrs["file"]] = m[2]
        if "run" not in classes: continue
        e = Example(); e.where = f"{chapter}:{line}"; e.text = m[2]; e.attrs = attrs; e.classes = classes; e.files = dict(files)
        if "values" in classes: e.want = m[2]; found.append(e); continue
        after = blocks[i + 1] if i + 1 < len(blocks) else None
        if not after or ".output" not in (after[1] or ""): bad.append(f"{e.where}: no output after it"); continue
        e.want = after[2]; found.append(e)
    return found, bad


def lines(text):
    r = [l.rstrip() for l in text.split("\n")]
    while r and not r[-1]: r.pop()
    return r


def podman(folder, script):
    return subprocess.run(["podman", "run", "--rm", "--user", "0:0", "-v", folder + ":/w", IMAGE, "sh", "-c", "cd /w; " + script],
                          capture_output=True, text=True)


def ini(cpu, w):
    text = open(os.environ.get("VCC_CONFIG", HOME + "/.config/vcc/vcc.ini"), encoding="latin-1", newline="").read().replace("\r", "")
    get = lambda k: re.search("^" + re.escape(k) + "=(.*)$", text, re.M)[1]
    put = lambda k, v: re.sub("^" + re.escape(k) + "=.*$", lambda m: k + "=" + v, text, flags=re.M)
    if cpu == "9":
        if "NOS9" not in os.environ: sys.exit("manual: NOS9 must name a NitrOS-9 disk for the 6809 (or say --cpu 6)")
        shutil.copy(os.environ["NOS9"], w + "/boot.dsk"); text = put("VHDImage", ""); text = put("CpuType", "0")
    else:
        shutil.copy(get("Disk#0"), w + "/boot.dsk")
        subprocess.run(["cp", "-c", get("VHDImage"), w + "/hd.vhd"], check=True); text = put("VHDImage", w + "/hd.vhd")
    text = put("Disk#0", w + "/boot.dsk")
    open(w + "/run.ini", "w", encoding="latin-1").write(text)


def write(path, text):
    with open(path, "w", encoding="latin-1") as f: f.write(text)


class Forth:
    "Each example is the input of a forth of its own"
    unused = re.compile(r" ok$", re.M)
    command = "forth"
    extra = ("double.f", "string.f", "file.f")          # not there at the start

    def disk(cpu):
        d = f"{OUT}/forth{cpu}.dsk"; os.makedirs(OUT, exist_ok=True)
        src = [f"{ROOT}/forth/{f}" for f in os.listdir(ROOT + "/forth") if f.endswith((".f", ".asm"))]
        if not os.path.exists(d) or os.path.getmtime(d) < max(map(os.path.getmtime, src)):
            if os.path.exists(d): os.remove(d)
            env = dict(os.environ, ENG="9" if cpu == "9" else ""); env.pop("CPU", None)
            if subprocess.run([ROOT + "/tools/build.sh"], capture_output=True).returncode: sys.exit("manual: tools/build.sh failed")
            r = subprocess.run([ROOT + "/tools/disk.sh", d], capture_output=True, text=True, env=env)
            if r.returncode or "? error" in r.stdout: sys.exit("manual: no disk with the Forth: " + r.stdout + r.stderr)
        return d

    def put(e, n, w):
        text, cmds = Forth.commands(e, n); write(f"{w}/in/e{n}", text); return cmds

    def commands(e, n):
        t = "".join(f"INCLUDE {f}\n" for f in e.attrs.get("with", "").split()) + e.text
        if not re.search(r"^BYE\s*$", t, re.M | re.I): t += "BYE\n"
        c = [f"{e.attrs.get('cmd', 'forth')} {e.attrs.get('args', '')} <e{n} >o{n}a"]
        for k, s in enumerate(filter(None, e.attrs.get("then", "").split(";"))): c.append(f"{s.strip()} >o{n}{'bcdefgh'[k]}")
        return t, c

    def clean(text):
        out = []
        for l in text.split("\n"):
            if l == " ok": continue
            out.append(re.sub(r" ok$", "", l))
        return "\n".join(out)

    def words():
        w = {}
        s = open(ROOT + "/forth/kernel.asm").read()
        for m in re.finditer(r"HDR +\S+[^\n]*\n +fcc +(.)(.*?)\1", s): w.setdefault(m[2], "kernel")
        for f in ("core", "save", "overlay", "ovsave", "block", "edit", "double", "string", "file"):
            s = re.sub(r"(^|\s)\\ .*$", "", open(f"{ROOT}/forth/{f}.f").read(), flags=re.M)
            for m in re.finditer(r'(?:^|\s)(?::|CREATE|VARIABLE|2VARIABLE|CONSTANT|VALUE|2VALUE|DEFER|OVERLAY)\s+(\S+)', s):
                if f == "edit" and f"PUBLIC {m[1]}\n" not in s and m[1] != "EDITOR": continue      # it stays in the overlay
                if not (m[0].split()[0] == "CREATE" and m[1] in ("HERE", "DOCON", "DODEFER", "0", ",", "ALLOT", ";")): w.setdefault(m[1], f + ".f")
        w.pop("IMMEDIATE", None); w["IMMEDIATE"] = "kernel"
        return w


class Basic:
    command = ""
    extra = ()
    DIR = ROOT + "/basic"

    def disk(cpu):
        d = f"{OUT}/basic{cpu}.dsk"; os.makedirs(OUT, exist_ok=True); b = Basic.DIR + "/build"; n = "/9" if cpu == "9" else ""; c = ROOT + "/c/build" + n
        files = {f"{c}/crun": "crun", f"{c}/crunlib": "crunlib", f"{b}{n}/brun": "brun", f"{b}{n}/brunlib": "brunlib", f"{b}/basiccmd": "basic", f"{b}{n}/basic.pc": "basic1"}
        for f in files:
            if not os.path.exists(f): sys.exit(f"manual: {f} is not there: basic/tools/build.sh and build9.sh make it")
        if not os.path.exists(d) or os.path.getmtime(d) < max(map(os.path.getmtime, files)):
            w = tempfile.mkdtemp()
            for f, t in files.items(): shutil.copy(f, f"{w}/{t}")
            t = " ".join(files.values())
            r = podman(w, f"os9 format -e -t80 -ds -dd -q d.dsk && os9 makdir d.dsk,CMDS && for f in {t}; do os9 copy $f d.dsk,CMDS/$f && os9 attr -q -e -r -w -pe -pr d.dsk,CMDS/$f || exit 1; done")
            if r.returncode: sys.exit("manual: no disk with BASIC: " + r.stderr)
            shutil.copy(w + "/d.dsk", d); shutil.rmtree(w)
        return d

    def typed(e): return "".join(l.strip() + "\n" for l in e.attrs["input"].split(";")) if "input" in e.attrs else ""

    def put(e, n, w):
        "The commands that run it, or what the compiler says"
        if "prompt" in e.classes:
            write(f"{w}/in/i{n}", e.text + "SYSTEM\nY\n"); return [f"basic <i{n} >o{n}a >>o{n}b"]
        b = Basic.DIR + "/build"; t = f"{w}/c{n}"; write(t + ".bas", e.text)
        r = subprocess.run([b + "/bc", t + ".bas", t + ".p", t + ".q"], capture_output=True, text=True)
        if r.stdout.strip(): return r.stdout
        r = subprocess.run([sys.executable, ROOT + "/pascal/tools/pasm.py", "-B", t + ".p", t + ".q", f"{w}/bin/p{n}"], capture_output=True, text=True)
        if r.returncode: return r.stdout + r.stderr
        write(f"{w}/in/i{n}", Basic.typed(e)); return [f"brun p{n} <i{n} >o{n}a >>o{n}b"]

    def clean(text):
        if text.startswith("BASIC for NitrOS-9"):
            text = text.split("\n", 1)[1]
            text = re.sub(r"(OK\n)?(The program is not saved\. Go on \(y/n\)\? ?\n?)?(OK\n)*\Z", "", text)
        return text

    def words():
        s = open(Basic.DIR + "/src/bc.pas").read()
        return {w: "bc" for w in "".join(re.findall(r"^   words\('(.*?)'\);", s, re.M)).split()}

    # ---- the referee
    def qbasic(e):
        "What QBasic writes, or its message"
        qb = os.environ.get("QBASIC"); dm = os.environ.get("DOSMON")
        if not qb or not dm: sys.exit("manual: QBASIC and DOSMON must say where they are")
        prog = re.sub(r"(?im)(^|:|\bTHEN|\bELSE)([ \t]*(?:\d+ )?[ \t]*)END(?=[ \t]*($|:|'|ELSE\b))", r"\1\2SYSTEM", e.text)
        m = re.search(r"(?im)^[ \t]*(\d+ )?[ \t]*(SUB|FUNCTION)\b", prog)
        at = m.start() if m else len(prog)
        prog = prog[:at] + "SYSTEM\n" + prog[at:]
        d = tempfile.mkdtemp()
        try:
            shutil.copy(qb, d + "/QBASIC.EXE")
            with open(d + "/PROG.BAS", "w", encoding="cp437", newline="") as f: f.write(prog.replace("\n", "\r\n"))
            for f, t in e.files.items():
                with open(f"{d}/{f}", "w", encoding="cp437", newline="") as h: h.write(t.replace("\n", "\r\n"))
            try: subprocess.run([dm + "/dos-monster", "-m", "386", "-W", "-C", d, "-transcript", d + "/t", "-D", d + "/s", "-T", os.environ.get("QBTIME", "12"), "QBASIC.EXE", "/RUN", "PROG.BAS"],
                input=Basic.typed(e).replace("\n", "\r").encode(), capture_output=True, timeout=60, cwd=d)
            except subprocess.TimeoutExpired: pass
            get = lambda f: open(d + f, encoding="utf-8").read() if os.path.exists(d + f) else ""
            text, screen = get("/t"), get("/s")
            if "<  OK  >" in screen:
                box = []
                for r in screen.split("\n"):
                    if "<  OK  >" in r: break
                    m = re.search("\u2502([^\u2502]*)\u2502[^\u2502]*$", r) if r.count("\u2502") < 4 else re.search("\u2502[^\u2502]*\u2502([^\u2502]*)\u2502", r)
                    if "\u250c" in r: box = []
                    elif m and m[1].strip(): box.append(m[1].strip())
                return None, " ".join(box)
            if not text or "File  Edit  View" in screen: return None, "it did not end"
            return text, ""
        finally: shutil.rmtree(d, ignore_errors=True)


class C:
    command = ""
    extra = ()
    first = "-x\n"              # a program that ends with an error does not stop the rest
    DIR = ROOT + "/c"
    other = "clang"
    HEADERS = "stdio.h stdlib.h string.h ctype.h limits.h float.h math.h stddef.h stdarg.h setjmp.h time.h errno.h assert.h".split()

    def disk(cpu):
        "With the compiler, too: for what is typed at the shell"
        d = f"{OUT}/c{cpu}.dsk"; os.makedirs(OUT, exist_ok=True); b = C.DIR + "/build"; n = b + ("/9" if cpu == "9" else "")
        files = {f"{n}/crun": "CMDS/crun", f"{n}/crunlib": "CMDS/crunlib", f"{b}/c89": "CMDS/c89", f"{b}/clib{'9' if cpu == '9' else ''}": "CC/clib"}
        for p in ("cc0", "c1", "c2", "c2n", "c3"): files[f"{n}/{p}.pc"] = "CMDS/" + p
        for f in os.listdir(C.DIR + "/include"): files[f"{C.DIR}/include/{f}"] = "CC/" + f
        for f in files:
            if not os.path.exists(f): sys.exit(f"manual: {f} is not there: c/tools/build.sh makes it")
        if not os.path.exists(d) or os.path.getmtime(d) < max(map(os.path.getmtime, files)):
            w = tempfile.mkdtemp(); os.mkdir(w + "/CMDS"); os.mkdir(w + "/CC")
            for f, t in files.items(): shutil.copy(f, f"{w}/{t}")
            r = podman(w, "os9 format -e -t80 -ds -dd -q d.dsk && os9 makdir d.dsk,CMDS && os9 makdir d.dsk,CC && for f in CMDS/*; do os9 copy $f d.dsk,$f && os9 attr -q -e -r -w -pe -pr d.dsk,$f || exit 1; done; "
                          "for f in CC/*; do case $f in *.h) os9 copy -l $f d.dsk,$f;; *) os9 copy $f d.dsk,$f;; esac || exit 1; done")
            if r.returncode: sys.exit("manual: no disk with C: " + r.stderr)
            shutil.copy(w + "/d.dsk", d); shutil.rmtree(w)
        return d

    def text(e):
        "The whole program: an example without main is what stands in main, with all headers"
        if re.search(r"\bmain\s*\(", e.text) or "whole" in e.classes: return e.text
        return "".join(f"#include <{h}>\n" for h in C.HEADERS) + "int main(void)\n{\n#line 1\n" + e.text + "return 0;\n}\n"

    def folder(e, d):
        os.makedirs(d, exist_ok=True)
        for f, t in {**e.files, "prog.c": C.text(e)}.items(): write(f"{d}/{f}", t)
        return ["prog.c"] + e.attrs.get("also", "").split()

    def put(e, n, w):
        if "shell" in e.classes: return [f"{l} {'' if '>' in l else f'>o{n}{chr(97 + k)} >>o{n}{chr(97 + k)}x'}" for k, l in enumerate(filter(None, e.text.split("\n")))]
        d = f"{w}/c{n}"; b = C.DIR + "/build/"; objs = []; said = ""; nine = os.path.basename(w).startswith("cpu9"); opts = e.attrs.get("opt", "").split()
        native = "-n" in opts or os.environ.get("NATIVE"); opts = [o for o in opts if o != "-n"]
        sh = lambda *a: subprocess.run(a, capture_output=True, text=True, cwd=d, encoding="latin-1")
        for f in C.folder(e, d):
            o = os.path.splitext(f)[0] + ".o"
            if f.endswith(".asm"):
                r = sh("python3", C.DIR + "/tools/asm.py", *(["-9"] if nine else []), f, o); said += r.stdout + r.stderr; objs.append(o); continue
            r = sh(b + "c1", *opts, "-I" + C.DIR + "/include", f, "t.p"); said += r.stdout + r.stderr
            if r.returncode: continue
            r = sh(b + ("c2n" if native else "c2"), *(["-9"] if native and nine else []), "t.p", o); said += r.stdout + r.stderr; objs.append(o)
        if said: return said
        r = sh(b + "c3", *objs, b + ("clib9" if nine else "clib"), f"{w}/bin/p{n}"); said = r.stdout + r.stderr
        if r.returncode or said.strip(): return said
        write(f"{w}/in/i{n}", Basic.typed(e)); return [f"crun p{n} {e.attrs.get('args', '')} <i{n} >o{n}a >>o{n}b"]

    def clean(text): return text

    def words():
        w = {k: "a keyword" for k in "auto break case char const continue default do double else enum extern float for goto if int long register return short signed sizeof static struct switch typedef union unsigned void volatile while".split()}
        for k in "define undef include if ifdef ifndef elif else endif line error pragma defined __FILE__ __LINE__ __DATE__ __TIME__ __STDC__".split(): w[k if k[0] == "_" or k == "defined" else "#" + k] = "the preprocessor"
        for h in sorted(os.listdir(C.DIR + "/include")):
            t = re.sub(r"/\*.*?\*/", "", open(f"{C.DIR}/include/{h}").read(), flags=re.S); own = h in ("os9.h",)
            for m in re.finditer(r"^#define (\w+)", t, re.M):
                if own and not re.match(r"_OS9_H", m[1]) or m[1][0] != "_": w.setdefault(m[1], h)
            t = re.sub(r"^#.*$", "", t, flags=re.M)
            for m in re.finditer(r"(\w+)\)?\((?!\*)[^;{}]*?\)\s*(?=[;,])", t):
                if (own or m[1][0] != "_") and len(m[1]) > 1: w.setdefault(m[1], h)
            for m in re.finditer(r"typedef[^;{]*(?:\{[^}]*\})?[^;]*?(\w+)(?:\[\d+\])?;", t): w.update({m[1]: h} if len(m[1]) > 1 else {})
        return w

    def entry(w):
        "`fopen(` *name* `, ` ... is about fopen: what the index has of a piece in backquotes"
        w = re.sub(r"^int main.*", "main", w.strip()); w = re.sub(r"\s*(\(\)?|[:;\"<])$", "", w)
        return w if re.fullmatch(r"[#-]?\w+( \w+)?|##?", w) else ""

    # ---- the referee: clang. For another processor whose int has 16 bits it says what C of 1989 allows, with our
    # headers; and here it runs the program, looking for what the standard leaves undefined
    def referee(e):
        d = tempfile.mkdtemp()
        try:
            fs = C.folder(e, d); sh = lambda *a, **k: subprocess.run(a, capture_output=True, text=True, cwd=d, encoding="latin-1", **k)
            opts = [o for o in e.attrs.get("opt", "").split() if o[:2] in ("-D", "-I")]
            r = sh("clang", "-target", "msp430", "-nostdinc", "-I" + C.DIR + "/include", "-std=c89", "-pedantic-errors", "-Wno-main", "-Wno-parentheses", "-Wno-main-return-type", "-Wno-return-mismatch", "-Wno-incompatible-library-redeclaration", "-fno-builtin", "-fsyntax-only", *opts, *fs)
            if r.returncode: return None, "refused: " + "; ".join(re.findall(r"error: (.*)", r.stderr)[:3])
            r = sh("clang", "-std=c89", "-w", "-Wno-error", "-Wno-parentheses", "-fsanitize=undefined", "-fno-sanitize-recover=undefined", *opts, *fs, "-o", "x")
            if r.returncode: return None, "not here: " + "; ".join(re.findall(r"error: (.*)", r.stderr)[:3])
            try: r = sh(d + "/x", *e.attrs.get("args", "").split(), input=Basic.typed(e), timeout=10)
            except subprocess.TimeoutExpired: return None, "it did not end"
            m = re.search(r"runtime error: (.*)", r.stderr)
            return (None, "undefined: " + m[1]) if m else (r.stdout + ("\n" if r.stdout and r.stderr and r.stdout[-1] != "\n" else "") + "\n".join([l for l in r.stderr.split("\n") if "uses gets()" not in l][:5]), "")
        finally: shutil.rmtree(d, ignore_errors=True)

    def agree(ours, msg): return bool(ours) and (msg.startswith("refused") and ours[0].startswith("c1: ") or "linker" in msg and ours[0].startswith("c3: "))


class Pascal:
    command = ""
    extra = ()
    first = "-x\n"
    DIR = ROOT + "/pascal"
    other = "Free Pascal"
    TURBO = """pchar single double extended comp shortint byte word longint inc dec hi lo swap sizeof exit randomize upcase random frac int pi length copy pos
        concat insert delete str val assign close append erase rename flush seek blockread truncate paramstr pointer getmem freemem mark release move fillchar break
        continue include exclude high low typeof addr memavail maxavail ioresult seekeof seekeoln filepos filesize randseed filemode exitproc exitcode erroraddr
        inoutres heaperror chdir mkdir rmdir getdir fail runerror blockwrite paramcount""".split()          # (of the compiler's other dialect)

    def disk(cpu):
        "With the compiler, as C's"
        d = f"{OUT}/pascal{cpu}.dsk"; os.makedirs(OUT, exist_ok=True); c = C.DIR + "/build"; p = Pascal.DIR + "/build"; nine = "/9" if cpu == "9" else ""
        files = {f"{c}{nine}/crun": "CMDS/crun", f"{c}{nine}/crunlib": "CMDS/crunlib", f"{c}/c89": "CMDS/c89", f"{p}/pc": "CMDS/pc", f"{p}{nine}/p7n.pc": "CMDS/p7n", f"{p}/p7lib{'9' if nine else ''}": "CC/p7lib"}
        for f in ("cc0", "c2", "c2n", "c3"): files[f"{c}{nine}/{f}.pc"] = "CMDS/" + f
        for f in files:
            if not os.path.exists(f): sys.exit(f"manual: {f} is not there: c/tools/build.sh, pascal/tools/build.sh and rt.sh make it")
        here = p + "/p7nhere"                           # p7n with the tables that it has on the CoCo
        if not os.path.exists(here) or os.path.getmtime(here) < os.path.getmtime(p + "/p7nc.pas"):
            r = subprocess.run(["fpc", "-Miso", "-Sa", "-Cr", "-Co", "-O1", "-op7nhere", "p7nc.pas"], capture_output=True, text=True, cwd=p)
            if r.returncode: sys.exit("manual: no p7nhere: " + r.stdout[-500:])
        if not os.path.exists(d) or os.path.getmtime(d) < max(map(os.path.getmtime, files)):
            w = tempfile.mkdtemp(); os.mkdir(w + "/CMDS"); os.mkdir(w + "/CC")
            for f, t in files.items(): shutil.copy(f, f"{w}/{t}")
            r = podman(w, "os9 format -e -t80 -ds -dd -q d.dsk && os9 makdir d.dsk,CMDS && os9 makdir d.dsk,CC && for f in CMDS/*; do os9 copy $f d.dsk,$f && os9 attr -q -e -r -w -pe -pr d.dsk,$f || exit 1; done; os9 copy CC/p7lib d.dsk,CC/p7lib")
            if r.returncode: sys.exit("manual: no disk with Pascal: " + r.stderr)
            shutil.copy(w + "/d.dsk", d); shutil.rmtree(w)
        return d

    def text(e):
        "An example without a heading gets one, on its first line, so that the lines' numbers stay"
        t = re.sub(r"\{.*?\}|\(\*.*?\*\)", "", e.text, flags=re.S)
        return e.text if re.match(r"\s*program\b", t, re.I) or "whole" in e.classes else "program prog(input, output); " + e.text

    def put(e, n, w):
        if "shell" in e.classes: return C.put(e, n, w)
        d = f"{w}/c{n}"; os.makedirs(d, exist_ok=True); b = C.DIR + "/build/"; p = Pascal.DIR + "/build/"; nine = os.path.basename(w).startswith("cpu9")
        write(d + "/prog.pas", Pascal.text(e)); sh = lambda *a: subprocess.run(a, capture_output=True, text=True, cwd=d, encoding="latin-1")
        r = sh(p + "p7nhere", "prog.pas", "t.p"); said = r.stdout + r.stderr
        if r.returncode or re.search("^p7: ", said, re.M): return said
        r = sh(b + ("c2" if "pcode" in e.classes or os.environ.get("PCODE") else "c2n"), *(["-9"] if nine and not ("pcode" in e.classes or os.environ.get("PCODE")) else []), "t.p", "t.o")
        if r.returncode: return said + r.stdout + r.stderr
        r = sh(b + "c3", "t.o", p + ("p7lib9" if nine else "p7lib"), f"{w}/bin/p{n}")
        if r.returncode: return said + r.stdout + r.stderr
        write(f"{w}/in/i{n}", Basic.typed(e)); return [f"crun p{n} {e.attrs.get('args', '')} <i{n} >o{n}a >>o{n}b"]

    def clean(text): return text

    def words():
        s = open(Pascal.DIR + "/src/scan.pas").read() + open(Pascal.DIR + "/src/parse.pas").read()
        w = {m[1]: "a reserved word" for m in re.finditer(r"setkw\(\d+, *'(\w+) *'", s)}
        for m in re.findall(r"stdid\('(\w+) *'", s):
            if m == "halt" or m not in Pascal.TURBO: w.setdefault(m, "a required name")
        for x in ("forward", "nil", "otherwise"): w.setdefault(x, "a directive or extension")
        return w

    def entry(w):
        w = re.sub(r"\s*(\(\)?|[:;])$", "", w.strip())
        return w if re.fullmatch(r"-?[A-Za-z]\w*|\{\$\w\+\}", w) else ""

    # ---- the referee: Free Pascal in its ISO mode, with all its checks. Its integers have 32 bits, and its reals other widths
    def referee(e):
        d = tempfile.mkdtemp()
        try:
            for f, t in e.files.items(): write(f"{d}/{f}", t)
            write(d + "/prog.pas", Pascal.text(e)); sh = lambda *a, **k: subprocess.run(a, capture_output=True, text=True, cwd=d, encoding="latin-1", **k)
            r = sh("fpc", "-Miso", "-Cr", "-Co", "-Ct", "-gl", "-vew", "-oprog", "prog.pas")
            if r.returncode: return None, "refused: " + "; ".join(re.findall(r"(?:Error|Fatal): (.*)", r.stdout)[:3])
            try: r = sh(d + "/prog", *e.attrs.get("args", "").split(), input=Basic.typed(e), timeout=10)
            except subprocess.TimeoutExpired: return None, "it did not end"
            m = re.search(r"Runtime error (\d+)", r.stdout + r.stderr)
            return (r.stdout + ("\n" if r.stdout and r.stdout[-1] != "\n" else "") + "crun: runtime error " + m[1], "") if m else (r.stdout, "")
        finally: shutil.rmtree(d, ignore_errors=True)

    def agree(ours, msg): return bool(ours) and msg.startswith("refused") and ours[0].startswith("p7: ")

    def same(ours, theirs):
        "True or true (the standard leaves it open); and an error where we have one, whatever its name"
        plain = lambda ls: [re.sub(r"^crun: (line|runtime error) .*", "crun: an error", re.sub("True|False", lambda m: m[0].lower(), l)) for l in ls]
        return plain(ours) == plain(theirs)


class Cobol:
    command = ""
    everywhere = True
    extra = ()
    first = "-x\n"
    DIR = ROOT + "/cobol"
    batch = 12                  # a program with tables has 50K
    other = "slow32-public's compiler" if "S32COB" in os.environ else "GnuCOBOL"

    def shell(e): return "shell" in e.classes

    def disk(cpu, full=False):
        "crun; and the compiler, too, for what is typed at the shell"
        d = f"{OUT}/cobol{cpu}{'c' if full else ''}.dsk"; os.makedirs(OUT, exist_ok=True); c = C.DIR + "/build"; b = Cobol.DIR + "/build"; nine = "/9" if cpu == "9" else ""
        files = {f"{c}{nine}/crun": "CMDS/crun", f"{c}{nine}/crunlib": "CMDS/crunlib"}
        if full:
            files.update({f"{b}/cobol": "CMDS/cobol", f"{b}{nine}/cob1.pc": "CMDS/cob1", f"{b}/coblib{'9' if nine else ''}": "CC/coblib"})
            for f in ("cc0", "c2n", "c3"): files[f"{c}{nine}/{f}.pc"] = "CMDS/" + f
        for f in files:
            if not os.path.exists(f): sys.exit(f"manual: {f} is not there: c/tools/build.sh and cobol/tools/build.sh make it")
        if not os.path.exists(d) or os.path.getmtime(d) < max(map(os.path.getmtime, files)):
            w = tempfile.mkdtemp(); os.mkdir(w + "/CMDS"); os.mkdir(w + "/CC")
            for f, t in files.items(): shutil.copy(f, f"{w}/{t}")
            r = podman(w, "os9 format -e -t80 -ds -dd -q d.dsk && os9 makdir d.dsk,CMDS && os9 makdir d.dsk,CC && for f in CMDS/*; do os9 copy $f d.dsk,$f && os9 attr -q -e -r -w -pe -pr d.dsk,$f || exit 1; done; [ ! -f CC/coblib ] || os9 copy CC/coblib d.dsk,CC/coblib")
            if r.returncode: sys.exit("manual: no disk with COBOL: " + r.stderr)
            shutil.copy(w + "/d.dsk", d); shutil.rmtree(w)
        return d

    def wrapped(e): return not re.search(r"PROGRAM-ID|^ *COPY +program", e.text, re.I) and "whole" not in e.classes

    def text(e):
        "The whole program. What goes around an example stands on its first line, so that the lines' numbers stay"
        if not Cobol.wrapped(e): return e.text
        t = e.text if e.text.endswith("\n") else e.text + "\n"
        data = re.search(r"^PROCEDURE DIVISION", t, re.M | re.I)
        early = re.match(r"(SPECIAL-NAMES|INPUT-OUTPUT SECTION|FILE-CONTROL)\b", t, re.I)
        head = "IDENTIFICATION DIVISION. PROGRAM-ID. PROG. "
        if early:
            head += "ENVIRONMENT DIVISION. " + {"S": "CONFIGURATION SECTION. ", "I": "", "F": "INPUT-OUTPUT SECTION. "}[early[1][0].upper()]
            if not re.search(r"^DATA DIVISION", t, re.M | re.I): t = re.sub(r"^(FILE|WORKING-STORAGE) SECTION\.", r"DATA DIVISION. \g<0>", t, count=1, flags=re.M | re.I)
        elif not data: head += "PROCEDURE DIVISION. "
        elif re.match(r"(FILE|WORKING-STORAGE|LINKAGE|SCREEN|REPORT) SECTION", t, re.I): head += "DATA DIVISION. "
        elif not re.match("PROCEDURE", t, re.I): head += "DATA DIVISION. WORKING-STORAGE SECTION. "
        return head + t + ("" if re.search(r"^END PROGRAM|STOP RUN|GOBACK", t, re.M | re.I) or "nostop" in e.classes else "STOP RUN.\n")

    def folder(e, d):
        os.makedirs(d, exist_ok=True)
        for f, t in {**e.files, "prog.cob": Cobol.text(e)}.items(): write(f"{d}/{f}", t)
        return ["prog.cob"] + e.attrs.get("also", "").split()

    def typed(e):
        if "keys" not in e.attrs: return Basic.typed(e)
        return "".join(chr(Cobol.keys()[t[1:-1]]) if len(t) > 1 else t for t in re.findall(r"<\w+>|.", e.attrs["keys"]))

    def keys():
        s = open(Cobol.DIR + "/tools/scr.py").read(); return {**eval(re.search(r"^KEYS = (dict\(.*\))$", s, re.M)[1]), "del": 7, "break": 5}

    def put(e, n, w):
        if "shell" in e.classes: return C.put(e, n, w)
        d = f"{w}/c{n}"; b = C.DIR + "/build/"; c = Cobol.DIR + "/build/"; nine = os.path.basename(w).startswith("cpu9")
        sh = lambda *a: subprocess.run(a, capture_output=True, text=True, cwd=d, encoding="latin-1")
        fs = Cobol.folder(e, d); objs = []; said = ""; form = ["-free"] if Cobol.wrapped(e) else []
        for k, f in enumerate(fs):
            o = f[:-4] + ".o"
            r = sh(c + "cob1", *form, *(["-called"] if k else ["-with=" + x for x in fs[1:]]), f, "t.p"); said += r.stdout + r.stderr
            if r.returncode: continue
            r = sh(b + "c2n", *(["-9"] if nine else []), "t.p", o); said += r.stdout + r.stderr; objs.append(o)
        if said: return said
        r = sh(b + "c3", *objs, c + ("coblib9" if nine else "coblib"), f"{w}/bin/p{n}")
        if r.returncode: return r.stdout + r.stderr
        write(f"{w}/bin/i{n}", Cobol.typed(e) if "keys" in e.attrs else Cobol.typed(e).replace("\n", "\r")); return [f"crun p{n} {e.attrs.get('args', '')} <i{n} >o{n}a >>o{n}b"]

    def clean(text): return text

    def after(e, text, raw):
        "The window of an example with .screen"
        if "screen" not in e.classes or raw is None: return text
        with tempfile.NamedTemporaryFile() as f:
            f.write(raw); f.flush()
            r = subprocess.run([sys.executable, Cobol.DIR + "/tools/scr.py", "show", f.name], capture_output=True, text=True).stdout
        ls = r.split("\n"); cut = max((k for k, l in enumerate(ls) if l == "-- cleared"), default=-1); ls = ls[cut + 1:]
        return "\n".join(l for l in ls if "look" in e.classes or not re.match(r"  -- line |cursor \d", l))

    def words():
        w = {x: "a word" for x in open(Cobol.DIR + "/src/words.txt").read().split()}
        for f in sorted(os.listdir(Cobol.DIR + "/src")):
            if not f.endswith(".c"): continue
            s = open(f"{Cobol.DIR}/src/{f}").read()
            for m in re.finditer(r'\b(?:maybe|is|isa)\("([A-Z][A-Z0-9-]+)"', s): w.setdefault(m[1], "a word in its place")
        s = open(Cobol.DIR + "/src/func.c").read()
        for m in re.finditer(r'\{ *"([A-Z][A-Z0-9-]*)"', s): w.setdefault(m[1], "a function")
        return w

    def entry(w):
        w = re.sub(r"\s*[.(]$", "", w.strip()); w = re.sub(r"^FUNCTION ", "", w)
        return w if re.fullmatch(r"[A-Z][A-Z0-9-]*( [A-Z][A-Z0-9-]*){0,2}|-\w+", w) else ""

    def referee(e):
        d = tempfile.mkdtemp()
        try:
            fs = Cobol.folder(e, d)
            if "whole" in e.classes and not re.search("PROGRAM-ID", e.text): write(d + "/prog.cob", "IDENTIFICATION DIVISION. PROGRAM-ID. PROG. " + e.text)
            free = Cobol.wrapped(e) or not re.match(r" {6}|\d{6}", e.text); write(d + "/i", Basic.typed(e))
            if "S32COB" in os.environ:
                for k, f in enumerate(fs): os.rename(f"{d}/{f}", f"{d}/{f[:-4]}.cbl"); fs[k] = f[:-4] + ".cbl"
                r = subprocess.run([os.environ["S32COB"], "-free" if free else "-fixed", *fs, "-o", "x.s32x"], capture_output=True, text=True, cwd=d)
                if r.returncode: return None, "refused: " + (r.stdout + r.stderr).strip()[:300]
                try: r = subprocess.run([os.environ["DBT"], "x.s32x"], capture_output=True, text=True, cwd=d, encoding="latin-1", stdin=open(d + "/i"), timeout=20)
                except subprocess.TimeoutExpired: return "<it does not end>", ""
                return r.stdout[:20000], ""
            do = f"cobc -x {'-free' if free else '-fixed'} -o x {' '.join(fs)} 2>e || exit 99; timeout 5 ./x {e.attrs.get('args', '')} <i | head -c 20000"
            image = os.environ.get("GNUCOBOL")
            r = subprocess.run(["podman", "run", "--rm", "--network=none", "-v", d + ":/w", "-w", "/w", image, "sh", "-c", do] if image else ["sh", "-c", do], cwd=d, capture_output=True, text=True, encoding="latin-1")
            if r.returncode == 99: return None, "refused: " + "; ".join(re.findall(r"error: (.*)", open(d + "/e").read())[:3])
            return r.stdout + r.stderr, ""
        finally: shutil.rmtree(d, ignore_errors=True)

    def agree(ours, msg): return bool(ours) and msg.startswith("refused") and re.match(r"\w+\.\w+:\d+: ", ours[0]) is not None


class Xbase:
    """An example is a program, in a folder of its own with the tables that it names. With .prompt it is what is typed at the prompt. With .screen
    and keys="..." the output is the screen before the last key; that is asked here and, if the CoCo's keys can be typed in VCC, there"""
    command = ""
    extra = ()
    first = "-x\n"
    batch = 12
    DIR = ROOT + "/xbase"
    other = "Harbour or dBASE"
    HERE = {"up": 5, "down": 24, "left": 19, "right": 4, "enter": 13, "break": 27, "pgup": 18, "pgdn": 3, "back": 8, "rest": 25, "home": 1, "end": 6,
            "save": 23, "delrec": 21, "ins": 22, "memo": 29, "f1": 28, "del": 7}           # the keys as xBase has them, and as VCC's script has them
    THERE = {"up": "\x0c", "down": "\x0b", "left": "\x08", "right": "\x09", "enter": "\n", "break": "\x1b", "pgup": "\x1c", "pgdn": "\x1a", "back": "\x18", "rest": "\x19", "home": "\x10", "end": "\x11"}

    def disk(cpu):
        d = f"{OUT}/xbase{cpu}.dsk"; os.makedirs(OUT, exist_ok=True); c = C.DIR + "/build"; b = Xbase.DIR + "/build"; nine = "/9" if cpu == "9" else ""
        files = {f"{c}{nine}/crun": "CMDS/crun", f"{c}{nine}/crunlib": "CMDS/crunlib", f"{b}/command": "CMDS/xbase", f"{b}{nine}/xbase.pc": "CMDS/xbase0"}
        for f in files:
            if not os.path.exists(f): sys.exit(f"manual: {f} is not there: c/tools/build.sh and xbase/tools/build.sh make it")
        if not os.path.exists(d) or os.path.getmtime(d) < max(map(os.path.getmtime, files)):
            w = tempfile.mkdtemp(); os.mkdir(w + "/CMDS")
            for f, t in files.items(): shutil.copy(f, f"{w}/{t}")
            r = podman(w, "os9 format -e -t80 -ds -dd -q d.dsk && os9 makdir d.dsk,CMDS && for f in CMDS/*; do os9 copy $f d.dsk,$f && os9 attr -q -e -r -w -pe -pr d.dsk,$f || exit 1; done")
            if r.returncode: sys.exit("manual: no disk with xBase: " + r.stderr)
            shutil.copy(w + "/d.dsk", d); shutil.rmtree(w)
        return d

    made = None; making = Lock()
    def tables():
        "The tables that the preface makes, in its blocks with table=\"name\": {name: [files]}"
        with Xbase.making: return Xbase.maketables()

    def maketables():
        if Xbase.made is None:
            Xbase.made = {}; d = tempfile.mkdtemp(); text = open(os.path.join(MAN, "xbase", config("xbase")[1][0]), encoding="utf-8").read()
            for m in FENCE.finditer(text):
                at = {k: v for _, k, v in ATTR.findall(m[1] or "") if k}
                if "table" not in at: continue
                t = f"{d}/{at['table']}"; os.mkdir(t); write(t + "/make.prg", m[2])
                r = subprocess.run([Xbase.DIR + "/build/xbase", "make"], cwd=t, capture_output=True, text=True, encoding="latin-1"); os.remove(t + "/make.prg")
                if r.returncode: sys.exit("manual: a table is not made: " + r.stdout)
                Xbase.made[at["table"]] = [f"{t}/{f}" for f in sorted(os.listdir(t))]
        return Xbase.made

    def folder(e, d):
        os.makedirs(d, exist_ok=True)
        for t, fs in Xbase.tables().items():
            if re.search(rf"\b{t}\b", e.text + "".join(e.files.get(f, "") for f in e.attrs.get("also", "").split()), re.I):
                for f in fs: shutil.copy(f, d)
        for f, t in e.files.items():
            if f in e.attrs.get("also", "").split() or f in e.text or os.path.splitext(f)[0] in re.findall(r"\w+", e.text.lower()): write(f"{d}/{f}", t)
        if "prompt" in e.classes: write(f"{d}/lines", e.text + ("" if re.search(r"^quit", e.text, re.M | re.I) else "quit\n"))
        else: write(f"{d}/prog.prg", Xbase.text(e))

    def text(e):
        "A program with .screen waits for a key at its end, so that the screen can be seen"
        if "screen" not in e.classes: return e.text
        m = re.search(r"^(procedure|function)\b", e.text, re.M | re.I); at = m.start() if m else len(e.text)
        return e.text[:at] + 'wait ""\n' + e.text[at:]

    def put(e, n, w):
        Xbase.folder(e, f"{w}/folders/e{n}")
        c = f"xbase <lines" if "prompt" in e.classes else f"xbase prog {e.attrs.get('args', '')}" + (" <typed" if "input" in e.attrs else "")
        if "input" in e.attrs: write(f"{w}/folders/e{n}/typed", Basic.typed(e))
        return [f"chd /d1/e{n}", f"{c} >/d1/o{n}a >>/d1/o{n}b"] + [f"{s.strip()} >/d1/o{n}{'cdefgh'[k]}" for k, s in enumerate(filter(None, e.attrs.get("then", "").split(";")))] + ["chd /d1"]

    def clean(text):
        "Without the empty line that the first ? begins with; and what xBase says at the prompt without its dots"
        if text.startswith("xBase 0."):
            ls = [re.sub(r"^(\. )+", "", l) for l in text.split("\n")[1:]]
            text = "\n".join(l for l in ls if l not in (".", ". "))
        return text[1:] if text.startswith("\n") else text

    # ---- screens
    def keys(e): return re.findall(r"<\w+>|.", e.attrs.get("keys", ""))

    def picture(e):
        "The screen before the last key, here"
        d = tempfile.mkdtemp()
        try:
            Xbase.folder(e, d); k = bytes(Xbase.HERE[x[1:-1]] if len(x) > 1 else ord(x) for x in Xbase.keys(e))
            r = subprocess.run([Xbase.DIR + "/build/xbase", "prog"], cwd=d, input=k, capture_output=True, env=dict(os.environ, XBASE_KEYS=d + "/seen", XBASE_ROWS="24"), timeout=30)
            s = re.split(r"^== \d+ cursor (\d+) (\d+)\n", open(d + "/seen", encoding="latin-1").read(), flags=re.M)
            if len(s) < 4 or "-- end" not in s[-1]: return "it did not wait for a key at the end: " + r.stdout.decode("latin-1")
            return "\n".join(lines(s[-1].split("\n-- bright")[0]))
        finally: shutil.rmtree(d, ignore_errors=True)

    def there(cpu, e):
        "The same in VCC, on a machine of its own. None: its keys cannot be typed there"
        ks = Xbase.keys(e)
        if any(len(x) > 1 and x[1:-1] not in Xbase.THERE or len(x) == 1 and (x.isupper() or x in "~@[]{}|^\\") for x in ks): return None
        w = tempfile.mkdtemp(prefix="cpu" + cpu)
        try:
            shutil.copy(Xbase.disk(cpu), w + "/d.dsk"); ini(cpu, w); Xbase.put(e, 0, w); Xbase.copy(w); p = lambda n: "~" * n
            keys = f"DOS\n{p(60)}" + (f"\n{p(20)}" if cpu == "9" else "") + f"chx /d1/cmds\n{p(4)}chd /d1/e0\n{p(4)}xbase prog\n{p(25)}" + "".join(Xbase.THERE[x[1:-1]] + "~" if len(x) > 1 else x for x in ks) + p(12)
            frames = sum(60 if c == "~" else 8 for c in keys) + 200
            env = dict(os.environ, VCC_INI=w + "/run.ini", VCC_DISK1=w + "/d.dsk", VCC_FRAMESKIP="100", VCC_SHOT_TEXT=w + "/screen")
            with open(w + "/log", "w") as log: subprocess.run([os.environ.get("VCC", HOME + "/vcc") + "/build/vcc-headless", HOME + "/roms/coco3.rom", str(frames), keys], env=env, stdout=log, stderr=log, timeout=300)
            if os.environ.get("KEEP"): shutil.copytree(w, os.environ["KEEP"] + f"/{cpu}-{os.getpid()}-{id(e)}")
            return "\n".join(lines(open(w + "/screen", encoding="utf-8").read()))
        finally: shutil.rmtree(w, ignore_errors=True)

    def copy(w):
        "The folders of the examples go onto the disk"
        r = podman(w, "cd folders; for d in *; do os9 makdir ../d.dsk,$d || exit 1; for f in $d/*; do case $f in *.dbf|*.dbt|*.ndx|*.frm|*.lbl|*.mem) os9 copy $f ../d.dsk,$f;; *) os9 copy -l $f ../d.dsk,$f;; esac || exit 1; done; done")
        if r.returncode: sys.exit("manual: files not copied: " + r.stdout + r.stderr)

    def words():
        s = lambda f: open(f"{Xbase.DIR}/src/{f}").read(); w = {m[1]: "a command" for m in re.finditer(r"V\((\w+)\)", s("verbs.h"))}
        for m in re.finditer(r"\bF\(([A-Z]\w+),", s("funcs.h")): w.setdefault(m[1] + "()", "a function")
        for m in re.finditer(r'"([A-Z]+)"', re.search(r"static char \*statements\[\] = \{(.*?)\}", s("prog.c"), re.S)[1]): w.setdefault(m[1], "a statement")
        for f in sorted(os.listdir(Xbase.DIR + "/src")):
            if f.endswith(".c"):
                for m in re.finditer(r'\bword\("([A-Z]+)"\)', s(f)): w.setdefault(m[1], "a word of a command, " + f)
        t = s("cmd.c")
        for m in re.finditer(r'\{ *"([A-Z]+)"', t): w.setdefault(m[1], "SET")
        for m in re.finditer(r"static char \*\w+\[\] = \{(.*?)\};", t, re.S):
            for x in re.findall(r'"([A-Z]{3,})"', m[1]): w.setdefault(x, "SET")
        return w

    def entry(w):
        w = w.strip(); m = re.fullmatch(r"([A-Z]+)\(.*", w)
        if m: return m[1] + "()"
        return w if re.fullmatch(r"[A-Z]+( [A-Z]+){0,3}|\?\??|@|!|&&?|\*", w) else ""

    # ---- the referees: dBASE III PLUS itself in dos-monster (DBASE3 is a folder with it, DOSMON the folder of github.com/brazilofmux/x86), and Harbour, a free
    # Clipper, in the container ORACLE. An example must do what both do; as="dbase", "clipper" or "none" says that only one of them does the same, or neither
    def dbase(e):
        d = tempfile.mkdtemp(); f = d + "/f"
        try:
            Xbase.folder(e, f)
            for x in os.listdir(f):
                b = open(f"{f}/{x}", "rb").read(); os.remove(f"{f}/{x}")
                if os.path.splitext(x)[1] not in (".dbf", ".dbt", ".ndx", ".frm", ".lbl", ".mem"): b = b.replace(b"\n", b"\r\n")
                open(f"{f}/{x.upper()}", "wb").write(b)
            for x in ("DBASE.EXE", "DBASE.OVL", "DBASEINL.OVL", "DBASE.MSG"): shutil.copy(f"{os.environ['DBASE3']}/{x}", f)
            write(f + "/CONFIG.DB", "STATUS=OFF\r\n"); on = "set talk off\r\nset safety off\r\nset alternate to out\r\nset alternate on\r\n"; off = "\r\nclose alternate\r\nquit\r\n"
            t = open(f + "/PROG.PRG", encoding="cp437", newline="").read(); m = re.search(r"^(procedure|function)\b", t, re.M | re.I)        # (it looks for these only in SET PROCEDURE's file)
            write(f + "/ZQ.PRG", t[:m.start()] if m else t); proc = "set procedure to zp\r\n" if m else ""; args = e.attrs.get("args", "").split()
            if m: write(f + "/ZP.PRG", t[m.start():])
            write(f + "/ZZ.PRG", on + proc + "do zq" + (" with " + ", ".join(f'"{x}"' for x in args) if args else "") + "\r\n? '--END--'" + off)
            try: subprocess.run([os.environ["DOSMON"] + "/dos-monster", "-W", "-T", "15", "-D", "../screen", "DBASE.EXE", "ZZ"], cwd=f, input=("\r" + Basic.typed(e).replace("\n", "\r")).encode(), capture_output=True, timeout=60)
            except subprocess.TimeoutExpired: pass
            t = open(f + "/OUT.TXT", encoding="cp437", newline="").read().replace("\r", "").replace("\x1a", "") if os.path.exists(f + "/OUT.TXT") else ""
            return t.split("\n--END--")[0] if "--END--" in t else t .split("Called from")[0].rstrip() + "\n<it stops there: " + " ".join(open(d + "/screen", encoding="utf-8").read().split())[-60:] + ">"
        finally: shutil.rmtree(d, ignore_errors=True)

    def harbour(e):
        d = tempfile.mkdtemp()
        try:
            Xbase.folder(e, d); ndx = [f[:-4] for f in os.listdir(d) if f.endswith(".ndx")]
            if ndx: write(d + "/prog.prg", "use members ; index on name to members ; index on city to cities ; use\n".replace(" ; ", "\n") + "SET TALK OFF\n" + e.text)      # (its indexes are .ntx files)
            r = subprocess.run(["podman", "run", "--rm", "--timeout", "20", "--network", "none", "-i", "-v", d + ":/work", os.environ["ORACLE"], "prog.prg", *e.attrs.get("args", "").split()], input=Basic.typed(e), capture_output=True, text=True, encoding="latin-1", cwd=d)
            return r.stdout + r.stderr
        finally: shutil.rmtree(d, ignore_errors=True)

    def judged(e, want):
        "Who agrees, and what the others write"
        r = {}; ours = lines(want)
        for n, f in (("dbase", Xbase.dbase), ("clipper", Xbase.harbour)): r[n] = lines(Xbase.clean(f(e)))
        yes = [n for n in r if r[n] == ours or n == "dbase" and [l.split() for l in r[n]] == [l.split() for l in ours]]      # (it shows numbers in other widths)
        return {2: "both", 0: "none"}.get(len(yes), yes and yes[0]), r


class Islisp:
    "An example is a program in a folder of its own; with .values its forms go to the prompt, one after the other, and what comes out is written behind each"
    command = ""
    extra = ()
    first = "-x\n"
    batch = 12
    each = 2500                             # frames for an example: some fill all memory
    DIR = ROOT + "/islisp"
    other = "Easy-ISLisp"

    def disk(cpu):
        d = f"{OUT}/islisp{cpu}.dsk"; os.makedirs(OUT, exist_ok=True); c = C.DIR + "/build"; b = Islisp.DIR + "/build"; nine = "/9" if cpu == "9" else ""
        files = {f"{c}{nine}/crun": "CMDS/crun", f"{c}{nine}/crunlib": "CMDS/crunlib", f"{b}/command": "CMDS/islisp", f"{b}{nine}/islisp.pc": "CMDS/islisp0", f"{b}/islisp.img": "CMDS/islisp.img"}
        for f in files:
            if not os.path.exists(f): sys.exit(f"manual: {f} is not there: c/tools/build.sh and islisp/tools/build.sh make it")
        if not os.path.exists(d) or os.path.getmtime(d) < max(map(os.path.getmtime, files)):
            w = tempfile.mkdtemp(); os.mkdir(w + "/CMDS")
            for f, t in files.items(): shutil.copy(f, f"{w}/{t}")
            r = podman(w, "os9 format -e -t80 -ds -dd -q d.dsk && os9 makdir d.dsk,CMDS && for f in CMDS/*; do os9 copy $f d.dsk,$f && os9 attr -q -e -r -w -pe -pr d.dsk,$f || exit 1; done")
            if r.returncode: sys.exit("manual: no disk with ISLISP: " + r.stderr)
            shutil.copy(w + "/d.dsk", d); shutil.rmtree(w)
        return d

    def forms(text):
        "[(where the form begins, where it ends, what is behind its arrow or None, where that ends)]"
        r = []; i = 0; n = len(text); word = re.compile(r"(?:\\.|\|(?:[^|\\]|\\.)*\||[^\s()'`,\";|\\])+", re.S)
        def blank(i):
            while i < n:
                if text[i].isspace(): i += 1
                elif text[i] == ";": i = (text.find("\n", i) + 1) or n
                elif text.startswith("#|", i):
                    deep = 1; i += 2
                    while deep and i < n:
                        if text.startswith("|#", i): deep -= 1; i += 2
                        elif text.startswith("#|", i): deep += 1; i += 2
                        else: i += 1
                else: break
            return i
        def form(i):
            i = blank(i)
            if i >= n: return n
            if text.startswith(("#'", ",@"), i): return form(i + 2)
            if text[i] in "'`,": return form(i + 1)
            m = re.compile(r"#\d+[aA]").match(text, i)
            if m: return form(m.end())
            if text.startswith("#(", i): i += 1
            if text[i] == "(":
                i = blank(i + 1)
                while i < n and text[i] != ")": i = blank(form(i))
                return i + 1
            if text[i] == '"':
                i += 1
                while i < n and text[i] != '"': i += 2 if text[i] == "\\" else 1
                return i + 1
            m = re.compile(r"#\\(\w+|.)", re.S).match(text, i) or word.match(text, i)
            return m.end() if m else i + 1
        while (i := blank(i)) < n:
            j = form(i); m = re.compile(r"\s*⇒ ?([^\n]*?)(?=\s+;[^\n]*$|$)", re.M).match(text, j)
            r.append((i, j, m[1] if m else None, m.end() if m else j)); i = r[-1][3]
        return r

    def after(e, out, raw):
        if "shell" in e.classes: return out
        if "prompt" not in e.classes and "values" not in e.classes: return out
        out = re.sub(r"\n?> \Z", "\n", out.rstrip("\n"))
        said = re.split(r"^> ", out, flags=re.M)[1:]
        if "prompt" in e.classes: return re.sub(r"^> ", "", out, flags=re.M)
        fs = Islisp.forms(e.text); said = [x.rstrip("\n") for x in said]; t = ""; at = 0
        if len(said) != len(fs): return f"{len(fs)} forms and {len(said)} answers:\n{out}"
        for (i, j, want, k), x in zip(fs, said):
            t += e.text[at:j]
            if want is not None: t += e.text[j:e.text.index("⇒", j) + 1] + " " + x
            elif x.startswith("error: "): t += "  ⇒ " + x
            at = k
        return t + e.text[at:]

    def folder(e, d):
        os.makedirs(d, exist_ok=True)
        for f, t in e.files.items():
            if f in e.attrs.get("also", "").split() or f in e.text: write(f"{d}/{f}", t)
        write(f"{d}/{'forms' if {'prompt', 'values'} & set(e.classes) else 'prog.lsp'}", e.text if "values" not in e.classes else "".join(e.text[i:j] + "\n" for i, j, _, _ in Islisp.forms(e.text)))
        if "input" in e.attrs: write(f"{d}/typed", Basic.typed(e))

    def put(e, n, w):
        Islisp.folder(e, f"{w}/folders/e{n}")
        if "shell" in e.classes: cmds = [l for l in e.text.split("\n") if l]
        else: cmds = ["islisp <forms" if {"prompt", "values"} & set(e.classes) else "islisp prog.lsp" + (" <typed" if "input" in e.attrs else "")]
        return [f"chd /d1/e{n}"] + [f"{l} {'' if '>' in l else f'>/d1/o{n}{chr(97 + 2 * k)} '}>>/d1/o{n}{chr(98 + 2 * k)}" for k, l in enumerate(cmds)] + ["chd /d1"]

    def copy(w): Xbase.copy(w)
    def clean(text): return text

    def here(e):
        "The same on this computer (not for .shell)"
        d = tempfile.mkdtemp()
        try:
            Islisp.folder(e, d); p = bool({"prompt", "values"} & set(e.classes))
            i = open(d + ("/forms" if p else "/typed")) if p or "input" in e.attrs else subprocess.DEVNULL
            r = subprocess.run([Islisp.DIR + "/build/islisp"] + ([] if p else ["prog.lsp"]), cwd=d, stdin=i, capture_output=True, text=True, encoding="latin-1", timeout=30, env=dict(os.environ, MallocNanoZone="0"))
            return Islisp.after(e, r.stdout + r.stderr, None)
        except subprocess.TimeoutExpired: return "<endless>"
        finally: shutil.rmtree(d, ignore_errors=True)

    def words():
        w = {"t": "a constant", "nil": "a constant", "call-next-method": "in methods", "next-method-p": "in methods"}
        t = open(Islisp.DIR + "/src/texts.h").read()
        for k, what in ("P", "a function"), ("F", "a special form"), ("C", "a class"), ("L", "an option"):
            for m in re.finditer(rf'^{k}\((?:\w+, (?:\w+, )?)?"([^"]+)"', t, re.M):
                if m[1][0] not in "%(" and m[1] not in ("standard", ":standard"): w.setdefault(m[1], what)
        for f in sorted(os.listdir(Islisp.DIR + "/src")):
            for m in re.finditer(r'"(\*[a-z-]+\*|initialize-object|report-condition|&rest|:rest)"', open(f"{Islisp.DIR}/src/{f}", encoding="latin-1").read()): w.setdefault(m[1], f)
        return w

    def entry(w):
        "`(car ` *cons*`)` is about car; of `(setf (car` the index has only set-car, which stands beside it"
        w = w.strip().lstrip("(").rstrip(")").strip()
        m = re.fullmatch(r"(#?[^\s()\"]+)(\s+[(<].*)?", w)
        return m[1] if m and not (m[2] and m[1] == "setf") else w.split()[0] if w[:1] == ":" else ""

    # ---- the referee: Easy-ISLisp, in the container EISL. Forms with values are compared one by one: errors by their class, floats by six digits
    WRAP = '''(defun referee-try (n f)
  (let ((v (block b (with-handler (lambda (c) (return-from b (list 'referee-error (class-of c)))) (funcall f)))))
    (format (standard-output) "~%@~D ~S~%" n v)))
'''
    def eisl(d, script, typed=None):
        r = subprocess.run(["podman", "run", "--rm", "--timeout", "30", "--network", "none", "-i", "-v", d + ":/work", "--entrypoint", "sh", os.environ["EISL"], "-c", script], input=typed, capture_output=True, text=True, encoding="latin-1", errors="replace")
        return r.stdout, r.stderr

    def referee(e):
        d = tempfile.mkdtemp()
        try:
            Islisp.folder(e, d)
            if "values" not in e.classes:
                write(d + "/prog.lsp", e.text + "\n"); o, x = Islisp.eisl(d, "eisl -s prog.lsp", Basic.typed(e)); o = re.split(r"(?:^|\n)around here line=", o)[0].rstrip("\n")
                return o + ("\nerror: " + x.split("\n")[0] if x.strip() else ""), ""
            fs = Islisp.forms(e.text)
            write(d + "/forms", Islisp.WRAP + "".join(e.text[i:j] + "\n" if re.match(r"\(def", e.text[i:j]) else f"(referee-try {n} (lambda () {e.text[i:j]}\n))\n" for n, (i, j, _, _) in enumerate(fs)))
            said = dict(re.findall(r"@(\d+) (.*)", Islisp.eisl(d, "eisl < forms")[0])); r = ""; at = 0
            for n, (i, j, want, k) in enumerate(fs):
                r += e.text[at:j]; x = want if re.match(r"\(def", e.text[i:j]) else re.sub(r'^\\"(.*)\\"$', r'"\1"', said.get(str(n), "?").strip()).replace("#\\\\", "#\\")
                if want is not None: r += e.text[j:e.text.index("⇒", j) + 1] + " " + x
                at = k
            return r + e.text[at:], ""
        finally: shutil.rmtree(d, ignore_errors=True)

    def agree(ours, msg): return False
    def plain(line):
        "What a value is, however it is written"
        def error(m):
            t = open(Islisp.DIR + "/src/texts.h").read(); c = next((x[1] for x in re.finditer(r'^E\(\w+, C_(\w+), \w+, "(.+)"\)', t, re.M) if m[1].startswith(x[2])), "SIMPLE")
            return "⇒ (referee-error " + re.search(rf'^C\({c}, \w+, "(.*)"\)', t, re.M)[1] + ")"
        line = re.sub(r"⇒ error: (.*)", error, line).lower().replace("#<class <", "<class ").replace(">>", ">").replace("<class ", "<").replace("#<", "<")
        line = re.sub(r"<function [^>]*>|<subr>", "<function>", line)
        return re.sub(r"-?\d+\.\d+(e[-+]?\d+)?", lambda m: "%.5g" % float(m[0]), line)

    def same(ours, theirs):
        if ours and theirs and ours[-1].startswith("error: ") and theirs[-1].startswith("error: "): ours, theirs = ours[:-1], theirs[:-1]
        a, b = ["\n".join(x).split() for x in ([Islisp.plain(l) for l in ours], [Islisp.plain(l) for l in theirs])]
        return a == b


for lang in (Forth, C, Basic, Cobol, Xbase): lang.same = lambda ours, theirs: False
Basic.other, Basic.first = "QBasic", ""
Forth.first = ""
Basic.referee = Basic.qbasic
Basic.agree = lambda ours, msg: bool(ours) and (msg.lower() in ours[-1].lower() or ours[0].startswith("bc: ") and msg != "it did not end")
LANGS = {"forth": Forth, "basic": Basic, "c": C, "pascal": Pascal, "cobol": Cobol, "xbase": Xbase, "islisp": Islisp}


def machine(lang, cpu, batch):
    "Run the examples on one machine; the list of what they wrote, None for one that did not end"
    w = tempfile.mkdtemp(prefix="cpu" + cpu); disk = lang.disk(cpu, True) if hasattr(lang, "shell") and lang.shell(batch[0]) else lang.disk(cpu)
    try:
        shutil.copy(disk, w + "/d.dsk"); os.mkdir(w + "/in"); os.mkdir(w + "/bin"); go = []; ini(cpu, w); said = {}
        for n, e in enumerate(batch):
            cmds = lang.put(e, n, w)
            if isinstance(cmds, str): said[n] = cmds; continue
            go += cmds + [f"echo x >z{n}"]
            if hasattr(lang, "copy"): continue             # (each has a folder of its own)
            for f, t in e.files.items(): write(f"{w}/in/{f}", t)
            for f in e.attrs.get("needs", "").split(): shutil.copy(f"{ROOT}/{f}", w + "/in/")
        if not go: return [said[n] for n in range(len(batch))]
        write(w + "/in/go", lang.first + "\n".join(go) + "\necho x >zz\n")
        r = podman(w, "for f in in/*; do os9 copy -l $f d.dsk,$(basename $f) || exit 1; done; for f in bin/*; do [ ! -f $f ] || os9 copy $f d.dsk,$(basename $f) || exit 1; done")
        if r.returncode: sys.exit("manual: files not copied: " + r.stderr)
        if os.path.isdir(w + "/folders"): lang.copy(w)
        p = lambda n: "~" * n
        keys = f"DOS\n{p(60)}" + (f"\n{p(20)}" if cpu == "9" else "") + f"chd /d1\n{p(4)}chx /d1/cmds\n{p(4)}shell <go >>errs\n"
        env = dict(os.environ, VCC_INI=w + "/run.ini", VCC_DISK1=w + "/d.dsk", VCC_FRAMESKIP="100", VCC_SHOT_TEXT=w + "/screen")
        frames = 9000 + len(batch) * int(os.environ.get("EACH", getattr(lang, "each", 1100))) * (4 if getattr(lang, "shell", None) and lang.shell(batch[0]) else 1)      # (compiling takes longer)
        vcc = os.environ.get("VCC", HOME + "/vcc")
        with open(w + "/log", "w") as log:
            subprocess.run([vcc + "/build/vcc-headless", HOME + "/roms/coco3.rom", str(frames), keys], env=env, stdout=log, stderr=log, timeout=300)
        podman(w, "mkdir o; for f in $(os9 dir d.dsk | tail -n +3); do case $f in o[0-9]*|z*|errs) os9 copy -l d.dsk,$f o/$f;; esac; done" + "".join(f"; os9 copy d.dsk,o{n}a o/r{n}" for n, e in enumerate(batch) if "screen" in e.classes))
        res = []
        for n in range(len(batch)):
            if n in said: res.append(said[n]); continue
            if not os.path.exists(f"{w}/o/z{n}"): res.append(None); continue
            t = ""
            for k in sorted(re.findall(rf"^o{n}([a-z]+)$", "\n".join(os.listdir(w + "/o")), re.M)):
                f = f"{w}/o/o{n}{k}"
                if os.path.exists(f):
                    x = open(f, encoding="latin-1", newline="").read(); t += x + ("\n" if x and not x.endswith("\n") else "")
            raw = f"{w}/o/r{n}"
            if hasattr(lang, "after"): t = lang.after(batch[n], t, open(raw, "rb").read() if os.path.exists(raw) else None)
            res.append(lang.clean(t))
        if os.environ.get("KEEP"): shutil.copytree(w, os.environ["KEEP"] + f"/{cpu}-{os.getpid()}-{id(batch)}")
        return res
    finally: shutil.rmtree(w, ignore_errors=True)


def run(lang, cpus, found):
    "{(cpu, index): text}"
    size = getattr(lang, "batch", BATCH); of = getattr(lang, "shell", lambda e: False); got = {}
    seen = [k for k, e in enumerate(found) if hasattr(lang, "picture") and "screen" in e.classes]
    kinds = [[k for k, e in enumerate(found) if of(e) == x and k not in seen] for x in (False, True)]
    for c in cpus:
        lang.disk(c)
        if kinds[1]: lang.disk(c, True)
    here = {k: lang.picture(found[k]) for k in seen}; there = [(c, k) for k in seen for c in cpus]; shy = set()
    with ThreadPoolExecutor(8) as pool:
        for (c, k), t in zip(there, pool.map(lambda j: lang.there(j[0], found[j[1]]), there)):
            got[c, k] = here[k] if t is None or t == here[k] else f"{here[k]}\n-- and in VCC:\n{t}"
            if t is None: shy.add(k)
    if shy: print(f"{len(shy)} of {len(seen)} screens have keys that VCC cannot be given: only seen here")
    jobs = [(c, ks[i:i + n]) for c in cpus for ks, n in zip(kinds, (size, 4)) for i in range(0, len(ks), n)]
    with ThreadPoolExecutor(8) as pool:
        while jobs:
            again = []
            for (c, js), r in zip(jobs, pool.map(lambda j: machine(lang, j[0], [found[k] for k in j[1]]), jobs)):
                for k, t in zip(js, r): got[c, k] = t
                if None in r and js[r.index(None) + 1:]: again.append((c, js[r.index(None) + 1:]))  # that one stopped the rest
            jobs = again
    return got


def check(name, cpus, only):
    lang = LANGS[name]; found, bad = [], []
    for c in config(name)[1]:
        if only and not any(c.startswith(o) for o in only): continue
        f, b = examples(name, c); found += f; bad += b
    bad += references(name)
    got = run(lang, cpus, found)
    for i, e in enumerate(found):
        for c in cpus:
            g = got[c, i]
            if g is None: bad.append(f"{e.where}: on the 6{'8' if c == '9' else '3'}09 it did not end"); continue
            a, b = lines(e.want), lines(g)
            if a != b:
                bad.append(f"{e.where}: on the 6{'8' if c == '9' else '3'}09 it writes\n" + "\n".join("    " + l for l in b) + "\n  and not\n" + "\n".join("    " + l for l in a))
    for b in bad: print("FAIL", b)
    print(f"{name}: {len(found)} examples on {len(cpus)} processor{'s' * (len(cpus) > 1)}, {len(bad)} wrong")
    return not bad


def references(name):
    "What is wrong with the text itself: a section that is not there, and `[x](y)`, which Markdown would take for a link"
    texts = {c: FENCE.sub(lambda m: "\n" * m[0].count("\n"), open(os.path.join(MAN, name, c), encoding="utf-8").read()) for c in config(name)[1]}
    have = set(); ch = 0; bad = []
    for t in texts.values():
        for m in re.finditer(r"^(#{1,2}) (.*)", t, re.M):
            if "{-}" in m[2]: continue
            if m[1] == "#": ch += 1; s = 0; have.add(str(ch))
            else: s += 1; have.add(f"{ch}.{s}")
    for c, t in texts.items():
        at = lambda m: f"{c}:{t.count(chr(10), 0, m.start()) + 1}"
        for m in re.finditer(r"\b(?:[Ss]ections?|[Cc]hapters?)\s+(\d+(?:\.\d+)?)((?:(?:,|\s+and|\s+to)\s+\d+(?:\.\d+)?)*)", t):
            for n in re.findall(r"\d+(?:\.\d+)?", m[0]):
                if n not in have: bad.append(f"{at(m)}: there is no section {n}")
        for m in re.finditer(r"\]\((?!#|http)", re.sub(r"`[^`\n]*`", lambda m: "x" * len(m[0]), t)): bad.append(f"{at(m)}: Markdown takes this for a link")
    return bad


def entries(name):
    "[(word, section, link)] of all entries: lines with the words in backquotes and an explanation, `:   `, under them"
    r = []; ch = 0; sec = ident = ""
    for c in config(name)[1]:
        text = FENCE.sub("", open(os.path.join(MAN, name, c), encoding="utf-8").read())
        for m in re.finditer(r"^(#{1,2}) (.*)|^(\[?`.*)\n(?=:   )", text, re.M):
            if m[1]:
                if "{-}" in m[2]: sec = ""; continue
                if m[1] == "#": ch += 1; sec = str(ch); s = 0
                else: s += 1; sec = f"{ch}.{s}"
                i = re.search(r"\{#([\w-]+)", m[2]); ident = i[1] if i else ""
                if not i: sys.exit(f"manual: {c}: a heading without {{#name}}: {m[2]}")
            elif sec: r += [(w, sec, ident) for w in map(getattr(LANGS[name], "entry", str), re.findall(r"`([^`]+)`", m[3])) if w]
    return r


def mentions(name):
    """Of a language with so many words as COBOL some are only in a table or a sentence: each word in backquotes that has no entry,
    with the first section that has it"""
    if not hasattr(LANGS[name], "everywhere"): return []
    have = {w for e, _, _ in entries(name) for w in e.split()}; known = LANGS[name].words(); found = {}; chapter = section = 0; ident = ""
    for c in config(name)[1]:
        text = FENCE.sub("", open(os.path.join(MAN, name, c), encoding="utf-8").read())
        for line in text.split("\n"):
            m = re.match(r"(##?) .*\{(?:#([\w-]+)|-)\}", line)
            if m:
                if not m[2]: ident = ""; continue
                if m[1] == "#": chapter += 1; section = 0
                else: section += 1
                ident = m[2]
            for w in " ".join(re.findall(r"`([^`]+)`", line)).split():
                w = w.strip(".,;()")
                if ident and w in known and w not in have: found.setdefault(w, (w, f"{chapter}.{section}" if section else str(chapter), ident))
    return list(found.values())


def words(name):
    "Each word needs an entry, or a place in the chapter of internal ones"
    named = {w.upper() for e, _, _ in entries(name) + mentions(name) for w in [e] + e.split() + re.findall(r"\w+", e)}
    for c in config(name)[1]:
        if "internal" in c: named |= {w.upper() for w in re.findall(r"`([^`]+)`", open(os.path.join(MAN, name, c), encoding="utf-8").read()) for w in w.split()}
    miss = {w: f for w, f in LANGS[name].words().items() if w.upper() not in named}
    for f in dict.fromkeys(miss.values()): print(f"{f}:", " ".join(w for w in miss if miss[w] == f))
    print(f"{name}: {len(miss)} of {len(LANGS[name].words())} words not named"); return not miss


def build(name, what):
    meta, chapters = config(name); os.makedirs(OUT, exist_ok=True)
    git = subprocess.run(["git", "-C", ROOT, "log", "-1", "--format=%cs"], capture_output=True, text=True).stdout.strip()
    head = f'---\ntitle: "{meta["title"]}"\nsubtitle: "{meta["subtitle"]}"\ndate: "{meta["status"]}, {git}"\nlang: en\n---\n\n'
    hide = re.compile(r"^```\{[^}\n]*\.hidden[^}\n]*\}[ \t]*\n.*?^```[ \t]*\n(\s*```\{\.output\}[ \t]*\n.*?^```[ \t]*\n)?", re.M | re.S)
    md = f"{OUT}/{name}.md"
    def book(text):
        """For the reader: no hidden examples, a word's stack comment as code, the command line above an example that needs one."""
        text = hide.sub("", text)
        text = re.sub(r"^\[?`[^\n]*(?=\n:   )", lambda m: re.sub(r"(?<=` )\( .*?\)(?=$|, `| \()|(?<=\) )\( R: .*?\)", r"`\g<0>`", m[0]), text, flags=re.M)
        def fence(m):
            at = {k: v for _, k, v in ATTR.findall(m[1]) if k}
            shell = " ".join(x for x in (at.get("cmd", LANGS[name].command), at.get("args")) if x) + "\n" if "args" in at or "cmd" in at else ""
            return "<!-- -->\n\n" + m[0] + shell      # the comment ends a list of words, which would swallow a line with a colon
        def after(m):
            at = {k: v for _, k, v in ATTR.findall(m[2]) if k}
            return m[1] + m[3] + "".join(l + "\n" for l in ["BYE"] + [x.strip() for x in at["then"].split(";")]) + "```"
        text = re.sub(r"^(```\{([^}\n]*then=[^}\n]*)\}[ \t]*\n)(.*?)^```$", after, text, flags=re.M | re.S)
        return re.sub(r"^```\{([^}\n]*)\}[ \t]*\n", fence, text, flags=re.M)
    def index():
        have = {}
        for w, sec, ident in entries(name) + mentions(name): have.setdefault(w, []).append(f"[{sec}](#{ident})")
        files = LANGS[name].words()
        cell = [f"`{w}` | {', '.join(dict.fromkeys(have[w]))}" + (f" {files[w]}" if files.get(w) in LANGS[name].extra else "") for w in sorted(have, key=str.upper)]
        n = -(-len(cell) // 3); cell += [" | "] * (3 * n - len(cell))
        return "| Word | Section | Word | Section | Word | Section |\n|" + "--------------|--------------|" * 3 + "\n" + "".join("| " + " | ".join(cell[i + k * n] for k in range(3)) + " |\n" for i in range(n))
    open(md, "w", encoding="utf-8").write(head + "\n\n".join(book(open(os.path.join(MAN, name, c), encoding="utf-8").read()) for c in chapters).replace("<!-- index -->", index()))
    common = ["-f", "markdown-smart", "--lua-filter", "docs/manuals/common/manual.lua", "--toc", "--toc-depth=2", "--number-sections"]
    if what in ("html", "all"):
        subprocess.run(["pandoc", *common, "-s", "--embed-resources", "--css", MAN + "/common/manual.css", md, "-o", f"{OUT}/{name}.html"], check=True, cwd=ROOT)
        print(f"build/manuals/{name}.html")
    if what in ("pdf", "all"):
        subprocess.run(["podman", "run", "--rm", "--network=none", "-v", ROOT + ":/data", "-w", "/data", "--entrypoint", "pandoc",
            os.environ.get("PANDOC_IMAGE", "localhost/pandoc:arm64"), *common, "--pdf-engine=xelatex", "-V", "documentclass=report", "-V", "papersize=letter",
            "-V", "geometry=margin=1in", "-V", "fontsize=10pt", "-V", "mainfont=DejaVu Serif", "-V", "sansfont=DejaVu Sans", "-V", "monofont=DejaVu Sans Mono",
            "-V", "monofontoptions=Scale=0.85", "-V", "colorlinks=true", "--include-in-header", "docs/manuals/common/header.tex",
            f"build/manuals/{name}.md", "-o", f"build/manuals/{name}.pdf"], check=True)
        print(f"build/manuals/{name}.pdf")


def trial(f):
    e = Example(); e.text = open(f).read(); e.files = {}; e.attrs = {}; e.where = f; e.classes = []
    m = re.match(r"(?:[\\'*;]|/\*|\{|\*>) manual: (.*)\n", e.text)
    if m: e.attrs = {k: v for _, k, v in ATTR.findall(m[1]) if k}; e.classes = [c for c, _, _ in ATTR.findall(m[1]) if c]; e.text = e.text[m.end():]
    return e


def referee(name, only):
    "Hold the outputs in the book to the other system; files are shown side by side"
    lang = LANGS[name]; files = [f for f in only if os.path.exists(f)]; bad = same = 0
    if files: ex = [trial(f) for f in files]; got = run(lang, ["6"], ex)
    else: ex = [e for c in config(name)[1] if not only or any(c.startswith(o) for o in only) for e in examples(name, c)[0]]
    ex = [e for e in ex if not {"noqb", "prompt", "shell"} & set(e.classes)]
    if hasattr(lang, "judged"): return judges(lang, name, ex, files)
    with ThreadPoolExecutor(12) as pool: other = list(pool.map(lang.referee, ex))
    for i, (e, (text, msg)) in enumerate(zip(ex, other)):
        want = got["6", i] or "" if files else e.want; ours = lines(want)
        if text is not None:
            theirs = [l for l in lines(text) if l != "Press any key to continue"]
            ok = ours == theirs or lang.same(ours, theirs)
        else: theirs = ["<" + msg + ">"]; ok = lang.agree(ours, msg)
        if files: print(f"== {e.where}" + (": the same\n" + "\n".join(ours) if ok else "\n" + "\n".join(ours) + f"\n-- {lang.other}\n" + "\n".join(theirs))); continue
        if ok == ("differs" in e.classes):
            bad += 1; print(f"FAIL {e.where}: " + (f"{lang.other} writes the same" if ok else f"{lang.other} writes\n" + "\n".join("    " + l for l in theirs) + "\n  and not\n" + "\n".join("    " + l for l in ours)))
        else: same += ok
    if not files: print(f"{name}: {len(ex)} examples in {lang.other}: {same} the same, {len(ex) - same - bad} differ as the book says, {bad} wrong")
    return not bad


def judges(lang, name, ex, files):
    "The same with two referees"
    ex = [e for e in ex if "screen" not in e.classes]; bad = 0; count = {}; got = run(lang, ["6"], ex) if files else {}
    with ThreadPoolExecutor(12) as pool: other = list(pool.map(lambda j: lang.judged(j[1], got["6", j[0]] or "" if files else j[1].want), enumerate(ex)))
    for i, (e, (who, said)) in enumerate(zip(ex, other)):
        want = e.attrs.get("as", "both"); count[who] = count.get(who, 0) + 1
        if files: print(f"== {e.where}: {who}\n" + (got["6", i] or ""))
        elif who == want: continue
        else: bad += 1; print(f"FAIL {e.where}: agrees with {who}, and not {want}. The book:\n" + "\n".join("    " + l for l in lines(e.want)))
        for n in said:
            if who not in ("both", n): print(f"  {n} writes\n" + "\n".join("    " + l for l in said[n]))
    print(f"{name}: {len(ex)} examples: " + ", ".join(f"{v} as {k}" for k, v in sorted(count.items())) + f"; {bad} wrong"); return not bad


def main():
    a = sys.argv[1:]; cpus = ["6", "9"]
    if "--cpu" in a: i = a.index("--cpu"); cpus = [a[i + 1]]; del a[i:i + 2]
    if len(a) < 2 or a[1] not in LANGS: sys.exit(__doc__)
    if a[0] == "check": sys.exit(not check(a[1], cpus, a[2:]))
    if a[0] == "referee": sys.exit(not referee(a[1], a[2:]))
    if a[0] == "words": sys.exit(not words(a[1]))
    if a[0] == "build": build(a[1], a[2] if len(a) > 2 else "all"); return
    if a[0] == "try":
        ex = []
        for f in a[2:]:
            e = trial(f)
            ex.append(e)
        got = run(LANGS[a[1]], cpus, ex)
        for i, e in enumerate(ex):
            for c in cpus: print(f"== {e.where} on {c}\n{got[c, i]}" if c == cpus[0] or got[c, i] != got[cpus[0], i] else f"== the same on {c}")
        return
    sys.exit(__doc__)


main()
