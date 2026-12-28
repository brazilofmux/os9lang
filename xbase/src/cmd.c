/* Commands: a line at a time */
#include "xb.h"
#include "table.h"
#include "prog.h"
#include "ndx.h"
#include "screen.h"
#include "get.h"
#include "text.h"
#include "form.h"
#include "memo.h"

struct settings set = { 1, 1, 0, 0, 1, 1, 1, 0, 0, 0, 1, 0, 1, 1, 0, 0, 0, 1, 0, 50, 0, 2, 0, 1900 };
char *theline, macros[LINE];
static byte none;

static void end(void) { skip(); if (*p) wrong(E_PHRASE, p); }

/* a file's name: up to a blank, or in quotes. Without a point it gets ext */
char *filename(char *to, char *ext)
{
    char *q = to, c = ' ';
    int point = 0;

    skip();
    if (*p == '(') {                    /* an expression says it */
        struct value *v;
        p++; v = eval('C');
        if (*p++ != ')') wrong(E_PAREN, p - 1);
        if (v->len > 70) error(E_LONG);
        memcpy(to, v->u.s, v->len); q = to + v->len;
        while (q > to && q[-1] == ' ') q--;
        *q = 0;
        point = strchr(to, '.') != 0;
        sp--;
        if (q > to && !point) strcpy(q, ext);
        return to;
    }
    if (*p == '"' || *p == '\'') c = *p++;
    while (*p && *p != c && !(c == ' ' && *p == ',')) {
        if (q - to > 70) wrong(E_LONG, p);
        if (*p == '.') point = 1;
        if (*p == '/') point = 0;
        *q++ = *p++;
    }
    if (c != ' ' && *p++ != c) wrong(E_STRING, p - 1);
    *q = 0;
    if (q > to && !point) strcpy(q, ext);
    return to;
}

/* &name becomes what the variable has, also inside of quotes; a comment goes away. raw: a line of TEXT, where all else stays */
char *expand(char *from, char *to, int raw)
{
    char n[NAME + 1], *s = from, *q = to, *was, quote = 0;
    struct sym *y;
    int k;

    if (!raw) while (*s == ' ' || *s == '\t') s++;
    if (!raw && *s == '*') { *to = 0; return to; }
    if (!strchr(s, '&')) {
        if (raw) return s;
        q = s + strlen(s);
        while (q > s && (q[-1] == ' ' || q[-1] == '\t')) q--;
        *q = 0;
        return s;
    }
    while (*s) {
        if (quote) { if (*s == quote) quote = 0; }
        else if (!raw && (*s == '"' || *s == '\'')) quote = *s;
        else if (!raw && *s == '&' && s[1] == '&') break;
        if (*s == '&' && (isalpha(s[1] & 255) || s[1] == '_')) {
            was = s; p = s + 1; name(n); s = p;
            y = symbol(n);
            if (y->v && y->v->v.t == 'C') {
                if (*s == '.') s++;
                k = y->v->v.len;
                if (q - to + k >= LINE - 1) error(E_LINE);
                memcpy(q, y->v->v.u.s, k); q += k;
                continue;
            }
            if (!quote && !raw) { theline = from; wrong(E_VARIABLE, was); }
            s = was;
        }
        if (q - to == LINE - 1) error(E_LINE);
        *q++ = *s++;
    }
    while (!raw && q > to && (q[-1] == ' ' || q[-1] == '\t')) q--;
    *q = 0;
    return to;
}

static void talk(struct value *v)
{
    if (set.talk && prompting) { if (column > 0) newline(); show(v); newline(); }
}

static void query(int fresh)
{
    struct value *v = sp + 1;

    skip();
    if (*p) for (;;) {                  /* all of it first: a line with an error writes nothing */
        eval(0);
        if (*p != ',') break;
        p++;
    }
    end();
    if (fresh) newline();
    for (; v <= sp; v++) { show(v); if (v < sp) out(" ", 1); }
    restmemo();
}

