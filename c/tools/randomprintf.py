#!/usr/bin/env python3
"""randomprintf.py SEED: a program with 110 random formats. What it prints here, compiled by clang, it must print on the CoCo"""
import random,sys
r=random.Random(int(sys.argv[1])); o=['#include <stdio.h>','#ifdef OS9','#define L "l"','#define H ""','#else','#define L ""','#define H "h"','#endif','int main(void)','{','    char s[200]; int n;']
for i in range(110):
    fl="".join(c for c in "-+ #0" if r.random()<.25); w=r.choice(["","","5","12","3","1","20"]); p=r.choice(["","","",".0",".3",".7",".1","."])
    t=r.choice("diuxXocsdxld")
    if t=="s": v='"%s"'%"".join(r.choice("abc d") for _ in range(r.randrange(9))); f="s"; m=""; fl=fl.replace("#","").replace("0","").replace("+","").replace(" ","")
    elif t=="c": v="'%s'"%r.choice("xyz"); f="c"; m=""; p=""; fl="-" if "-" in fl else ""
    else:
        f=r.choice("diuxXo") if t=="l" else t; lng=t=="l" or r.random()<.3; m='" L "' if lng else '" H "'
        if f in "di": v=r.choice([0,1,-1,r.randrange(-32768,32768),r.randrange(-99,99)]) if not lng else r.choice([0,-1,65536,-65536,r.randrange(-2**31+1,2**31),r.randrange(-99,99)])
        else: v=r.choice([0,1,r.randrange(65536)]) if not lng else r.choice([0,1,65536,r.randrange(2**32),r.randrange(99999)])
        v=f"{v}" if f in "di" and not lng else f"(int)({v})" if False else f"{v}"
        if f not in "di" and not lng: v=f"(unsigned){v}"
        if lng: v=f"(LONG)({v})"
        if f in "di": fl=fl.replace("#","")
        elif f=="u": fl=fl.replace("#","").replace("+","").replace(" ","")
        else: fl=fl.replace("+","").replace(" ","")
    star=w and r.random()<.2; ww="*" if star else w; a=f"{w}, " if star else ""
    o.append(f'    n = sprintf(s, "%{fl}{ww}{p}{m}{f}", {a}{v}); printf("%s|%d\\n", s, n);')
o[2]='#define L "l"\n#define LONG long'; o[5]='#define L ""\n#define LONG int'
print("\n".join(o+["    return 0;","}"]))
