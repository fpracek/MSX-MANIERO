# proprieta' dei nemici: finestra (INVIO), tabella EPT, salvataggio/caricamento e comportamento "dormiglione"
cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor_test.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
proc wr {a v} { debug write memory $a $v }
proc rd16 {a} { return [expr {[rd $a] + 256*[rd [expr {$a+1}]]}] }
proc cell {col row t} { wr [expr {0xC000 + $row*128 + $col}] $t }
proc tap {row mask} { keymatrixdown $row $mask; after time 0.12 [list keymatrixup $row $mask] }
set f [open "$R/props.txt" w]
proc L {s} { global f; puts $f $s; flush $f }
proc ept {} { set s ""; for {set i 0} {$i < 8} {incr i} { append s [rd [expr {0xC600+$i}]] " " }; return "n=[rd 0xC680] rec0=$s" }
after time 18 {
    for {set x 0} {$x < 40} {incr x} { cell $x 10 1; cell $x 11 2 }
    cell 1 9 35; cell 10 9 51      ;# partenza + goblin (T_GOBLIN)
    wr 0xC800 10; wr 0xC801 9      ;# cursore sul goblin
    wr 0xC814 1; wr 0xC815 1
}
after time 19.5 { tap 7 0x80 }                           ;# INVIO: finestra
after time 20.5 { for {set i 0} {$i < 7} {incr i} { after time [expr {$i*0.3}] { tap 8 0x80 } } }
after time 24 { screenshot "$R/props_ai7.png"; L "ept: [ept]"; tap 8 0x80 }
after time 26 { screenshot "$R/props_ai7b.png"; L "ept: [ept]"; close $f; exit }
