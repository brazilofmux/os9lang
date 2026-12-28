/* Files: SELECT, FD, and the statements for them. The numbers of status, how and mode are those of ../lib/file.h */
#include "cob.h"

#define OPTIONAL 1
#define STANDARD 2
enum { INPUT = 1, OUTPUT, IO, EXTEND };
/* as in ../lib/table.h */
enum { S_ALL = 1, S_NONE = 2, M_MANUAL = 4, M_AUTO = 8, M_MANY = 16 };
enum { L_WITH = 1, L_NO = 2, L_IGNORE = 4, L_SKIP = 8, L_TIMES = 16, L_SECONDS = 32, L_FOREVER = 64 };

struct afile files[FILES + 1];
int nfiles = 0;
int uses[4];
unsigned pagename = 0;
static unsigned later[FILES * 4 + 1];   /* names of items for LINAGE */
static int nlater = 0;

int filenamed(void)
{
    char s[256];
    int k;

    if (tok == T_NAME) for (k = 1; k <= nfiles; k++) { fetch(files[k].name, s); if (strcmp(s, tbuf) == 0) return k; }
    return 0;
}

int thefile(void)
{
    int k;

    if (tok != T_NAME) error("the name of a file is missing", tbuf);
    k = filenamed();
    if (!k) error("there is no SELECT for this file", tbuf);
    next();
    return k;
}

/* one that is no SORT's */
static int realfile(void)
{
    int k = thefile();

    if (files[k].flags & SORTFILE) error("this is a file for SORT", 0);
    return k;
}

int filewith(int k)
{
    int f;

    while (item(k)->parent) k = item(k)->parent;
    for (f = 1; f <= nfiles; f++) if (files[f].first && ((k >= files[f].first && k <= files[f].last) || k == files[f].counter)) return f;
    return 0;
}

int maybe(char *w)
{
    if (!is(w)) return 0;
    next();
    return 1;
}

unsigned integer(void)
{
    long v;

    if (tok != T_NUM || strchr(tbuf, '.')) error("a number is missing", tbuf);
    v = tlen > 5 ? 99999L : atol(tbuf);
    if (v > 32767) error("this number is too large", tbuf);
    next();
    return (unsigned)v;
}

/* ---- SELECT */
static void assign(struct afile *f)
{
    next(); have(W_TO);
    if (!maybe("EXTERNAL")) maybe("DYNAMIC");
    if (tok == W_DISPLAY) { next(); f->flags |= STANDARD; f->org = LINES; return; }
    if (maybe("KEYBOARD")) { f->flags |= STANDARD; f->org = LINES; return; }
    if (tok != T_NAME && tok != T_STR) error("the name of the file is missing behind ASSIGN", tbuf);
    if (is("PRINTER")) { next(); f->org = LINES; if (tok != T_STR && tok != T_NAME) { f->assign = keep("/p", 2); return; } }
    else if (is("DISK") || is("DISC")) { next(); if (tok != T_STR && tok != T_NAME) error("the name of the file is missing behind DISK", tbuf); }
    if (tok == T_STR) {
        if (tlen > 80) error("this is too long for the name of a file", 0);
        f->assign = keep(tbuf, tlen);
        next();
        return;
    }
    f->isname = 1;
    f->assign = latername();
}

static void relativekey(struct afile *f)
{
    have(W_KEY); have(W_IS);
    f->relkey = latername();
}

static void akey(struct afile *f, int alternate)
{
    struct akey *q;
    int k;

    have(W_KEY); have(W_IS);
    if (nakeys == KEYS) fatal("there are too many keys", 0);
    if (!alternate && f->prime++) error("there is a RECORD KEY already", 0);
    if (f->nkeys == 7) error("a file has 7 keys at most", 0);
    q = akeys + nakeys + 1;
    q->name = latername();
    if (!alternate) {                   /* it is the first one of the file */
        unsigned n = q->name;

        for (k = f->nkeys; k; k--, q--) *q = q[-1];
        q->name = n;
    }
    q->file = f - files; q->dups = 0;
    nakeys++; f->nkeys++;
    if (alternate) {
        if (have(W_WITH)) { if (!maybe("DUPLICATES")) error("DUPLICATES is missing", tbuf); q->dups = 1; }
        else if (maybe("DUPLICATES")) q->dups = 1;
    }
}

static void organization(struct afile *f)
{
    if (have(W_INDEXED)) { f->org = INDEXED; return; }
    if (maybe("RELATIVE")) { f->org = RELATIVE; if (tok == W_KEY) relativekey(f); return; }
    if (have(W_LINE)) f->org = LINES;
    else if (have(W_RECORD)) maybe("BINARY");
    if (!maybe("SEQUENTIAL")) error("SEQUENTIAL is missing", tbuf);
}

