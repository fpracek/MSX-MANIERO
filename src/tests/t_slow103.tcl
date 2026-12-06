# tile 103 = legno lento: velocita' sul pavimento di mattoni (tile 4) e su tile 103
cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor_test.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
proc rd16 {a} { return [expr {[rd $a] + 256*[rd [expr {$a+1}]]}] }
proc wr {a v} { debug write memory [expr {$a}] $v }
proc cell {col row t} { wr [expr {0xC000 + $row*128 + $col}] $t }
proc tap {row mask} { keymatrixdown $row $mask; after time 0.12 [list keymatrixup $row $mask] }
set f [open "$R/slow103_result.txt" w]
proc L {s} { global f; puts $f $s; flush $f }
after time 18 {
    for {set x 0} {$x < 21} {incr x} { cell $x 10 4; cell $x 11 4 }
    for {set x 21} {$x < 100} {incr x} { cell $x 10 103; cell $x 11 4 }
    cell 1 9 35
}
after time 19.5 { tap 5 0x02 }
after time 40 { keymatrixdown 8 0x80 }
after time 41 { set ::a [rd16 0xC8A0] }
after time 42 { L "mattoni: dx/s=[expr {[rd16 0xC8A0]-$::a}] x=[rd16 0xC8A0]" }
after time 45 { set ::b [rd16 0xC8A0] }
after time 46 { L "su 103: dx/s=[expr {[rd16 0xC8A0]-$::b}] x=[rd16 0xC8A0]"; keymatrixup 8 0x80; close $f; exit }
