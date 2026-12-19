# nemico stordito (enemy.asm): primo balzo = stordito ~2 s, innocuo al contatto, si risveglia; balzo nella grazia non conta, il secondo lo uccide. Esito in stun.txt
set throttle off
cartb C:/Users/nicol/Documents/Progetti/asm/MSX-MANIERO/src/editor.rom -romtype Yamanooto
reset
set R C:/Users/nicol/Documents/Progetti/asm/MSX-MANIERO/src/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
proc wr {a v} { debug write memory [expr {$a}] $v }
proc rd16 {a} { return [expr {[rd $a] + 256*[rd [expr {$a+1}]]}] }
proc wr16 {a v} { wr $a [expr {$v & 255}]; wr [expr {$a+1}] [expr {($v >> 8) & 255}] }
proc tap {row mask {t 0.25}} { keymatrixdown $row $mask; after time $t [list keymatrixup $row $mask] }
set log [open "$R/stun.txt" w]
proc L {s} { global log; puts $log $s; flush $log }
proc ens {} { set s ""; for {set i 0} {$i < 8} {incr i} { set a [expr {0xCA00+8*$i}]; if {[rd $a] != 0} { append s " e$i:t=[rd $a] x=[rd16 [expr {$a+1}]] y=[rd [expr {$a+3}]] b4=[rd [expr {$a+4}]] hp=[rd [expr {0xC690+8*$i+3}]]" } }; return $s }
proc st {m} { L "$m: hero=([rd16 0xC8A0],[rd16 0xC8A5]) vy=[format %04X [rd16 0xC8A8]] dead=[rd 0xC8B1] kills=[rd 0xC8E9] |[ens]" }
proc tgt {} { set e $::E; return [list [rd16 [expr {0xCA01+8*$e}]] [rd [expr {0xCA03+8*$e}]]] }
proc stomp {} { lassign [tgt] x y; wr16 0xC8A0 $x; wr16 0xC8A5 [expr {$y-12}]; wr 0xC8A8 0; wr 0xC8A9 2; wr 0xCAB0 0 }
proc touch {} { lassign [tgt] x y; wr16 0xC8A0 [expr {$x+4}]; wr16 0xC8A5 $y; wr 0xC8A8 0; wr 0xC8A9 0 }
proc away {} { lassign [tgt] x y; wr16 0xC8A0 [expr {$x-40}]; wr16 0xC8A5 $y; wr 0xC8A8 0; wr 0xC8A9 0 }
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }

after time 46 { tap 7 0x80 }
foreach t {50 52 54 56 58 60 63 66 69 72 75 78} { after time $t { tap 8 0x01 0.1 } }
after time 86 { set ::throttle on; st "0 inizio"; screenshot "$::R/s_start.png" }
after time 86.5 {
  # nemico vivo piu' vicino all'eroe
  set best 99999; set ::E -1
  for {set i 0} {$i < 8} {incr i} { set a [expr {0xCA00+8*$i}]; set t [rd $a]; if {$t == 1 || $t == 2} { set d [expr {abs([rd16 [expr {$a+1}]]-[rd16 0xC8A0])}]; if {$d < $best} { set best $d; set ::E $i } } }
  L "bersaglio e$::E"; stomp
}
after time 86.8 { st "1 dopo il primo balzo: b4 >= 2 (stordito), vivo"; screenshot "$::R/s_stun1.png" }
after time 87.1 { screenshot "$::R/s_stun2.png"; touch }
after time 87.4 { st "2 contatto laterale col nemico stordito: dead=0" }
after time 87.5 { away }
after time 88.2 { st "3 quasi sveglio (lampeggia)"; screenshot "$::R/s_wake.png" }
after time 89.2 { st "4 sveglio: b4 0/1, si muove di nuovo" }
after time 89.6 { st "4b si e' mosso?" }
after time 90 { stomp }
after time 90.2 { st "5 stordito di nuovo" ; stomp }
after time 90.4 { st "6 balzo durante la grazia: ancora vivo" ; away }
after time 91.5 { stomp }
after time 91.8 { st "7 secondo balzo dopo la grazia: ucciso (t=3 moneta, kills+1)" }
after time 92.5 { set ::E -1; for {set i 0} {$i < 8} {incr i} { set t [rd [expr {0xCA00+8*$i}]]; if {$t == 1 || $t == 2} { set ::E $i } }; L "altro nemico e$::E"; if {$::E >= 0} { touch } }
after time 92.8 { st "8 contatto con un nemico sveglio: dead > 0" }
after time 93.5 { close $log; exit }
