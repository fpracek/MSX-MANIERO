# piattaforme mobili: una H piazzata in PLT sopra l'eroe; l'eroe cade, atterra, viene trasportato; saltando ne scende
cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
proc wr {a v} { debug write memory [expr {$a}] $v }
proc rd16 {a} { return [expr {[rd $a] + 256*[rd [expr {$a+1}]]}] }
proc tap {row mask {t 0.25}} { keymatrixdown $row $mask; after time $t [list keymatrixup $row $mask] }
set log [open "$R/plat_result.txt" w]
proc L {s} { global log; puts $log $s; flush $log }
proc st {tag} { L "$tag: x=[rd16 0xC8A0] y=[rd16 0xC8A5] vy=[rd16 0xC8A8] gnd=[rd 0xC8AC] dead=[rd 0xC8B1] on=[rd 0xE3EC] ph=[rd 0xE3E2] t=[rd 0xE3EE] swo13=[rd 0xCD34] swo14=[rd 0xCD38] cr=[rd 0xC7AE]" }
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
proc noen {} { for {set i 0} {$i < 8} {incr i} { debug write memory [expr {0xCA00+8*$i}] 0 }; after time 0.1 noen }
after time 41 noen
after time 52 {
  set px [rd16 0xC8A0]; set py [rd16 0xC8A5]; set cr [rd 0xC7AE]
  st "inizio"
  set x0 [expr {$px & 0xFFF0}]
  set y0 [expr {$cr*16 + $py + 16 - 16}]
  wr 0xE3DC 1; wr 0xE3DD 0
  wr 0xE3DE [expr {$x0 & 255}]; wr 0xE3DF [expr {$x0 >> 8}]
  wr 0xE3E0 [expr {$y0 & 255}]; wr 0xE3E1 [expr {$y0 >> 8}]
  wr 0xE3E2 0; wr 0xE3E3 40; wr 0xE3EE 0
  L "piattaforma x0=$x0 y0=$y0 (cima in finestra y=[expr {$y0-$cr*16}])"
}
after time 53 { st "dal basso (deve restare a terra)" }
after time 54 {
  wr 0xC8A5 [expr {[rd 0xC8A5]-40}]
  wr 0xC8A8 0; wr 0xC8A9 0
}
after time 55 { st "caduto" }
after time 56 { st "ferma sopra"; wr 0xE3DD 30; wr 0xE3E3 100; wr 0xE3E2 0 }
after time 56.4 { st "trasportato +0.4s" }
after time 56.8 { st "trasportato +0.8s" }
after time 57.2 { st "trasportato +1.2s"; screenshot "$R/plat1.png" }
after time 59 { tap 8 0x01 0.1 }
after time 59.15 { st "in volo" }
after time 62 { st "dopo il salto"; close $log; exit }