/* behind SHARING */
static int others(void)
{
    have(W_WITH);
    if (have(W_ALL)) { have(W_OTHER); return S_ALL; }
    if (have(W_NO)) { have(W_OTHER); return S_NONE; }
    error("ALL OTHER or NO OTHER is missing", tbuf);
    return 0;
}

/* LOCK MODE IS ... WITH LOCK ON [MULTIPLE] RECORDS */
static void lockmode(struct afile *f)
{
    have(W_MODE); have(W_IS);
    f->sharing &= ~(M_MANUAL | M_AUTO | M_MANY);
    if (maybe("EXCLUSIVE")) { f->sharing = S_NONE; return; }
    if (maybe("MANUAL")) f->sharing |= M_MANUAL;
    else if (maybe("AUTOMATIC")) f->sharing |= M_AUTO;
    else error("MANUAL, AUTOMATIC or EXCLUSIVE is missing", tbuf);
    if (tok != W_WITH && !is("LOCK")) return;
    have(W_WITH);
    if (!maybe("LOCK")) error("LOCK is missing", tbuf);
    have(W_ON);
    if (maybe("MULTIPLE")) f->sharing |= M_MANY;
    if (!have(W_RECORD)) maybe("RECORDS");
}

static void selects(void)
{
    struct afile *f;

    next();
    if (nfiles == FILES) fatal("there are too many files", 0);
    f = files + nfiles + 1;
    memset(f, 0, sizeof *f);
    if (maybe("OPTIONAL")) f->flags = OPTIONAL;
    if (tok != T_NAME) error("the name of a file is missing", tbuf);
    if (filenamed()) error("there is a file of this name already", tbuf);
    f->name = keep(tbuf, tlen);
    f->line = line;
    f->thing = ++things;
    nfiles++;
    next();
    while (tok != '.') {
        if (tok == W_ASSIGN) assign(f);
        else if (have(W_ORGANIZATION)) { have(W_IS); organization(f); }
        else if (is("RELATIVE")) {              /* what the file is, or its key */
            next();
            if (tok == W_KEY || tok == W_IS || (tok == T_NAME && f->org == RELATIVE && !f->relkey && !is("RESERVE") && !is("PADDING") && !is("ALTERNATE"))) relativekey(f);
            else f->org = RELATIVE;
        } else if (maybe("ALTERNATE")) { have(W_RECORD); akey(f, 1); }
        else if (tok == W_LINE || tok == W_RECORD || tok == W_INDEXED || is("SEQUENTIAL")) {
            if (tok == W_RECORD) {
                next();
                if (tok == W_DELIMITER) { next(); have(W_IS); if (tok == T_NAME) next(); continue; }
                if (tok == W_KEY || tok == W_IS || (tok == T_NAME && !is("BINARY") && !is("SEQUENTIAL"))) { akey(f, 0); continue; }
            }
            organization(f);
        } else if (have(W_ACCESS)) {
            have(W_MODE); have(W_IS);
            if (maybe("RANDOM")) f->access = 1; else if (maybe("DYNAMIC")) f->access = 2;
            else if (!maybe("SEQUENTIAL")) error("SEQUENTIAL, RANDOM or DYNAMIC is missing", tbuf);
        } else if (tok == W_FILE || tok == W_STATUS) {
            have(W_FILE); want(W_STATUS, "STATUS is missing"); have(W_IS);
            f->status = latername();
        } else if (maybe("RESERVE")) { integer(); if (!maybe("AREA")) maybe("AREAS"); }
        else if (maybe("PADDING")) { maybe("CHARACTER"); have(W_IS); if (tok != T_STR && tok != T_NAME) error("a character is missing", tbuf); next(); }
        else if (maybe("SHARING")) f->sharing = (f->sharing & ~(S_ALL | S_NONE)) | others();
        else if (maybe("LOCK")) lockmode(f);
        else if (tok == W_GLOBAL || tok == W_EXTERNAL) error("a file cannot be GLOBAL or EXTERNAL here", 0);
        else error("a period is missing, or this clause is not known", tbuf);
    }
    next();
    if (!(f->sharing & (S_ALL | S_NONE)) && f->sharing) f->sharing |= S_ALL;
    errorline = f->line;
    if (f->org == INDEXED && !f->prime) warn("RECORD KEY is missing", 0);
    if (f->org != INDEXED && f->nkeys) warn("RECORD KEY needs ORGANIZATION INDEXED", 0);
    if (f->org != RELATIVE && f->relkey) warn("RELATIVE KEY needs ORGANIZATION RELATIVE", 0);
    if (f->org < INDEXED && f->access) warn("ACCESS RANDOM and DYNAMIC need an indexed or a relative file", 0);
    if (f->org < INDEXED && f->sharing) warn("LOCK MODE and SHARING need an indexed or a relative file", 0);
    if (f->sharing & M_MANY && !f->access) warn("LOCK ON MULTIPLE RECORDS needs ACCESS RANDOM or DYNAMIC", 0);
    if (f->org >= INDEXED && f->flags & STANDARD) warn("a table must be on a disk", 0);
    errorline = 0;
    if (f->org >= INDEXED) f->table = ++things;
    if (!f->assign && !(f->flags & STANDARD)) { errorline = f->line; warn("ASSIGN is missing", 0); errorline = 0; f->assign = keep("x", 1); }
}

