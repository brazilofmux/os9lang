/* SD, SORT, MERGE, RELEASE, RETURN. MERGE sorts, too: files that are in order already come out in the same way. See ../lib/sort.c */
#include "cob.h"

enum { INPUT = 1, OUTPUT };

static struct { unsigned at, desc; uchar down; } keys[30];
static int nkeys, length;

static void addkey(struct opnd *o, unsigned at, int down)
{
    if (nkeys == 30) error("there are too many keys", 0);
    if (o->dyn) error("this cannot be a key", 0);
    keys[nkeys].at = at; keys[nkeys].desc = describe(o); keys[nkeys++].down = down;
    length += o->size;                          /* (a number needs less, or as much and one) */
    if (NUMBER(o)) length++;
    if (length > 700) error("the keys are longer than 700 characters", 0);     /* (xBase's sort.c needs room for two of them at once) */
}

/* a key must not be in a table: up to item top */
static struct opnd *keyitem(int k, int top)
{
    int j;

    if (item(k)->type >= F_COND) error("this cannot be a key", 0);
    for (j = k; j && j != top; j = item(j)->parent) if (item(j)->occurs) error("a key cannot be in a table", 0);
    if (j != top) error("this key is not in the table", 0);
    return itemopnd(k);
}

static int down1;                       /* the first key is a DESCENDING one */
static int firstkey;

/* ON ASCENDING KEY a b DESCENDING KEY c ... of file f, or of table t */
static void keyphrases(int f, int t)
{
    int down, k, n;

    nkeys = length = 0;
    while (tok == W_ON || tok == W_ASCENDING || tok == W_DESCENDING) {
        have(W_ON);
        down = tok == W_DESCENDING;
        if (!down && tok != W_ASCENDING) error("ASCENDING or DESCENDING is missing", tbuf);
        next(); have(W_KEY); have(W_IS);
        for (n = 0; tok == T_NAME && !is("DUPLICATES") && !is("COLLATING") && !is("SEQUENCE"); n++) {
            k = finditem();
            if (f) {
                if (filewith(k) != f) error("a key must be in the record of the file that is sorted", 0);
                if (!nkeys) { firstkey = k; down1 = down; }
                addkey(keyitem(k, 0), item(k)->at - files[f].at, down);
            } else addkey(keyitem(k, t), item(k)->at - item(t)->at, down);
        }
        if (!n) { if (f) error("the name of a key is missing", tbuf); addkey(keyitem(t, t), 0, down); }
    }
    if (have(W_WITH) || is("DUPLICATES")) {
        if (!maybe("DUPLICATES")) error("DUPLICATES is missing", tbuf);
        have(W_IN); maybe("ORDER");
    }
}

/* pushes the table of COLLATING SEQUENCE, the keys and their number */
static void pushkeys(void)
{
    int k, t = order(), d;

    if (maybe("COLLATING") | maybe("SEQUENCE")) { maybe("SEQUENCE"); have(W_IS); t = ordernamed(); }
    if (!nkeys) error("the key is missing", 0);
    begindata(d = ++things);
    for (k = 0; k < nkeys; k++) { dataword(keys[k].at); datablock(keys[k].desc); databyte(keys[k].down); databyte(0); }
    enddata();
    if (t) opg(O_lag, t, 0); else op1(O_con, 0);
    opg(O_lag, d, 0);
    op1(O_con, nkeys);
}

static void sorttable(void)
{
    int t = finditem(), k;
    struct opnd *o;

    if (!item(t)->occurs) error("this is no table, and no file with an SD", 0);
    if (tok == '(') error("a table in another one cannot be sorted", 0);
    for (k = item(t)->parent; k; k = item(k)->parent) if (item(k)->occurs) error("a table in another one cannot be sorted", 0);
    keyphrases(0, t);
    if (!nkeys) for (k = 0; k < ntkeys; k++) if (tkeys[k].table == t) {
        int j = laterfind(tkeys[k].name);

        addkey(keyitem(j, t), item(j)->at - item(t)->at, tkeys[k].down);
    }
    pushkeys();
    intof(upto1(t));
    o = itemopnd(t);
    if (o->dyn) error("this table cannot be sorted", 0);
    op1(O_con, o->size); address(o);
    call("cb_stable", 6, 0);
}

static int sortfile(void)
{
    int k = thefile();

    if (!(files[k].flags & SORTFILE)) error("this file has no SD", 0);
    return k;
}

static int list[FILES], nlist;
static void filelist(int f)             /* USING, GIVING */
{
    int k, j;

    next();
    nlist = 0;
    do {
        k = thefile();
        if (files[k].flags & SORTFILE) error("a file with an SD cannot be here", 0);
        if (hasreport(k)) error("a file with a REPORT cannot be here", 0);
        if (files[k].access == 1) error("a file with ACCESS RANDOM cannot be here", 0);
        for (j = 0; j < nlist; j++) if (list[j] == k) error("this file is there twice", 0);
        list[nlist++] = k;
    } while (tok == T_NAME && filenamed());
    (void)f;
}

