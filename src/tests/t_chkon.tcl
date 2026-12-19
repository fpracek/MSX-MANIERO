# checkpoint: toccato, T_CHKPT (32) diventa T_CHKON (53) e la ripartenza va li; morto si rinasce li. Esito in chkon.txt
set throttle off
cartb C:/Users/nicol/Documents/Progetti/asm/MSX-MANIERO/src/editor.rom -romtype Yamanooto
reset
set R C:/Users/nicol/Documents/Progetti/asm/MSX-MANIERO/src/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
proc wr {a v} { debug write memory [expr {$a}] $v }
proc rd16 {a} { return [expr {[rd $a] + 256*[rd [expr {$a+1}]]}] }
proc wr16 {a v} { wr $a [expr {$v & 255}]; wr [expr {$a+1}] [expr {($v >> 8) & 255}] }
proc tap {row mask {t 0.25}} { keymatrixdown $row $mask; after time $t [list keymatrixup $row $mask] }
set log [open "$R/chkon.txt" w]
proc L {s} { global log; puts $log $s; flush $log }
proc noen {} { for {set i 0} {$i < 8} {incr i} { wr [expr {0xCA00+8*$i}] 0 }; after time 0.1 noen }
proc cell {c r} { return [rd [expr {0xC000+$r*128+$c}]] }
proc st {m} { L "$m: hero=([rd16 0xC8A0],[rd16 0xC8A5]) dead=[rd 0xC8B1] ripartenza=([rd16 0xC8B2],[rd16 0xC8B4]) cella=[cell $::cc $::cr]" }
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
after time 46 { tap 7 0x80 }
foreach t {50 52 54 56 58 60 63 66 69 72 75 78} { after time $t { tap 8 0x01 0.1 } }
after time 84 noen
after time 86 {
  set ::throttle on
  set ::cr [expr {[rd16 0xC8A5] / 16}]
  set ::cc [expr {[rd16 0xC8A0] / 16 + 3}]
  while {[cell $::cc $::cr] != 0} { incr ::cc }
  wr [expr {0xC000+$::cr*128+$::cc}] 32
  st "1 stendardo messo in ($::cc,$::cr)"
}
after time 86.3 { wr16 0xC8A0 [expr {$::cc*16}]; wr 0xC8A8 0; wr 0xC8A9 0 }
after time 86.8 { st "2 toccato: cella = 53, ripartenza = cella"; screenshot "$::R/k_on.png" }
after time 87.0 { wr16 0xC8A0 [expr {($::cc+2)*16}] }
after time 87.5 { st "3 lontano: cella resta 53"; wr 0xC8B1 2 }
after time 90.5 { st "4 morto e rinato: eroe sul checkpoint"; screenshot "$::R/k_resp.png" }
after time 91 { close $log; exit }
