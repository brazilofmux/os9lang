/* The machine's codes: OP(name, bytes that follow). Those with P push D first; each comes right after the one without.
 * tools/build.sh makes ops.inc of this, for machine.asm. Jumps have a word: how far, from that word */
OP(LOC, 1)      OP(LOCP, 1)     /* the word at this offset from the frame */
OP(CON, 1)      OP(CONP, 1)     /* a constant of the function: where it is */
OP(NUMB, 2)     OP(NUMBP, 2)    /* this word */
OP(NILC, 0)     OP(NILCP, 0)
OP(LBOX, 1)     OP(LBOXP, 1)    /* what is in the box that is there */
OP(GLO, 1)      OP(GLOP, 1)     /* a global variable: its symbol is this constant */
OP(PUSH, 0)
OP(SETLOC, 1)                   /* these leave D */
OP(SETBOX, 1)
OP(SETGLO, 1)
OP(MKBOX, 0)
OP(DROP, 1)                     /* so many bytes from the stack, under D */
OP(JUMP, 2)
OP(LOOP, 2)                     /* back; Break is looked for */
OP(JNIL, 2)
OP(JTRUE, 2)
OP(JNPAIR, 2)
OP(JNEQ, 2)                     /* these jump if it is not so */
OP(JNLT, 2)     OP(JNGT, 2)     OP(JNLE, 2)     OP(JNGE, 2)     OP(JNNE, 2)
OP(ADDK, 2)                     /* 2 * the number is added */
OP(ADD, 0)      OP(SUB, 0)      OP(MUL, 0)      OP(DIV, 0)      OP(MOD, 0)
OP(CAR, 0)      OP(CDR, 0)      OP(CONS, 0)
OP(SETCAR, 0)   OP(SETCDR, 0)   /* the value is on the stack, D is the pair; D gets the value */
OP(ELT, 0)      OP(AREF, 0)     /* the sequence is on the stack, D says which element */
OP(SETELT, 0)   OP(SETAREF, 0)  /* before those two, the value */
OP(CALL, 2)                     /* the symbol, how many arguments; D is the last */
OP(CALL0, 1)
OP(CALLF, 1)                    /* the function is on the stack before its arguments */
OP(MKCLO, 1)                    /* D is the code; so many values on the stack go along */
OP(TCALL, 3)                    /* bytes of our own arguments, then as CALL: the new frame takes the place of ours. If that cannot be */
OP(TCALL0, 2)                   /* it is an ordinary call; a RET comes after it */
OP(TCALLF, 2)
OP(POP, 0)
OP(MARK, 3)                     /* its kind; how far to where to go on. D is what it is known by */
OP(UNMARK, 0)
OP(BIND, 1)                     /* a mark, too: D is the symbol's value until */
OP(UNBIND, 0)
OP(EXIT, 1)                     /* to the mark with the value on the stack, with D. 1: throw */
OP(GOON, 0)                     /* the end of what unwind-protect does: an exit, if one is on its way */
OP(RET, 1)                      /* so many bytes of arguments are dropped */
