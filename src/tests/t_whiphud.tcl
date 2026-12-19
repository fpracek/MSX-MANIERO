# fascia bassa: con la frusta il disegno della frusta al posto delle caselle (hd_ammo), con la pistola le caselle. Esito in whiphud.txt, schermate w_*.png
set throttle off
cartb C:/Users/nicol/Documents/Progetti/asm/MSX-MANIERO/src/editor.rom -romtype Yamanooto
reset
set R C:/Users/nicol/Documents/Progetti/asm/MSX-MANIERO/src/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
proc wr {a v} { debug write memory [expr {$a}] $v }
proc rd16 {a} { return [expr {[rd $a] + 256*[rd [expr {$a+1}]]}] }
proc tap {row mask {t 0.25}} { keymatrixdown $row $mask; after time $t [list keymatrixup $row $mask] }
set log [open "$R/whiphud.txt" w]
proc L {s} { global log; puts $log $s; flush $log }
proc noen {} { for {set i 0} {$i < 8} {incr i} { wr [expr {0xCA00+8*$i}] 0 }; after time 0.1 noen }
proc st {m} { L "$m: has=[rd 0xE3B7] sel=[rd 0xE3B5] lbl=[format %04X [rd16 0xCE32]] ammo=[rd 0xE3B0]" }
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
after time 46 { tap 7 0x80 }
foreach t {50 52 54 56 58 60 63 66 69 72 75 78} { after time $t { tap 8 0x01 0.1 } }
after time 84 noen
after time 86 { set ::throttle on; st "1 frusta"; screenshot "$::R/w_1.png" }
after time 86.5 { wr 0xE3B7 1; tap 4 0x08 0.2 }
after time 87.5 { st "2 pistola"; screenshot "$::R/w_2.png" }
after time 88 { tap 4 0x08 0.2 }
after time 89 { st "3 di nuovo frusta"; screenshot "$::R/w_3.png" }
after time 89.5 { close $log; exit }