void inputoutput(void)
{
    if (setjmp(again)) { while (tok != '.' && tok != T_END) next(); next(); }
    else { next(); want(W_SECTION, "SECTION is missing"); want('.', "a period is missing"); }
    for (;;) {
        if (maybe("FILE-CONTROL")) want('.', "a period is missing");
        else if (tok == W_SELECT) selects();
        else if (maybe("I-O-CONTROL")) {
            want('.', "a period is missing");
            while (tok != W_DATA && tok != W_PROCEDURE && tok != T_END) {
                if (maybe("SAME")) {
                    int record = have(W_RECORD), first = 0, k;

                    maybe("AREA"); have(W_FOR);
                    for (; (k = filenamed()) != 0; next()) if (record) { if (!first) first = k; files[k].same = first; }
                } else next();
            }
        } else break;
    }
    if (tok != W_DATA && tok != W_PROCEDURE && tok != T_END) error("this cannot be here", tbuf);
    if (setjmp(again)) exit(1);
}

/* ---- FD */
static void aline(struct afile *f, int k)
{
    if (tok == T_NAME) { later[++nlater] = latername(); f->lines[k] = 32768u + nlater; }
    else f->lines[k] = integer();
}

int filedescription(int sort)
{
    int k, top;
    struct afile *f;

    next();
    k = thefile();
    f = files + k;
    if (f->first) error("this file has an FD already", 0);
    if (sort) { if (f->org >= INDEXED) error("this file cannot be sorted: SORT needs one of its own", 0); f->flags |= SORTFILE; f->org = SEQ; }
    while (tok != '.') {
        have(W_IS);
        if (maybe("BLOCK")) {
            maybe("CONTAINS");
            integer(); if (have(W_TO)) integer();
            if (!maybe("RECORDS")) have(W_CHARACTERS);
        } else if (have(W_RECORD)) {
            have(W_IS);
            if (have(W_VARYING)) {
                have(W_IN); have(W_SIZE);
                if (f->org == SEQ) f->org = VARYING;
                have(W_FROM); if (tok == T_NUM) f->least = integer();
                if (have(W_TO)) f->size = integer();
                have(W_CHARACTERS);
                if (have(W_DEPENDING)) { have(W_ON); if (f->org >= INDEXED) error("the records of a table have only one length", 0); f->depending = latername(); }
            } else {
                maybe("CONTAINS");
                f->size = integer();
                if (have(W_TO)) { f->least = f->size; f->size = integer(); if (f->org == SEQ) f->org = VARYING; }
                else f->flags |= FIXED;
                have(W_CHARACTERS);
            }
        } else if (maybe("LABEL")) {
            if (!maybe("RECORDS")) want(W_RECORD, "RECORD is missing");
            have(W_IS); have(W_ARE);
            if (!have(W_STANDARD)) want(W_OMITTED, "STANDARD or OMITTED is missing");
        } else if (have(W_VALUE)) {
            want(W_OF, "OF is missing");
            while (tok == T_NAME) { next(); have(W_IS); if (tok != T_NAME && tok != T_STR) error("a value is missing", tbuf); next(); }
        } else if (have(W_DATA)) {
            if (!maybe("RECORDS")) want(W_RECORD, "RECORD is missing");
            have(W_IS); have(W_ARE);
            while (tok == T_NAME && !is("LINAGE") && !is("LABEL") && !is("BLOCK") && !is("RECORDING")) next();
        } else if (maybe("RECORDING")) {
            have(W_MODE); have(W_IS);
            if (maybe("V")) { if (f->org == SEQ) f->org = VARYING; } else if (maybe("F")) f->flags |= FIXED; else error("F or V is missing", tbuf);
        } else if (maybe("LINAGE")) {
            have(W_IS);
            if (f->org >= INDEXED || sort) error("this file cannot be printed", 0);
            f->org = LINES;
            f->linage = ++things;
            aline(f, 0);
            if (tok == T_NAME && is("LINES")) next();
            for (;;) {
                have(W_WITH);
                top = 0;
                if (maybe("FOOTING")) { have(W_AT); aline(f, 1); continue; }
                maybe("LINES"); have(W_AT);
                if (maybe("TOP")) top = 2; else if (maybe("BOTTOM")) top = 3;
                if (!top) break;
                aline(f, top);
            }
        } else if (tok == W_REPORT || is("REPORTS")) {
            if (f->org >= INDEXED || sort) error("this file cannot be printed", 0);
            f->org = LINES;
            next(); reportof(k);
        }
        else if (tok == W_GLOBAL || tok == W_EXTERNAL) error("a file cannot be GLOBAL or EXTERNAL here", 0);
        else error("a period is missing, or this clause is not known", tbuf);
    }
    return k;
}

