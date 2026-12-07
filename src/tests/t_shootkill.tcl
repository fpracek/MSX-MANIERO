# nemici fuori finestra (tpark.asm): livello 1 della campagna, l'eroe corre e salta senza sparare; si registra ENT, parcheggio ed ENS
cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
proc rd16 {a} { return [expr {[rd $a] + 256*[rd [expr {$a+1}]]}] }
proc tap {row mask {t 0.25}} { keymatrixdown $row $mask; after time $t [list keymatrixup $row $mask] }
set log [open "$R/shootkill_result.txt" w]
proc L {s} { global log; puts $log $s; flush $log }
after time 24 { tap 7 0x80 }
after time 40 { tap 8 0x40 }
after time 41 { tap 8 0x20 }
after time 44 { tap 7 0x80 }
proc ens {} { set s ""; for {set i 0} {$i < 8} {incr i} { set a [expr {0xCA00+8*$i}]; if {[rd $a] != 0} { append s " e$i:t=[rd $a] x=[rd16 [expr {$a+1}]] y=[rd [expr {$a+3}]]" } }; return $s }
proc st {} { set s "ENS="; for {set i 0} {$i < [rd 0xC6FC]} {incr i} { append s [rd [expr {0xCE70+$i}]] }; return "$s PKN=[rd 0xCE80]" }
for {set t 52} {$t < 60} {set t [expr {$t+0.5}]} { after time $t [list apply {{t} { L "t=[format %.1f $t] hero=([rd16 0xC8A0],[rd16 0xC8A5]) cr=[rd 0xC7AE] [st][ens]" }} $t] }
after time 52.5 { }
after time 53.2 { set ex [rd16 0xCA01]; set ey [rd 0xCA03]; set hx [expr {$ex-48}]; debug write memory 0xC8A0 [expr {$hx & 255}]; debug write memory 0xC8A1 [expr {$hx >> 8}]; debug write memory 0xC8A5 $ey; debug write memory 0xC8A6 0; debug write memory 0xC8A8 0; debug write memory 0xC8A9 0 }
after time 53.6 { tap 4 0x04 0.2 }
after time 54.2 { tap 4 0x04 0.2 }
for {set t 200} {$t < 98} {set t [expr {$t+1.7}]} { after time $t { tap 8 0x01 0.3 } }
after time 101 { close $log; exit }