static void store(void)
{
    struct value *v = eval(0), *e;
    struct sym *s;

    if (!word("TO")) wrong(E_SYNTAX, p);
    do {
        if (*p == ',') p++;
        e = target(&s);
        setto(s, e, v);
        skip();
    } while (*p == ',');
    end();
    talk(v);
}

/* name = , name := , name += , name[i] = and so on: is it that? */
static int assignment(void)
{
    char n[NAME + 1], *was = p;
    struct sym *s;
    struct value *v, *e;
    char op = 0;

    if (toupper(*p & 255) == 'M' && p[1] == '-' && p[2] == '>') p += 3;
    if (!name(n)) return 0;
    skip();
    if (*p != '[' && *p != '=' && !(*p && strchr("+-*/:", *p) && (p[1] == '=' || (p[1] == *p && *p != '/')))) { p = was; return 0; }
    p -= strlen(n); while (toupper(*p & 255) != *n || !(p == was || p[-1] == '>')) p--;
    e = target(&s);
    if (*p && strchr("+-*/:", *p)) op = *p++;
    if (op && op != ':') {
        if (!e) e = &known(s)->v; else if (e->t == 'U') error(E_VARIABLE);
        *++sp = *e;
        if (*p == op) { p++; ++sp; whole(sp, 1L); }
        else { if (*p++ != '=') wrong(E_SYNTAX, p - 1); eval(0); }
        if (op == '+' || op == '-') plus(sp - 1, sp, op == '-');
        else {
            if (!NUMERIC(sp) || !NUMERIC(sp - 1)) error(E_TYPE);
            if (op == '*') multiply(sp - 1, sp); else divide(sp - 1, sp);
        }
        v = --sp;
    } else { if (*p++ != '=') wrong(E_SYNTAX, p - 1); v = eval(0); }
    end();
    setto(s, e, v);
    talk(v);
    return 1;
}

static void ask(int input)              /* ACCEPT, INPUT */
{
    char buf[LONGEST + 2], *was;
    struct sym *s;
    struct value *v, w, *e;
    int k;

    v = 0;
    skip();
    if (*p && !word("TO")) { v = eval('C'); if (!word("TO")) wrong(E_SYNTAX, p); }
    e = target(&s);
    end();
    for (;;) {
        newline();
        if (v) show(v);
        settle();
        k = getline1(buf, LONGEST + 1); typed(); if (k >= 0) echoed(buf);
        if (k < 0) error(E_BREAK);
        if (!input) { w.t = 'C'; w.len = k; w.dec = 0; w.u.s = buf; setto(s, e, &w); return; }
        was = p; p = buf; skip();
        if (*p) { theline = buf; setto(s, e, eval(0)); return; }
        p = was;
    }
}

static void await(void)
{
    char n[NAME + 1], c;
    struct value *v = 0, w;
    int to, k;

    skip();
    to = word("TO");
    if (*p && !to) { v = eval('C'); to = word("TO"); }
    if (to && !name(n)) wrong(E_SYNTAX, p);
    end();
    newline();
    if (v) show(v); else outs("Press any key to continue...");
    settle();
    k = key(); c = k;
    if (k == ESC && set.escape && screened) error(E_BREAK);
    if (k >= ' ' && k < 127) out(&c, 1);
    if (to) { w.t = 'C'; w.len = k >= ' ' && k < 256; w.dec = 0; w.u.s = &c; assign(symbol(n), &w); }
    newline(); typed();
}

static struct { char *name; byte *what; } flags[] = {
    { "TALK", &set.talk }, { "DELETED", &set.deleted }, { "HEADING", &set.heading }, { "FIXED", &set.fixed }, { "EXACT", &set.exact }, { "CENTURY", &set.century },
    { "EXCLUSIVE", &set.exclusive }, { "SAFETY", &set.safety }, { "BELL", &set.bell }, { "ESCAPE", &set.escape }, { "UNIQUE", &set.unique }, { "SOFTSEEK", &set.softseek },
    { "CONFIRM", &set.confirm }, { "INTENSITY", &set.intensity }, { "MENU", &set.menu }, { "SCOREBOARD", &set.scoreboard },
    { "STATUS", &set.status }, { "WRAP", &set.wrap },
    /* these are taken, and do nothing yet */
    { "ECHO", &none }, { "HELP", &none }, { "STEP", &none }, { 0, 0 }
};
extern struct form { char *name, order[4], sep; } forms[];