static void range(void)                 /* PROCEDURE IS a THRU b */
{
    int a, b;

    want(W_PROCEDURE, "PROCEDURE is missing"); have(W_IS);
    a = b = findpara();
    if (tok == W_THRU || tok == W_THROUGH) { next(); b = findpara(); }
    op1(O_con, b); op1(O_con, a); call("cb_perform", 2, 0);
}

#define TABLE(k) (files[k].org >= INDEXED)
static void openit(int k, int mode) { op1(O_con, mode); filething(k); call(TABLE(k) ? "cb_topen" : "cb_open", 2, 0); }
static void ifopen(int k, int l) { filething(k); call("cb_isopen", 1, 1); jump(O_jf, l); }
static void closeit(int k) { op1(O_con, 0); filething(k); call(TABLE(k) ? "cb_tclose" : "cb_close", 2, 0); }

void sorting(int merge)
{
    int f, k, l, end, again;

    next();
    if (tok != T_NAME) error("the name of a file is missing", tbuf);
    if (!merge && !filenamed()) { sorttable(); return; }
    f = sortfile();
    keyphrases(f, 0);
    pushkeys();
    filething(f); call("cb_sbegin", 4, 0);
    if (tok == W_USING) {
        filelist(f);
        if (merge && nlist < 2) error("MERGE needs two files at least", 0);
        for (k = 0; k < nlist; k++) {
            int g = list[k];

            if (files[g].size > files[f].size) error("the records of a file behind USING are longer than those that are sorted", 0);
            again = newlabel(); end = newlabel(); l = newlabel();
            openit(g, INPUT);
            ifopen(g, end);
            label(again);
            op1(O_con, 1); filething(g); call(TABLE(g) ? "cb_tnext" : "cb_read", 2, 1); jump(O_jt, l);
            filething(g); filething(f); call("cb_sfrom", 2, 0);
            jump(O_jmp, again);
            label(l);
            closeit(g);
            label(end);
        }
    } else if (merge) error("USING is missing", tbuf);
    else { want(W_INPUT, "USING or INPUT PROCEDURE is missing"); range(); }
    filething(f); call("cb_smid", 1, 0);
    if (tok == W_GIVING) {
        filelist(f);
        again = newlabel(); end = newlabel();
        for (k = 0; k < nlist; k++) {
            int g = list[k];

            if (files[g].size < files[f].least) error("the records of a file behind GIVING are shorter than those that are sorted", 0);
            if (files[g].org == INDEXED) {
                int j;

                for (j = 1; akeys[j].file != g; j++) ;
                if (down1 || item(firstkey)->at - files[f].at != akeys[j].at || item(firstkey)->size != akeys[j].size) error("the first key must be ASCENDING, and where the RECORD KEY of an indexed file is", 0);
            }
            if (TABLE(g) && files[g].access) { op1(O_con, 0); filething(g); call("cb_taccess", 2, 0); }
            openit(g, OUTPUT);
        }
        label(again);
        op1(O_con, 1); filething(f); call("cb_sreturn", 2, 1); jump(O_jt, end);
        for (k = 0; k < nlist; k++) {
            int g = list[k];

            l = newlabel();
            ifopen(g, l);
            if (TABLE(g)) {
                op1(O_con, 0);
                filething(g); filething(f); call("cb_sgive", 2, 1);
                filething(g); callstatus("cb_twrite", 3);
            } else {
                filething(g); filething(f); call("cb_sgive", 2, 1);
                op1(O_con, -1); op1(O_con, 0); filething(g); callstatus("cb_write", 4);
            }
            label(l);
        }
        jump(O_jmp, again);
        label(end);
        for (k = 0; k < nlist; k++) {
            int g = list[k];

            l = newlabel();
            ifopen(g, l);
            closeit(g);
            label(l);
            if (TABLE(g) && files[g].access) { op1(O_con, files[g].access); filething(g); call("cb_taccess", 2, 0); }
        }
    } else { want(W_OUTPUT, "GIVING or OUTPUT PROCEDURE is missing"); range(); }
    filething(f); call("cb_send", 1, 0);
}

void release(void)
{
    int k, f;
    struct opnd *rec;

    next();
    if (tok != T_NAME) error("the name of a record is missing", tbuf);
    if (filenamed()) error("this must be a record, not a file", tbuf);
    k = finditem();
    f = filewith(k);
    if (!f || item(k)->parent || item(k)->type >= F_COND || !(files[f].flags & SORTFILE)) error("this is no record of a file with an SD", 0);
    rec = itemopnd(k);
    if (have(W_FROM)) movefrom(rec, operand());
    if (rec->dyn) { sized(rec); op0(O_drop); } else op1(O_con, rec->size);
    filething(f); call("cb_srelease", 2, 0);
}

void returns(void)
{
    int k;
    struct opnd *to = 0;

    next();
    k = sortfile(); have(W_RECORD);
    if (have(W_INTO)) to = receiver();
    if (tok != W_AT && tok != W_END) error("AT END is missing", tbuf);
    reads("cb_sreturn", 2, k, to, W_END, 0);
    have(W_END_RETURN);
}
