/* What c1 writes for c2: O(name, what follows). Included more than once, each time with another O.
 * 0 nothing  1 a word  2 a variable, a word to add  3 the same and a word  4 a label  5 a word, a label
 * 6 a function, a word  7 a function  8 two words. The rest are not instructions; see c2.c.
 * rngv (from p7): rng of a value, not of an index: only the message differs. flt: this function uses floats or doubles. txt (from p7): how many bytes, and these: they are kept with the code,
 * and copied to the address on top, which goes */
O(con, 1) O(lal, 1) O(ldl, 1) O(ldlc, 1) O(stl, 1) O(stlc, 1)
O(lag, 2) O(ldg, 2) O(ldgc, 2) O(stg, 2) O(stgc, 2) O(lap, 7)
O(ldc, 0) O(ldu, 0) O(ldi, 0) O(sti, 0) O(stc, 0) O(tei, 0) O(tec, 0) O(sai, 0) O(sac, 0)
O(incl, 8) O(incg, 3) O(pinc, 1) O(incm, 1) O(pincc, 1) O(incmc, 1)
O(mov, 1) O(dup, 0) O(drop, 0) O(call, 6) O(calli, 1) O(ret, 0) O(retf, 0) O(retl, 0)
O(jmp, 4) O(jf, 4) O(jt, 4) O(caseq, 5)
O(adi, 1) O(adl, 1) O(adp, 2)
O(addp, 0) O(sub, 0) O(mul, 0) O(div, 0) O(divu, 0) O(mod, 0) O(modu, 0) O(and, 0) O(or, 0) O(xor, 0)
O(shl, 0) O(shr, 0) O(shru, 0)
O(eq, 0) O(ne, 0) O(lt, 0) O(le, 0) O(gt, 0) O(ge, 0) O(ltu, 0) O(leu, 0) O(gtu, 0) O(geu, 0)
O(neg, 0) O(com, 0) O(not, 0) O(lsl1, 0) O(sxt, 0) O(zxt, 0)
O(lld, 0) O(lsa, 0) O(lsti, 0) O(ltei, 0) O(ldup, 0) O(ladd, 0) O(lsub, 0) O(lmul, 0) O(ldiv, 0) O(ldivu, 0)
O(lmod, 0) O(lmodu, 0) O(land, 0) O(lor, 0) O(lxor, 0) O(lneg, 0) O(lcom, 0) O(lshl, 0) O(lshr, 0) O(lshru, 0)
O(lcmp, 0) O(lcmpu, 0) O(ltst, 0) O(i2l, 0) O(push, 0)
O(fadd, 0) O(fsub, 0) O(fmul, 0) O(fdiv, 0) O(fneg, 0) O(fcmp, 0) O(ftst, 0) O(l2f, 0) O(ul2f, 0) O(f2l, 0) O(f2ul, 0)
O(dld, 0) O(dsa, 0) O(dsti, 0) O(dtei, 0) O(ddup, 0) O(ddrop, 0) O(dneg, 0) O(dcmp, 0) O(dtst, 0) O(dst, 0) O(dres, 0)
O(dadd, 0) O(dsub, 0) O(dmul, 0) O(ddiv, 0) O(l2d, 0) O(ul2d, 0) O(d2l, 0) O(d2ul, 0) O(f2d, 0) O(d2f, 0)
O(chk, 0) O(rng, 8) O(addv, 0) O(subv, 0) O(mulv, 0) O(negv, 0) O(flt, 0) O(file, 9) O(line, 1) O(label, 4) O(proc, 9) O(endp, 1) O(data, 9) O(byte, 9) O(zero, 1) O(word, 2) O(wordp, 7) O(str, 9) O(bss, 9)
O(pub, 9) O(ext, 9) O(end, 0) O(txt, 9) O(rngv, 8)