static void setting(void)
{
    char f[70];
    int k;

    for (k = 0; flags[k].name; k++) if (word(flags[k].name)) {
        if (word("ON")) *flags[k].what = 1;
        else if (word("OFF")) *flags[k].what = 0;
        else if (*p == '(') *flags[k].what = eval('L')->u.l;
        else wrong(E_PHRASE, p);
        return;
    }
    if (setorder() || setothers()) return;
    if (word("DELIMITERS")) {
        if (word("ON")) set.delimiters = 1;
        else if (word("OFF")) set.delimiters = 0;
        else {
            if (!word("TO")) wrong(E_PHRASE, p);
            delimiter[0] = delimiter[1] = ':';
            if (!word("DEFAULT")) { eval('C'); if (sp->len) { delimiter[0] = *sp->u.s; delimiter[1] = sp->u.s[sp->len > 1]; } }
        }
        return;
    }
    if (word("FORMAT")) {
        char f[80];
        word("TO"); skip(); *f = 0; if (*p) filename(f, ".fmt");
        setformat(*f ? f : (char *)0);
        return;
    }
    if (word("CURSOR")) { k = word("ON"); if (!k && !word("OFF")) wrong(E_PHRASE, p); cursor(k); return; }
    if (word("COLOR") || word("COLOUR")) { word("TO"); skip(); colour(p, strlen(p)); p += strlen(p); return; }
    if (word("MESSAGE")) { word("TO"); skip(); k = 0; if (*p) k = integer(eval('N')); if (k < 0 || k >= rows) error(E_SCREEN); set.message = k; return; }
    if (word("MEMOWIDTH")) { word("TO"); k = integer(eval('N')); if (k < 1 || k > LONGEST) error(E_ARGUMENT); set.memowidth = k; return; }
    if (word("DECIMALS")) {
        k = 0;
        if (word("TO") && *p) k = integer(eval('N'));
        if (k < 0 || k > 15) error(E_ARGUMENT);
        set.decimals = k;
    } else if (word("EPOCH")) {
        if (!word("TO")) wrong(E_SYNTAX, p);
        k = integer(eval('N'));
        if (k < 100 || k > 9900) error(E_ARGUMENT);
        set.epoch = k;
    } else if (word("DATE")) {
        word("TO");
        for (k = 0; *forms[k].name; k++) if (word(forms[k].name)) { set.date = k; return; }
        wrong(E_PHRASE, p);
    } else if (word("PROCEDURE")) {
        if (!word("TO")) wrong(E_SYNTAX, p);
        filename(f, ".prg"); end();
        setprocedure(*f ? f : (char *)0);
    } else if (word("DEFAULT")) {       /* TO a folder */
        if (!word("TO")) wrong(E_SYNTAX, p);
        filename(f, "");
        if (!setfolder(f)) error(E_NOFILE);
    } else wrong(E_PHRASE, p);
}

static void shell(void)
{
    char buf[40];
    int k;

    settle(); lend(0); cooked();
    k = system(p); typed(); row = rows - 1;
    lend(1);
    if (k) { sprintf(buf, "Error #%d", k & 255); outs(buf); newline(); }
}

int exists(char *file)
{
    FILE *f = fopen(file, "r");

    if (f) fclose(f);
    return f != 0;
}

/* the memos that belong to a table: 1: it is one, and has some, or could have */
static int memofile(char *to, char *table, char *ext)
{
    char *q = strrchr(table, '.');

    if (!q || (strcmp(q, ".dbf") && strcmp(q, ".DBF"))) return 0;
    if (to != table) strcpy(to, table);
    strcpy(to + (q - table), ext);
    return 1;
}

