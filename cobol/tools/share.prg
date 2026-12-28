* for sharetest.sh: xBase changes the same table, with its indexes
set exclusive off
set talk off
* (somebody may read it who does not share it)
use acc index acc, acc1
do while neterr()
   use acc index acc, acc1
enddo
did = 0
no = 0
bad = 0
i = 1
r = SEED
do while i <= STEPS
   r = mod(r * 211 + 1663, 7875)
   k = str(mod(r, MANY) + 1, 4)
   seek mod(r, MANY) + 1
   if found() .and. .not. deleted()
      if rlock()
         if deleted()
            no = no + 1
         else
         if a_check <> a_money + a_count
            bad = bad + 1
         endif
         replace a_count with a_count + 1, a_check with a_check + 1
         if mod(i, 4) = 0
            replace a_town with "TOWN" + str(mod(i, 7), 1)
         endif
         did = did + 1
         endif
         unlock
      else
         no = no + 1
      endif
   endif
   i = i + 1
enddo
use
? "did", did, 0, 0, 0, no, bad
quit
