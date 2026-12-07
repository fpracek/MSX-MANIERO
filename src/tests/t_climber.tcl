# scalatore (IA 5): pavimento riga 11, scala colonna 20 righe 7-10, piattaforma riga 6 colonne 17-24; il nemico parte sul pavimento a colonna 14
cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor_test.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
proc wr {a v} { debug write memory [expr {$a}] $v }
proc rd16 {a} { return [expr {[rd $a] + 256*[rd [expr {$a+1}]]}] }
proc wr16 {a v} { wr $a [expr {$v & 255}]; wr [expr {$a+1}] [expr {($v >> 8) & 255}] }
proc cell {col row t} { wr [expr {0xC000 + $row*128 + $col}] $t }
set log [open "$R/climber_result.txt" w]
proc L {s} { global log; puts $log $s; flush $log }
proc rec {i col row ai spd rg hp det} { set b [expr {0xC600 + $i*8}]; wr $b $col; wr [expr {$b+1}] $row; wr [expr {$b+2}] $ai; wr [expr {$b+3}] $spd; wr [expr {$b+4}] $rg; wr [expr {$b+5}] $hp; wr [expr {$b+6}] $det; wr [expr {$b+7}] 0 }
after time 18 {
    for {set x 0} {$x < 40} {incr x} { cell $x 11 4 }
    cell 1 10 35
    cell 14 10 51
    for {set r 6} {$r <= 10} {incr r} { cell 20 $r 23 }
    for {set x 17} {$x <= 24} {incr x} { if {$x != 20} { cell $x 6 4 } }
    rec 0 14 10 5 1 0 1 8
    wr 0xC680 1
    keymatrixdown 5 0x02
    after time 0.2 { keymatrixup 5 0x02 }
}
proc hold {} { wr16 0xC8A0 700; wr16 0xC8A5 160; wr16 0xC8A8 0; after time 0.2 hold }
after time 19.4 { hold }
for {set t 20} {$t < 100} {set t [expr {$t+0.5}]} { after time $t [list apply {{t} { L "t=$t x=[rd16 0xCA01] y=[rd 0xCA03] dir=[rd 0xCA04] st=[rd 0xCA07] c6=[rd 0xCA06]" }} $t] }
after time 101 { close $log; exit }