static void erase(void)
{
    char f[80], t[80];

    filename(f, ""); end();
    theopen(f, -1);
    if (remove(f)) error(E_NOFILE);
    if (memofile(t, f, ".dbt") && exists(t)) remove(t);
    if (memofile(t, f, ".lck") && exists(t)) remove(t);
}

static void renaming(void)
{
    char f[80], t[80];

    filename(f, "");
    if (!word("TO")) wrong(E_SYNTAX, p);
    filename(t, ""); end();
    theopen(f, -1);
    if (!exists(f)) error(E_NOFILE);
    if (exists(t) || rename(f, t)) error(E_CREATE);
    if (memofile(f, f, ".dbt") && memofile(t, t, ".dbt") && exists(f)) rename(f, t);
}

static char *verbs[] = {
#define V(n) #n,
#include "verbs.h"
#undef V
    0
};
enum {
#define V(n) V_##n,
#include "verbs.h"
#undef V
    VERBS
};

int isverb(char *line) { p = line; return oneof(verbs) >= 0; }

/* CREATE, MODIFY: a report or a label? (There may be a table that is called so) */
static int designs(void)
{
    char *was = p;
    int k = word("REPORT") ? 1 : word("LABEL") ? 2 : 0;

    skip();
    if (!k || !*p || *p == '(' || *p == '.') { p = was; return 0; }
    if (k == 1) designreport(); else designlabel();
    return 1;
}