/* the records are there: how long are they, and are all of the same length? */
void endfile(int k)
{
    struct afile *f = files + k;
    unsigned most = 0, least = 65535u;
    int j;

    if (hasreport(k)) {                 /* its record is a line, and endreports finds a place for it */
        if (f->first) error("a file with a REPORT has no other records", 0);
        if (f->linage) error("a file with a REPORT has no LINAGE", 0);
        f->first = f->last = additem(0, 0);
        item(f->first)->type = F_ALNUM; item(f->first)->flags = REDEF; item(f->first)->level = 1;
        return;
    }
    if (!f->first) error("this file has no record", 0);
    for (j = f->first; j <= f->last; j++) if (!item(j)->parent && item(j)->type < F_COND && !(item(j)->flags & INDEX)) {
        if (item(j)->size > most) most = item(j)->size;
        if (shortest(j) < least) least = shortest(j);
    }
    if (f->org == SEQ && least != most && !(f->flags & FIXED)) f->org = VARYING;
    if (f->size && most > f->size) warn("a record is longer than RECORD says", 0);
    if (most > f->size) f->size = most;
    if (!f->least || f->least > least) f->least = least;
}

/* SAME RECORD AREA: another file of these that has its place already, or 0 */
int sharing(int k)
{
    int j;

    if (files[k].same) for (j = 1; j <= nfiles; j++) if (j != k && files[j].first && files[j].same == files[k].same) return j;
    return 0;
}

void filesknown(void)
{
    int k;

    for (k = 1; k <= nfiles; k++) if (!files[k].first) {
        char s[256];

        errorline = files[k].line; fetch(files[k].name, s);
        warn("this file has no FD", s);
    }
    errorline = 0;
    keysknown();
}

/* ---- the statements */
void filething(int k) { opg(O_lag, files[k].thing, 0); }

static int modeword(void)
{
    if (have(W_INPUT)) return INPUT;
    if (have(W_OUTPUT)) return OUTPUT;
    if (maybe("I-O")) return IO;
    if (maybe("EXTEND")) return EXTEND;
    return 0;
}

void use(int k)
{
    int m, j;

    usebegins();
    next();
    if (have(W_BEFORE)) { if (!maybe("REPORTING")) error("REPORTING is missing", tbuf); item(beforereport(finditem()))->value = k; return; }
    if (have(W_FOR)) error("this USE is not known", 0);
    have(W_AFTER); have(W_STANDARD);
    if (!maybe("EXCEPTION")) want(W_ERROR, "ERROR is missing");
    want(W_PROCEDURE, "PROCEDURE is missing"); have(W_ON);
    m = modeword();
    if (m) { if (uses[m - 1]) error("there is a section for this already", 0); uses[m - 1] = k; return; }
    do {
        m = realfile();
        if (files[m].use[0]) error("there is a section for this already", 0);
        for (j = 0; j < 4; j++) files[m].use[j] = k;
    } while (tok == T_NAME);
}

/* what statements say of locks: ADVANCING ON LOCK, IGNORING LOCK, RETRY ..., WITH [NO] LOCK, of those in may. They can be in several
 * places; what was there is added to was. */
