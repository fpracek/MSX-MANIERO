# leve e cancelli: leva (119) e cancelli (120) piazzati nella finestra e in BIG fuori finestra; toccando la leva i cancelli spariscono
cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
proc wr {a v} { debug write memory [expr {$a}] $v }
proc rd16 {a} { return [expr {[rd $a] + 256*[rd [expr {$a+1}]]}] }
proc tap {row mask {t 0.25}} { keymatrixdown $row $mask; after time $t [list keymatrixup $row $mask] }
set log [open "$R/lever_result.txt" w]
proc L {s} { global log; puts $log $s; flush $log }
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
proc noen {} { for {set i 0} {$i < 8} {incr i} { debug write memory [expr {0xCA00+8*$i}] 0 }; after time 0.1 noen }
after time 41 noen
after time 52 {
  set col [expr {[rd16 0xC8A0]/16}]; set row [expr {[rd16 0xC8A5]/16}]; set cr [rd 0xC7AE]
  set ::lc [expr {$col+3}]; set ::row $row; set ::cr $cr
  wr [expr {0xC000+$row*128+$::lc}] 119                       ;# leva
  wr [expr {0xC000+$row*128+$::lc+4}] 120 ;# cancello (finestra)
  wr [expr {0xC000+($row-1)*128+$::lc+4}] 120
  set ::bigrow [expr {$cr > 12 ? 2 : 28}]
  wr [expr {0xD800+$::bigrow*64+10}] 120 ;# cancello in BIG fuori dalla finestra
  L "prima: leva=[rd [expr {0xC000+$row*128+$::lc}]] gate=[rd [expr {0xC000+$row*128+$::lc+4}]] big=[rd [expr {0xD800+$::bigrow*64+10}]] cr=$cr row=$row"
  wr 0xC8A0 [expr {($::lc*16) & 255}]; wr 0xC8A1 [expr {($::lc*16) >> 8}]
}
after time 54 {
  set row $::row
  L "dopo: leva=[rd [expr {0xC000+$row*128+$::lc}]] gate=[rd [expr {0xC000+$row*128+$::lc+4}]] gate2=[rd [expr {0xC000+($row-1)*128+$::lc+4}]] big=[rd [expr {0xD800+$::bigrow*64+10}]]"
  screenshot "$R/lever1.png"; close $log; exit
}
