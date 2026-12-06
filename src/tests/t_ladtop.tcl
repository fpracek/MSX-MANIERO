# camminando su un pavimento che ha un buco con scala: l'eroe deve attraversarlo senza cadere; GIU' sulla scala lo fa scendere
cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor_test.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
proc wr {a v} { debug write memory [expr {$a}] $v }
proc rd16 {a} { return [expr {[rd $a] + 256*[rd [expr {$a+1}]]}] }
proc cell {col row t} { wr [expr {0xC000 + $row*128 + $col}] $t }
proc tap {row mask} { keymatrixdown $row $mask; after time 0.12 [list keymatrixup $row $mask] }
set f [open "$R/ladtop_result.txt" w]
proc L {s} { global f; puts $f $s; flush $f }
after time 18 {
    for {set x 0} {$x < 60} {incr x} { cell $x 10 4; cell $x 11 4 }
    cell 20 10 23; cell 20 11 23
    cell 1 9 35
    cell 21 9 4
}
after time 19.5 { tap 5 0x02 }          ;# T = prova
after time 40 { L "start x=[rd16 0xC8A0] y=[rd16 0xC8A5]"; keymatrixdown 8 0x80 }
foreach t {41 42} { after time $t [list apply {{t} { L "t=$t x=[rd16 0xC8A0] y=[rd16 0xC8A5] gnd=[rd 0xC8B3] climb=[rd 0xC8BA]" }} $t] }
after time 46 { L "stop x=[rd16 0xC8A0] y=[rd16 0xC8A5]"; keymatrixup 8 0x80; keymatrixdown 8 0x40 }
foreach t {46.3 46.6 47 47.5} { after time $t [list apply {{t} { L "giu t=$t x=[rd16 0xC8A0] y=[rd16 0xC8A5] climb=[rd 0xC8BA]" }} $t] }
after time 48 { keymatrixup 8 0x40; close $f; exit }