static int lockflags;
static struct opnd *lockcount;
static void lockphrases(int k, int may)
{
    int was;

    for (;;) {
        was = lockflags;
        if (may & L_SKIP && have(W_ADVANCING)) { have(W_ON); if (!maybe("LOCK")) error("LOCK is missing", tbuf); lockflags |= L_SKIP; }
        else if (may & L_IGNORE && maybe("IGNORING")) { if (!maybe("LOCK")) error("LOCK is missing", tbuf); lockflags |= L_IGNORE; }
        else if (may & L_TIMES && maybe("RETRY")) {
            if (maybe("FOREVER")) lockflags |= L_FOREVER;
            else {
                have(W_FOR);
                lockcount = operand();
                if (!NUMBER(lockcount) || lockcount->scale > 0) error("RETRY needs a whole number", 0);
                if (maybe("SECONDS")) lockflags |= L_SECONDS; else if (have(W_TIMES)) lockflags |= L_TIMES; else error("TIMES or SECONDS is missing", tbuf);
            }
        } else if (may & L_WITH && (tok == W_WITH || tok == W_NO || is("LOCK"))) {
            int no;

            have(W_WITH); no = have(W_NO);
            if (!maybe("LOCK")) error("LOCK is missing", tbuf);
            lockflags |= no ? L_NO : L_WITH;
        } else break;
        if (k && files[k].org < INDEXED) error("only indexed and relative files have locks", 0);
        if (lockflags & (L_WITH | L_NO) && files[k].sharing & M_AUTO) error("WITH LOCK and WITH NO LOCK are not for LOCK MODE IS AUTOMATIC", 0);
        if (lockflags & (L_WITH | L_NO) && !(files[k].sharing & M_MANUAL)) error("this needs LOCK MODE IS MANUAL in the file's SELECT", 0);
        if ((lockflags & 7) & ((lockflags & 7) - 1)) error("only one of WITH LOCK, WITH NO LOCK and IGNORING LOCK can be here", 0);
        if (lockflags == was) error("this phrase is here twice", 0);
    }
}
static void nolocks(void) { lockflags = 0; lockcount = 0; }
static void telllocks(void)             /* the runtime is told, before the statement */
{
    if (!lockflags) return;
    if (lockcount) loadint(lockcount); else op1(O_con, 0);
    op1(O_con, lockflags); call("cb_locking", 2, 0);
}

void unlockfile(void)
{
    int k;

    next();
    k = realfile();
    if (files[k].org < INDEXED) error("only indexed and relative files have locks", 0);
    if (!have(W_RECORD)) maybe("RECORDS");
    filething(k); call("cb_tunlock", 1, 0);
}

void openfiles(void)
{
    int m, k, share;

    next();
    m = modeword();
    if (!m) error("INPUT, OUTPUT, I-O or EXTEND is missing", tbuf);
    do {
        nolocks();
        share = maybe("SHARING") ? others() : 0;
        lockphrases(0, L_TIMES);
        do {
            k = realfile();
            if ((share || lockflags) && files[k].org < INDEXED) error("only indexed and relative files have locks", 0);
            if (m == IO && files[k].org == LINES) error("lines cannot be opened for I-O", 0);
            if ((m == INPUT || m == IO) && hasreport(k)) error("a file with a REPORT is for OUTPUT or EXTEND", 0);
            if (m == EXTEND && files[k].linage) error("a file with LINAGE cannot be opened to EXTEND it", 0);
            if (m == EXTEND && files[k].access) error("a file must have ACCESS SEQUENTIAL to EXTEND it", 0);
            if (is("REVERSED")) error("REVERSED is not known", 0);
            if (have(W_WITH) || tok == W_NO) { want(W_NO, "NO REWIND is missing"); if (!maybe("REWIND")) error("REWIND is missing", tbuf); }
            lockflags |= share; telllocks(); lockflags &= ~share;
            op1(O_con, m); filething(k); call(files[k].org >= INDEXED ? "cb_topen" : "cb_open", 2, 0);
        } while (filenamed());
        m = modeword();
    } while (m);
}

void closefiles(void)
{
    int k, how;

    next();
    do {
        k = realfile(); how = 0;
        if (maybe("REEL") || maybe("UNIT")) { how = 2; if (have(W_FOR)) maybe("REMOVAL"); }
        if (have(W_WITH) || tok == W_NO || is("LOCK")) {
            if (maybe("LOCK")) how = 1;
            else { want(W_NO, "LOCK or NO REWIND is missing"); if (!maybe("REWIND")) error("REWIND is missing", tbuf); if (!how) how = 4; }
        }
        op1(O_con, how); filething(k); call(files[k].org >= INDEXED ? "cb_tclose" : "cb_close", 2, 0);
    } while (filenamed());
}

/* does another record have the same place, or do they not always have the same length? */
static int several(struct afile *f)
{
    int j;

    if (f->org == VARYING) return 1;
    for (j = f->first + 1; j <= f->last; j++) if (!item(j)->parent && item(j)->type < F_COND && !(item(j)->flags & INDEX)) return 1;
    return 0;
}

/* AT END or INVALID KEY, word, if it is here, and NOT AT END or NOT INVALID KEY; n: what the call said */
static void phrases(int word, int n, int phrase)
{
    int l;

    if (phrase) {
        if (word == W_END) { have(W_AT); want(W_END, "END is missing"); } else { next(); have(W_KEY); }
        l = newlabel();
        op1(O_ldl, n); op1(O_con, 1); op0(O_eq); jump(O_jf, l);
        statements();
        label(l);
    }
    if (notphrase(word, 0, 0)) {
        next(); have(W_AT); next(); have(W_KEY);
        l = newlabel();
        op1(O_ldl, n); jump(O_jt, l);
        statements();
        label(l);
    }
}

