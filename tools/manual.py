#!/usr/bin/env python3
"""The manuals, docs/manuals/NAME: their examples run, their books made.

  tools/manual.py check NAME [--cpu 6|9] [CHAPTER ...]   run the examples (both processors, or one)
  tools/manual.py words NAME                             what the language has and the manual does not name
  tools/manual.py build NAME [html|pdf|all]              build/manuals/NAME.html and .pdf
  tools/manual.py try NAME FILE ... [--cpu 6|9]          run files like an example, print what they write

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

Forth's " ok" at the end of a line is left out. Needs what tools/run.sh
needs; for the 6809 NOS9 names a NitrOS-9 disk for it."""
import os, re, shutil, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor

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
            if len(l) > WIDTH: bad.append(f"{chapter}:{line + k + 1}: longer than {WIDTH} characters")
        classes = [c for c, _, _ in ATTR.findall(m[1] or "") if c]
        attrs = {k: v for _, k, v in ATTR.findall(m[1] or "") if k}
        if "file" in attrs: files[attrs["file"]] = m[2]
        if "run" not in classes: continue
        e = Example(); e.where = f"{chapter}:{line}"; e.text = m[2]; e.attrs = attrs; e.files = dict(files)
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


LANGS = {"forth": Forth}


def machine(lang, cpu, batch):
    "Run the examples on one machine; the list of what they wrote, None for one that did not end"
    w = tempfile.mkdtemp(); disk = lang.disk(cpu)
    try:
        shutil.copy(disk, w + "/d.dsk"); os.mkdir(w + "/in"); go = []; ini(cpu, w)
        for n, e in enumerate(batch):
            text, cmds = lang.commands(e, n); open(f"{w}/in/e{n}", "w").write(text); go += cmds + [f"echo x >z{n}"]
            for f, t in e.files.items(): open(f"{w}/in/{f}", "w").write(t)
            for f in e.attrs.get("needs", "").split(): shutil.copy(f"{ROOT}/{f}", w + "/in/")
        open(w + "/in/go", "w").write("\n".join(go) + "\necho x >zz\n")
        r = podman(w, "for f in in/*; do os9 copy -l $f d.dsk,$(basename $f) || exit 1; done")
        if r.returncode: sys.exit("manual: files not copied: " + r.stderr)
        p = lambda n: "~" * n
        keys = f"DOS\n{p(60)}" + (f"\n{p(20)}" if cpu == "9" else "") + f"chd /d1\n{p(4)}chx /d1/cmds\n{p(4)}shell <go >>errs\n"
        env = dict(os.environ, VCC_INI=w + "/run.ini", VCC_DISK1=w + "/d.dsk", VCC_FRAMESKIP="100", VCC_SHOT_TEXT=w + "/screen")
        frames = 9000 + len(batch) * int(os.environ.get("EACH", "1100"))
        vcc = os.environ.get("VCC", HOME + "/vcc")
        with open(w + "/log", "w") as log:
            subprocess.run([vcc + "/build/vcc-headless", HOME + "/roms/coco3.rom", str(frames), keys], env=env, stdout=log, stderr=log, timeout=300)
        podman(w, "mkdir o; for f in $(os9 dir d.dsk | tail -n +3); do case $f in o[0-9]*|z*|errs) os9 copy -l d.dsk,$f o/$f;; esac; done")
        res = []
        for n in range(len(batch)):
            if not os.path.exists(f"{w}/o/z{n}"): res.append(None); continue
            t = ""
            for k in "abcdefgh":
                f = f"{w}/o/o{n}{k}"
                if os.path.exists(f):
                    x = open(f, encoding="latin-1", newline="").read(); t += x + ("\n" if x and not x.endswith("\n") else "")
            res.append(lang.clean(t))
        if os.environ.get("KEEP"): shutil.copytree(w, os.environ["KEEP"] + f"/{cpu}-{os.getpid()}-{id(batch)}")
        return res
    finally: shutil.rmtree(w, ignore_errors=True)


def run(lang, cpus, found):
    "{(cpu, index): text}"
    for c in cpus: lang.disk(c)
    jobs = [(c, list(range(i, min(i + BATCH, len(found))))) for c in cpus for i in range(0, len(found), BATCH)]; got = {}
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


def entries(name):
    "[(word, section, link)] of all entries: lines with the words in backquotes and an explanation, `:   `, under them"
    r = []; ch = 0; sec = ident = ""
    for c in config(name)[1]:
        text = FENCE.sub("", open(os.path.join(MAN, name, c), encoding="utf-8").read())
        for m in re.finditer(r"^(#{1,2}) (.*)|^(`.*)\n(?=:   )", text, re.M):
            if m[1]:
                if "{-}" in m[2]: sec = ""; continue
                if m[1] == "#": ch += 1; sec = str(ch); s = 0
                else: s += 1; sec = f"{ch}.{s}"
                i = re.search(r"\{#([\w-]+)", m[2]); ident = i[1] if i else ""
                if not i: sys.exit(f"manual: {c}: a heading without {{#name}}: {m[2]}")
            elif sec: r += [(w, sec, ident) for w in re.findall(r"`([^`]+)`", m[3])]
    return r


def words(name):
    "Each word needs an entry, or a place in the chapter of internal ones"
    named = {w.upper() for w, _, _ in entries(name)}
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
        text = re.sub(r"^`[^\n]*(?=\n:   )", lambda m: re.sub(r"(?<=` )\( .*?\)(?=$|, `| \()|(?<=\) )\( R: .*?\)", r"`\g<0>`", m[0]), text, flags=re.M)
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
        for w, sec, ident in entries(name): have.setdefault(w, []).append(f"[{sec}](#{ident})")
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


def main():
    a = sys.argv[1:]; cpus = ["6", "9"]
    if "--cpu" in a: i = a.index("--cpu"); cpus = [a[i + 1]]; del a[i:i + 2]
    if len(a) < 2 or a[1] not in LANGS: sys.exit(__doc__)
    if a[0] == "check": sys.exit(not check(a[1], cpus, a[2:]))
    if a[0] == "words": sys.exit(not words(a[1]))
    if a[0] == "build": build(a[1], a[2] if len(a) > 2 else "all"); return
    if a[0] == "try":
        ex = []
        for f in a[2:]:
            e = Example(); e.text = open(f).read(); e.files = {}; e.attrs = {}; e.where = f
            m = re.match(r"\\ manual: (.*)\n", e.text)
            if m: e.attrs = {k: v for _, k, v in ATTR.findall(m[1]) if k}; e.text = e.text[m.end():]
            ex.append(e)
        got = run(LANGS[a[1]], cpus, ex)
        for i, e in enumerate(ex):
            for c in cpus: print(f"== {e.where} on {c}\n{got[c, i]}" if c == cpus[0] or got[c, i] != got[cpus[0], i] else f"== the same on {c}")
        return
    sys.exit(__doc__)


main()
