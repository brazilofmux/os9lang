*> Sequential files: what FILE STATUS says, records of one length and of several, READ INTO, REWRITE, EXTEND
identification division.
program-id. files.
environment division.
input-output section.
file-control.
    select stock assign to "stock.dat" file status is st of codes.
    select mixed assign to disk mixed-name status st in codes.
    select lines-in assign to "lines.txt" organization line sequential file status st.
    select none assign to "nosuch" status st.
    select optional perhaps assign to "nosuch" status st.
    select sized assign to "sized.dat" status st.
data division.
file section.
fd  stock block contains 10 records label records are standard data record is item-rec.
01  item-rec.
    05  item-no      pic 9(4).
    05  item-name    pic x(10).
    05  item-price   pic s9(5)v99 comp-3.
fd  mixed.
01  short-rec        pic x(5).
01  long-rec.
    05  filler       pic x(5).
    05  more         pic x(7).
fd  lines-in.
01  a-line           pic x(10).
01  a-number        pic 9(3).
fd  none.
01  none-rec         pic x.
fd  perhaps.
01  perhaps-rec      pic x(3).
fd  sized record is varying in size from 2 to 20 characters depending on n.
01  sized-rec        pic x(20).
working-storage section.
01  codes.
    05  st           pic xx.
        88  ok       value "00" "04" "05" "07".
01  mixed-name       pic x(30) value "mixed.dat".
01  n                pic 99.
01  k                pic 9(4) comp.
01  copy1.
    05  copy-no      pic 9(4).
    05  copy-name    pic x(10).
    05  copy-price   pic s9(5)v99 comp-3.
01  as-number        pic zz9.
01  field-of-20      pic x(20).
01  shown            pic -(5)9.99.
01  ending           pic x value "n".
    88  at-the-end   value "y".
procedure division.
main.
    perform stock-out. perform stock-in.
    perform mixed-lengths. perform by-lines. perform not-there. perform by-size.
    display "done".
    stop run.
stock-out.
    open output stock. display "open " st.
    perform varying k from 1 by 1 until k > 5
        move k to item-no
        move "item" to item-name
        compute item-price = k * -1.25
        write item-rec
    end-perform.
    write item-rec from "0006six". display "write " st.
    read stock. display "read of an output file " st.
    rewrite item-rec. display "rewrite of an output file " st.
    close stock. display "close " st.
    close stock. display "close again " st.
stock-in.
    open input stock.
    open input stock. display "open twice " st.
    write item-rec. display "write to an input file " st.
    perform 2 times
        read stock into copy1 at end display "end?" end-read
        move copy-price to shown display copy-no " " copy-name shown
    end-perform.
    move 0 to k.
    perform until at-the-end
        read stock next record at end set at-the-end to true
        not at end add 1 to k on size error display "size?" not on size error add 0 to k end-add end-read
    end-perform.
    display k " more, then " st.
    read stock at end display "past the end".
    display st.
    close stock with lock. open input stock. display "locked " st.
mixed-lengths.
    move "mixed.dat" to mixed-name.
    open output mixed. move "ABCDEFGHIJKL" to long-rec.
    write short-rec. write long-rec. write short-rec from "xy".
    close mixed. open extend mixed. write long-rec from "at the end now". close mixed.
    open i-o mixed. display "i-o " st.
    rewrite short-rec. display "nothing was read " st.
    read mixed. display "[" short-rec "] " st.
    read mixed. display "[" long-rec "] " st.
    rewrite short-rec from "1". display "it had another length " st.
    rewrite long-rec from "123456789012". display "rewrite " st.
    read mixed. display "[" short-rec "] " st.
    read mixed into field-of-20. display "[" field-of-20 "] " st.
    read mixed. display "end " st.
    close mixed.
    open input mixed. read mixed. read mixed into field-of-20. display "[" field-of-20 "]". close mixed.
by-lines.
    open output lines-in.
    write a-line from "first". write a-line from spaces. write a-line from "0123456789". write a-number from 77.
    close lines-in.
    open input lines-in. move "n" to ending.
    perform until at-the-end
        read lines-in at end move "y" to ending not at end display "[" a-line "] " st end-read
    end-perform.
    close lines-in reel. display "reel " st. close lines-in no rewind. display "no rewind " st.
not-there.
    open input none. display "input " st. open extend none. display "extend " st. open i-o none. display "i-o " st.
    read none. display "read " st. close none. display "close " st.
    open input perhaps. display "input " st.
    if ok display "that is no error".
    read perhaps at end display "at end " st. read perhaps. display st. close perhaps. display "close " st.
    open extend perhaps. display "extend " st. write perhaps-rec from "abc". close perhaps.
    open extend perhaps. display "extend " st. write perhaps-rec from "def". close perhaps.
    open input perhaps. read perhaps. read perhaps. display perhaps-rec. close perhaps.
    move spaces to mixed-name. open input mixed. display "no name " st.
by-size.
    open output sized. move "abcdefghijklmnopqrst" to sized-rec.
    perform varying n from 1 by 5 until n > 21 write sized-rec display n " " st end-perform.
    close sized. open input sized. move "n" to ending.
    perform until at-the-end
        move spaces to sized-rec
        read sized at end move "y" to ending not at end display n " [" sized-rec "]" end-read
    end-perform.
    close sized.