/* READ for file k, and what follows: AT END, or word = W_INVALID: INVALID KEY. f: what reads, with so many words, the first one is pushed
 * here: is there such a phrase? key: another one that must be */
void reads(char *f, int words, int k, struct opnd *to, int word, int key)
{
    int n, l, phrase = word == W_END ? tok == W_AT || tok == W_END : tok == W_INVALID;

    op1(O_con, phrase);
    if (words == 3) op1(O_con, key);
    filething(k);
    if (!phrase && !to && !notphrase(word, 0, 0)) { call(f, words, 0); return; }
    n = local(2);
    call(f, words, 1); op1(O_stl, n);
    if (to) {
        l = newlabel();
        op1(O_ldl, n); jump(O_jt, l);
        if (several(files + k)) { both(to); filething(k); call("cb_into", 3, 0); }
        else {
            struct opnd *from = itemopnd(files[k].first);

            if (to->type == F_ALPHA && NUMBER(from)) error("a number cannot be moved to a field of letters", 0);
            if (NUMBER(to) && from->type == F_ALPHA) error("letters cannot be moved to a number", 0);
            move(to, from);
        }
        label(l);
    }
    phrases(word, n, phrase);
}

#define LOCKING (L_SKIP | L_IGNORE | L_TIMES | L_WITH)
void readfile(void)
{
    int k, next1, key = 0, j;
    struct opnd *to = 0;

    next();
    k = realfile();
    next1 = have(W_NEXT); have(W_RECORD);
    nolocks(); lockphrases(k, LOCKING);
    if (have(W_INTO)) { to = receiver(); lockphrases(k, LOCKING); }
    if (files[k].org < INDEXED || !files[k].access || next1) {
        if (next1 && files[k].access == 1) error("READ NEXT needs ACCESS SEQUENTIAL or DYNAMIC", 0);
        if (tok == W_KEY || tok == W_INVALID) error(files[k].org < INDEXED ? "this file has no keys" : "a READ in order has no KEY and no INVALID KEY", 0);
        telllocks();
        reads(files[k].org < INDEXED ? "cb_read" : "cb_tnext", 2, k, to, W_END, 0);
    } else {
        if (have(W_KEY)) {
            have(W_IS);
            if (files[k].org == RELATIVE) error("only an indexed file has KEY here", 0);
            j = finditem();
            key = keywith(k, j, 0);
            if (key < 0) error("this is no key of the file", 0);
            lockphrases(k, LOCKING);
        }
        if (lockflags & L_SKIP) error("ADVANCING ON LOCK needs READ ... NEXT", 0);
        if (tok == W_AT || tok == W_END) error("AT END needs READ ... NEXT", 0);
        telllocks();
        reads("cb_tread", 3, k, to, W_INVALID, key);
    }
    have(W_END_READ);
}

/* a statement for a table, whose last argument says if INVALID KEY follows. That one was pushed by invalidfollows */
static void invalidfollows(void) { op1(O_con, tok == W_INVALID); }
static void tablecall(char *f, int words)
{
    int n, phrase = tok == W_INVALID;

    if (!phrase && !notphrase(W_INVALID, 0, 0)) { call(f, words, 0); return; }
    n = local(2);
    call(f, words, 1); op1(O_stl, n);
    phrases(W_INVALID, n, phrase);
}

void deletefile(void)
{
    int k;

    next();
    k = realfile(); have(W_RECORD);
    if (files[k].org < INDEXED) error("DELETE needs an indexed or a relative file", 0);
    if (!files[k].access && (tok == W_INVALID || notphrase(W_INVALID, 0, 0))) error("DELETE has no INVALID KEY with ACCESS SEQUENTIAL", 0);
    nolocks(); lockphrases(k, L_TIMES); telllocks();
    invalidfollows(); filething(k); tablecall("cb_tdelete", 2);
    have(W_END_DELETE);
}

/* =, >, NOT <, >=: 0, 1, 2; and <, <=: 3, 4 */
static int startrelation(void)
{
    int not, r;

    have(W_IS);
    not = have(W_NOT);
    if (have(W_EQUAL) || have('=')) { have(W_TO); r = 0; }
    else if (have(T_GE)) r = 2;
    else if (have(T_LE)) r = 4;
    else {
        r = 0;
        if (have(W_GREATER) || have('>')) r = 1; else if (have(W_LESS) || have('<')) r = 3; else error("the relation is missing", tbuf);
        have(W_THAN);
        if (tok == W_OR) { next(); if (!have(W_EQUAL)) want('=', "EQUAL is missing"); have(W_TO); r++; }
    }
    if (!not) return r;
    if (!r) error("NOT EQUAL cannot be here", 0);
    return 5 - r;
}

