# animazione sulla scala (cl_fr in swengine.asm): con SU / GIU il frame dell eroe 1 (SWO+36) segue il ciclo 52, 87, 53, 87 ogni 4 px. Esito in climb.txt, schermate c_*.png
set throttle off
cartb C:/Users/nicol/Documents/Progetti/asm/MSX-MANIERO/src/editor.rom -romtype Yamanooto
reset
set R C:/Users/nicol/Documents/Progetti/asm/MSX-MANIERO/src/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
proc wr {a v} { debug write memory [expr {$a}] $v }
proc rd16 {a} { return [expr {[rd $a] + 256*[rd [expr {$a+1}]]}] }
proc wr16 {a v} { wr $a [expr {$v & 255}]; wr [expr {$a+1}] [expr {($v >> 8) & 255}] }
proc tap {row mask {t 0.25}} { keymatrixdown $row $mask; after time $t [list keymatrixup $row $mask] }
set log [open "$R/climb.txt" w]
proc L {s} { global log; puts $log $s; flush $log }
proc cell {c r} { return [rd [expr {0xC000+$r*128+$c}]] }
proc noen {} { for {set i 0} {$i < 8} {incr i} { wr [expr {0xCA00+8*$i}] 0 }; after time 0.1 noen }
proc st {m} { L "$m: y=[rd16 0xC8A5] climb=[rd 0xC8BA] frame=[rd [expr {0xCD00+36}]]" }
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
after time 46 { tap 7 0x80 }
foreach t {50 52 54 56 58 60 63 66 69 72 75 78} { after time $t { tap 8 0x01 0.1 } }
after time 84 noen
after time 86 {
  set ::throttle on
  # scala: tile 23 con altre due celle di scala sotto, vicina all'eroe
  set best 9999
  for {set r 1} {$r < 9} {incr r} { for {set c 0} {$c < 128} {incr c} {
    if {[cell $c $r] == 23 && [cell $c [expr {$r+1}]] == 23 && [cell $c [expr {$r+2}]] == 23} {
      set d [expr {abs($c*16 - [rd16 0xC8A0])}]; if {$d < $best} { set best $d; set ::lc $c; set ::lr $r } } } }
  L "scala in ($::lc,$::lr)"
  wr16 0xC8A0 [expr {$::lc*16}]; wr16 0xC8A5 [expr {($::lr+1)*16}]; wr 0xC8A8 0; wr 0xC8A9 0
  keymatrixdown 8 0x20
}
for {set i 0} {$i < 16} {incr i} { after time [expr {86.3 + $i*0.067}] [list st "su $i"] }
after time 86.45 { screenshot "$::R/c_1.png" }
after time 86.52 { screenshot "$::R/c_2.png" }
after time 86.6 { screenshot "$::R/c_3.png" }
after time 87.4 { keymatrixup 8 0x20; keymatrixdown 8 0x40 }
for {set i 0} {$i < 10} {incr i} { after time [expr {87.5 + $i*0.067}] [list st "giu' $i"] }
after time 88.3 { keymatrixup 8 0x40; close $log; exit }