/* 1; 0: that was QUIT, 2: CANCEL, 4: RETRY, 5: RESUME, 6: SUSPEND; 3: see execute */
int command1(char *line)
{
    int k;

    sp = base; forgetcode(); forgetchars(); forgetroom();
    theline = line; p = line;
    theline = p = expand(line, macros, 0);
    skip();
    if (!*p) return 1;
    if (*p == '?') { p++; if (*p == '?') { p++; query(0); } else query(1); return 1; }
    if (*p == '@') { p++; atcommand(); return 1; }
    if (*p == '!') { p++; shell(); return 1; }
    if (isdigit(*p & 255)) { gorecord(); return 1; }
    if (assignment()) return 1;
    switch (k = oneof(verbs)) {
    case V_NOTE: break;
    case V_STORE: store(); break;
    case V_SET: setting(); end(); break;
    case V_ACCEPT: ask(0); break;
    case V_INPUT: ask(1); break;
    case V_WAIT: await(); break;
    case V_PUBLIC: declare('G'); end(); break;
    case V_PRIVATE: if (!privateall()) declare('P'); end(); break;
    case V_LOCAL: declare('L'); end(); break;
    case V_DECLARE: declare('D'); end(); break;
    case V_STATIC: staticvars(); break;
    case V_SUSPEND: end(); return 6;
    case V_RESUME: end(); return 5;
    case V_ON: onwhat(); break;
    case V_CANCEL: end(); return 2;
    case V_RETRY: end(); return 4;
    case V_RELEASE: release(); end(); break;
    case V_SAVE: save(); break;
    case V_RESTORE: restore(); break;
    case V_DISPLAY: case V_LIST:
        if (word("MEMORY")) { int o = whereto(); end(); newline(); display(k == V_DISPLAY && terminal1 && !o); }
        else if (word("STATUS")) { int o = whereto(); end(); status(k == V_DISPLAY && terminal1 && !o); }
        else list(k == V_DISPLAY, k == V_DISPLAY && terminal1);
        usual(0);
        break;
    case V_CLEAR:
        if (word("MEMORY")) { end(); clearmemory(); }
        else if (word("ALL")) { end(); clearmemory(); closeall(); }
        else if (word("GETS")) { end(); freegets(); }
        else if (word("TYPEAHEAD")) { end(); typeahead("", 0); }
        else { word("SCREEN"); end(); freegets(); if (screened) wipeall(); }
        break;
    case V_RUN: shell(); break;
    case V_READ: read1(); break;
    case V_EDIT: case V_CHANGE:
        needed(); skip();
        if (*p) { word("RECORD"); go(here, (i32)real(eval('N'))); }
        end(); editing(0); break;
    case V_INSERT: needed(); insert(); break;
    case V_BROWSE: needed(); browsing(); break;
    case V_MENU: menuto(); break;
    case V_KEYBOARD: keyboard(); break;
    case V_DO: return dofile();
    case V_USE: use(); break;
    case V_SELECT: selecting(); break;
    case V_CLOSE: if (word("PROCEDURE")) { end(); setprocedure((char *)0); break; }
        if (word("FORMAT")) { end(); setformat((char *)0); break; }
        if (word("ALTERNATE")) { end(); closealternate(); break; }
        if (word("INDEXES")) { end(); indexclose(needed()); break; }
        k = word("ALL"); if (!k) word("DATABASES");
        end(); closeall();
        if (k) { setprocedure((char *)0); setformat((char *)0); closealternate(); }
        break;
    case V_CREATE: if (!designs()) create(); break;
    case V_GO: case V_GOTO: gorecord(); break;
    case V_SKIP: skipping(); break;
    case V_LOCATE: locate(); break;
    case V_CONTINUE: continue1(); break;
    case V_REPLACE: replace(); break;
    case V_DELETE: if (word("FILE")) erase(); else mark1('*'); break;
    case V_ERASE: erase(); break;
    case V_RENAME: renaming(); break;
    case V_RECALL: mark1(' '); break;
    case V_PACK: pack(); break;
    case V_ZAP: zap(); break;
    case V_COUNT: count(); break;
    case V_SUM: sum(0); break;
    case V_AVERAGE: sum(1); break;
    case V_COPY: if (word("FILE")) copyfile(); else if (word("MEMO")) copymemo(); else copy(); break;
    case V_TYPE: type1(); break;
    case V_MODIFY:
        if (word("COMMAND")) modifyfile((char *)0, ".prg");
        else if (word("FILE")) modifyfile((char *)0, ".txt");
        else if (designs()) ;
        else wrong(E_PHRASE, p);
        break;
    case V_UNLOCK: unlocking(); break;
    case V_REPORT: reporting(); break;
    case V_LABEL: labeling(); break;
    case V_EJECT: end(); eject(); break;
    case V_APPEND: if (word("MEMO")) appendmemo(); else append(); break;
    case V_INDEX: indexing(); break;
    case V_SEEK: seeking(0); break;
    case V_FIND: seeking(1); break;
    case V_REINDEX: end(); reindex(); break;
    case V_SORT: sorting(); break;
    case V_TOTAL: totalling(); break;
    case V_UPDATE: updating(); break;
    case V_JOIN: joining(); break;
    case V_QUIT: end(); closeall(); return 0;
    default:
        k = p - theline;
        { char n[NAME + 1]; if (!name(n) || *p != '(') wrong(E_VERB, theline + k); }
        p = theline + k; eval(0); end();
    }
    return 1;
}

/* a line at the prompt. The same, and 7: an error */
int command(char *line)
{
    jmp_buf now, *old = home;
    int k, was = current;

    home = &now;
    if (setjmp(now)) {
        k = 7; if (failed == E_INUSE) neterr = 1;
        if (failed == E_UNWIND) { if (!pending) k = 0; pending = 1; }
        else report();
        letgo(running ? running + 1 : 0); freegets();
    } else { p = line; theline = 0; k = command1(line); if (k == 5 && !running) error(E_NOTSUSPENDED); }
    if (setjmp(now)) { report(); k = 7; }
    else {
        tidy(was);
        forgetprograms();
        settle();
    }
    home = old;
    return k;
}

/* the prompt, and what is typed there: as command; -1: that was the end */
int prompt1(char *line)
{
    int k;

    if (column > 0) newline();
    outs(". ");
    k = getline1(line, LINE);
    typed(); if (k > 0) echoed(line);
    return k == -2 ? 1 : k >= 0 ? command(line) : -1;
}