void startfile(void)
{
    int k, rel = 0, key = 0, j;
    struct afile *f;
    unsigned size = 0;

    next();
    k = realfile(); f = files + k;
    if (f->org < INDEXED) error("START needs an indexed or a relative file", 0);
    if (f->access == 1) error("START needs ACCESS SEQUENTIAL or DYNAMIC", 0);
    if (f->org == RELATIVE && !f->relkey) error("START needs the file's RELATIVE KEY", 0);
    if (f->org == INDEXED) for (j = nakeys; j; j--) if (akeys[j].file == k) size = akeys[j].size;      /* (at last RECORD KEY) */
    if (have(W_KEY)) {
        rel = startrelation();
        j = finditem();
        if (f->org == RELATIVE) { if (j != laterfind(f->relkey)) error("this is not the file's RELATIVE KEY", 0); }
        else {
            key = keywith(k, j, 1);
            if (key < 0) error("this is no key of the file, and no beginning of one", 0);
            size = item(j)->size;
        }
    }
    invalidfollows(); op1(O_con, size); op1(O_con, rel); op1(O_con, key); filething(k); tablecall("cb_tstart", 5);
    have(W_END_START);
}

/* FROM: the record gets it */
void movefrom(struct opnd *rec, struct opnd *from)
{
    if (rec->type == F_ALPHA && NUMBER(from) && from->kind != K_FIG) error("a number cannot be moved to a field of letters", 0);
    if (NUMBER(rec) && from->type == F_ALPHA) error("letters cannot be moved to a number", 0);
    move(rec, from);
}

/* WRITE, or again: REWRITE */
void writefile(int again)
{
    int k, f, how = 0, n, no, done;
    struct opnd *rec, *from = 0, *lines = 0;
    char s[256];

    next();
    if (tok != T_NAME) error("the name of a record is missing", tbuf);
    if (filenamed()) error("this must be a record, not a file", tbuf);
    k = finditem();
    f = filewith(k);
    if (!f || item(k)->parent || item(k)->type >= F_COND || k == files[f].counter) { fetch(item(k)->name, s); error("this is no record of a file", s); }
    if (files[f].flags & SORTFILE) error("a record for SORT is written with RELEASE", 0);
    if (again && files[f].org == LINES) error("a line cannot be written again: REWRITE needs records", 0);
    rec = itemopnd(k);
    if (have(W_FROM)) from = operand();
    nolocks();
    if (files[f].org >= INDEXED) lockphrases(f, L_TIMES | L_WITH);
    if (tok == W_INVALID && files[f].org < INDEXED) error("this file has no keys", 0);
    if (files[f].org >= INDEXED && (tok == W_BEFORE || tok == W_AFTER)) error("this file cannot be printed", 0);
    if (!again && (tok == W_BEFORE || tok == W_AFTER)) {
        how = tok == W_AFTER ? 1 : 2;
        next(); have(W_ADVANCING);
        if (files[f].org != LINES) {
            if (files[f].org == VARYING && (files[f].least < files[f].size && files[f].depending)) error("this file cannot be printed", 0);
            files[f].org = LINES;
        }
        fetch(pagename, s);
        if (is("PAGE") || (pagename && is(s))) next();
        else {
            lines = operand();
            if (!NUMBER(lines) || lines->scale > 0) error("the number of lines is missing", 0);
            if (!have(W_LINE)) maybe("LINES");
        }
    }
    if (from) movefrom(rec, from);
    if (files[f].org >= INDEXED) {
        if (rec->dyn) error("the records of a table have only one length", 0);
        telllocks();
        invalidfollows(); op1(O_con, rec->size); filething(f);
        tablecall(again ? "cb_trewrite" : "cb_twrite", 3);
        have(again ? W_END_REWRITE : W_END_WRITE);
        return;
    }
    if (rec->dyn) { sized(rec); op0(O_drop); } else op1(O_con, rec->size);
    if (again) { filething(f); callstatus("cb_rewrite", 2); have(W_END_REWRITE); return; }
    if (lines) loadint(lines); else op1(O_con, -1);
    op1(O_con, how); filething(f);
    callstatus("cb_write", 4);
    n = tok == W_AT || is("END-OF-PAGE") || is("EOP");
    if (n || notphrase(-1, "END-OF-PAGE", "EOP")) {
        if (how && !lines) error("END-OF-PAGE cannot be together with PAGE", 0);
        if (!files[f].linage) error("END-OF-PAGE needs LINAGE in the file's FD", 0);
        no = newlabel(); done = newlabel();
        filething(f); call("cb_eop", 1, 1); jump(O_jf, no);
        if (n) { have(W_AT); if (!maybe("END-OF-PAGE") && !maybe("EOP")) error("END-OF-PAGE is missing", tbuf); statements(); }
        jump(O_jmp, done);
        label(no);
        if (notphrase(-1, "END-OF-PAGE", "EOP")) { next(); have(W_AT); next(); statements(); }
        label(done);
    }
    have(W_END_WRITE);
}

