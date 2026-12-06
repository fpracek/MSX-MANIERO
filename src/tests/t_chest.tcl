# forzieri con contenuti: coppia M24/M25 (casuale), tesoro, vita, esca; tasto azione N
cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
proc wr {a v} { debug write memory [expr {$a}] $v }
proc rd16 {a} { return [expr {[rd $a] + 256*[rd [expr {$a+1}]]}] }
proc tap {row mask {t 0.25}} { keymatrixdown $row $mask; after time $t [list keymatrixup $row $mask] }
set log [open "$R/chest_result.txt" w]
proc L {s} { global log; puts $log $s; flush $log }
proc str {a} { set o ""; for {set i 0} {$i<32} {incr i} { set c [rd [expr {$a+$i}]]; append o [format %c $c] }; return $o }
proc st {tag} { L "[str [rd16 0xE3AA]]"; L "$tag: ammo=[rd 0xE3B0] life=[rd 0xC7C8] score=[rd 0xC7BF],[rd 0xC7C0],[rd 0xC7C1] sc2=[rd 0xC7C2],[rd 0xC7C3] hi=[rd 0xC7C4],[rd 0xC7C5],[rd 0xC7C6] dead=[rd 0xC8B1] it=[rd 0xE382] bn=[rd 0xE3A8] x=[rd16 0xC8A0]" }
proc tile {c} { return [rd [expr {0xC000+$::row*128+$c}]] }
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
proc noen {} { for {set i 0} {$i < 8} {incr i} { debug write memory [expr {0xCA00+8*$i}] 0 }; after time 0.1 noen }
after time 41 noen
after time 52 {
  set ::col [expr {[rd16 0xC8A0]/16}]; set ::row [expr {[rd16 0xC8A5]/16}]
  set c $::col
  # coppia casuale a c+2,c+3 ; tesoro c+6 ; vita c+9 ; esca c+12 (sulla riga dell'eroe; sopra c'e' vuoto)
  wr [expr {0xC000+$::row*128+$c+2}] 71; wr [expr {0xC000+$::row*128+$c+3}] 72
  wr [expr {0xC000+$::row*128+$c+6}] 125
  wr [expr {0xC000+$::row*128+$c+9}] 124
  wr [expr {0xC000+$::row*128+$c+12}] 126
  wr 0xE3B0 0                                           ;# munizioni a 0: la casuale deve favorirle
  wr 0xC7C8 2
  st "inizio (col=$c row=$::row)"
  wr 0xC8A0 [expr {(($c+1)*16) & 255}]                  ;# davanti alla coppia
}
after time 53 { tap 4 0x08 0.2 }
after time 54 { st "dopo coppia"; L "tile: [tile [expr {$::col+2}]] [tile [expr {$::col+3}]]" }
after time 55 { wr 0xC8A0 [expr {(($::col+5)*16) & 255}] }
after time 56 { tap 4 0x08 0.2 }
after time 57 { st "dopo tesoro"; L "tile: [tile [expr {$::col+6}]]" }
after time 58 { wr 0xC8A0 [expr {(($::col+8)*16) & 255}] }
after time 59 { tap 4 0x08 0.2 }
after time 60 { st "dopo vita"; L "tile: [tile [expr {$::col+9}]]"; screenshot "$R/chest1.png" }
after time 61 { wr 0xC8A0 [expr {(($::col+11)*16) & 255}] }
after time 62 { tap 4 0x08 0.2 }
after time 63 { st "dopo esca"; L "tile: [tile [expr {$::col+12}]]"; close $log; exit }
