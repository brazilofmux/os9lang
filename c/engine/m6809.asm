* What crun has besides for a 6809, in the direct page after ATERR. engine/to9.py knows the names W9 to J
        org     ATERR+2
W9      rmb     2               what is W on a 6309
T9      rmb     2               scratch, for a moment
T8      rmb     2
P9      rmb     4
J       rmb     5               jmp [TAB+instruction]: NEXT puts it there
LPART   rmb     1               which page of crunlib is wanted
LDED    rmb     3               which are there
LIBV9   equ     $0901           what each of them begins with: a 6309's crunlib will not do
LPAGES  equ     3
        ifne    W9-$CF
        error   ../../pascal/lib/rt/ops.asm has another W9
        endc
        ifgt    .-NVEC
        error   the direct page is full
        endc