/* ---- what the runtime gets. What it refers to is written first */
static struct opnd *lateritem(unsigned name, int number1)
{
    struct opnd *o;
    int k = laterfind(name);

    o = named(k);
    if (o->base) { char s[256]; fetch(name, s); error("this cannot be in LINKAGE SECTION", s); }
    if (number1 && (!NUMBER(o) || o->scale > 0)) { char s[256]; fetch(name, s); error("this must be a whole number", s); }
    return o;
}

static void field(struct opnd *o) { if (o) { dataaddress(storage, o->at); datablock(o->desc); } else { dataword(0); dataword(0); } }

void newfiles(void)
{
    memset((char *)files, 0, sizeof files);
    nfiles = nlater = 0; pagename = 0;
    uses[0] = uses[1] = uses[2] = uses[3] = 0;
    newtables();
}

int writefiles(void)
{
    static int k;
    int j, open1, write1, list;
    struct afile *f;
    struct opnd *status, *dep, *name, *v[4];
    unsigned text;
    char s[256];

    if (setjmp(again)) k++;
    else k = 1;
    for (; k <= nfiles; k++) {
        used = 0;
        f = files + k;
        errorline = f->line;
        if (!f->first) continue;
        status = dep = name = 0; text = 0; j = 0;
        if (f->status) {
            status = lateritem(f->status, 0);
            if (status->size != 2 || (status->type > F_ALNUM && status->type != F_DISP)) error("FILE STATUS needs a field of two characters", 0);
        }
        if (f->depending) describe(dep = lateritem(f->depending, 1));
        if (f->flags & STANDARD) ;
        else if (!f->isname) { j = fetch(f->assign, s); text = textdata(s, j); }
        else { name = lateritem(f->assign, 0); if (name->type > F_ANED) error("ASSIGN needs a text", 0); }
        for (j = 0; j < 4; j++) { v[j] = f->lines[j] >= 32768u ? lateritem(later[f->lines[j] - 32768u], 1) : 0; if (v[j]) describe(v[j]); }
        if (f->org >= INDEXED) {
            struct opnd *rel = 0;

            if (f->relkey) describe(rel = lateritem(f->relkey, 1));
            writetable(k, rel);
        }
        open1 = write1 = 0;
        if (f->linage) { open1 = extfunction("cb_lopen"); write1 = extfunction("cb_lwrite"); }
        begindata(f->thing);
        databyte(f->org); databyte(f->flags & (OPTIONAL | STANDARD));
        dataword(f->size); dataword(f->least);
        dataaddress(storage, f->at);
        if (name) { dataaddress(storage, name->at); dataword(name->size); }
        else if (text) { datablock(text); dataword(fetch(f->assign, s)); }
        else { dataword(0); dataword(0); }
        if (status) dataaddress(storage, status->at); else dataword(0);
        for (j = 0; j < 4; j++) dataword(f->use[j] ? f->use[j] : uses[j]);
        field(dep);
        if (f->linage) dataaddress(f->linage, 0); else if (f->table) dataaddress(f->table, 0); else dataword(0);
        for (j = 0; j < 7; j++) dataword(0);    /* f, next, and what else is at the end of struct file: 13 bytes */
        enddata();
        if (!f->linage) continue;
        begindata(f->linage);
        datafunction(open1); datafunction(write1);
        for (j = 0; j < 4; j++) { dataword(v[j] ? 0 : f->lines[j]); field(v[j]); }
        dataaddress(storage, item(f->counter)->at);
        for (j = 0; j < 6; j++) dataword(0);
        enddata();
    }
    errorline = 0;
    if (!nfiles) return 0;
    for (k = 1; k <= nfiles; k++) extfunction(files[k].org >= INDEXED ? "cb_tclose" : "cb_close");
    begindata(list = ++things);
    for (k = 1; k <= nfiles; k++) if (files[k].first && !(files[k].flags & SORTFILE)) { dataaddress(files[k].thing, 0); datafunction(extfunction(files[k].org >= INDEXED ? "cb_tclose" : "cb_close")); }
    dataword(0);
    enddata();
    return list;
}
