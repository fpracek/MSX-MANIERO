# IA estese dei nemici: SENTRY (allarme), FOLLOWER/LEADER, CLIMBER. Si guarda ENT (CA00, 8 byte) ed ENP (C690, 8 byte) per entita'.
cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor_test.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
proc wr {a v} { debug write memory [expr {$a}] $v }
proc rd16 {a} { return [expr {[rd $a] + 256*[rd [expr {$a+1}]]}] }
proc wr16 {a v} { wr $a [expr {$v & 255}]; wr [expr {$a+1}] [expr {($v >> 8) & 255}] }
proc cell {col row t} { wr [expr {0xC000 + $row*128 + $col}] $t }
set log [open "$R/ai_result.txt" w]
proc L {s} { global log; puts $log $s; flush $log }
proc ent {i} { set b [expr {0xCA00 + $i*8}]; set p [expr {0xC690 + $i*8}]; return "e$i t=[rd $b] x=[rd16 [expr {$b+1}]] y=[rd [expr {$b+3}]] dir=[rd [expr {$b+4}]] st=[rd [expr {$b+7}]] ai=[rd $p] det=[rd [expr {$p+4}]]" }
proc all {} { set s ""; for {set i 0} {$i < 6} {incr i} { append s [ent $i] " | " }; return $s }
proc rec {i col row ai spd rg hp det} { set b [expr {0xC600 + $i*8}]; wr $b $col; wr [expr {$b+1}] $row; wr [expr {$b+2}] $ai; wr [expr {$b+3}] $spd; wr [expr {$b+4}] $rg; wr [expr {$b+5}] $hp; wr [expr {$b+6}] $det; wr [expr {$b+7}] 0 }
after time 18 {
    for {set x 0} {$x < 110} {incr x} { cell $x 11 4 }
    cell 1 10 35
    foreach c {26 30 36 46 52 74} { cell $c 10 51 }
    for {set r 7} {$r <= 10} {incr r} { cell 78 $r 23 }
    for {set x 76} {$x <= 82} {incr x} { cell $x 6 4 }
    rec 0 26 10 4 1 0 1 8
    rec 1 30 10 0 1 0 1 6
    rec 2 36 10 1 1 0 1 6
    rec 3 46 10 7 1 0 1 6
    rec 4 52 10 6 1 0 1 2
    rec 5 74 10 5 1 0 1 6
    wr 0xC680 6
    keymatrixdown 5 0x02
    after time 0.2 { keymatrixup 5 0x02 }
}
after time 19.4 { L "avvio: [all]"; screenshot "$R/ai1.png" }
after time 23 { wr16 0xC8A0 360; wr16 0xC8A5 160; wr16 0xC8A8 0 }
after time 24 { L "sentinella con l'eroe vicino: [all] snd=[rd 0xE3B2] ai_r=[rd 0xE3CF]" }
after time 25 { wr16 0xC8A0 40; wr16 0xC8A5 160 }
after time 27 { L "follower/leader: [all]"; wr 0xCA20 0 }
after time 28 { L "capo morto, seguace diventa inseguitore (ai=2): [all]" }
foreach t {19.5 20 20.5 21 21.5 22 22.5 23 23.5 24 24.5 25 26 27 28 29 30 31 32 34} { after time $t [list apply {{t} { wr16 0xC8A0 40; wr16 0xC8A5 160; L "t=$t scalatore: [ent 5]" }} $t] }
after time 24 { screenshot "$R/ai2.png" }
after time 36 { close $log; exit }
