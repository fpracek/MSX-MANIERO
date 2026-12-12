# terreni lenti: velocita' orizzontale sul pavimento del livello 1 (tile sotto i piedi, p_vlim, spazio percorso in 1 s tenendo DESTRA)
cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
proc wr {a v} { debug write memory [expr {$a}] $v }
proc rd16 {a} { return [expr {[rd $a] + 256*[rd [expr {$a+1}]]}] }
proc tap {row mask {t 0.25}} { keymatrixdown $row $mask; after time $t [list keymatrixup $row $mask] }
set log [open "$R/slow_result.txt" w]
proc L {s} { global log; puts $log $s; flush $log }
proc below {} { set col [expr {[rd16 0xC8A0]/16}]; set row [expr {([rd16 0xC8A5]+16)/16}]; return [rd [expr {0xC000+$row*128+$col}]] }
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
proc noen {} { for {set i 0} {$i < 8} {incr i} { debug write memory [expr {0xCA00+8*$i}] 0 }; after time 0.1 noen }
after time 41 noen
after time 52 { L "fermo: x=[rd16 0xC8A0] tile_sotto=[below] ground=[rd 0xC8A7] vlim=[format %04X [rd16 0xE3DA]]"; set ::x0 [rd16 0xC8A0]; keymatrixdown 8 0x80 }
after time 53 { L "1s a destra: x=[rd16 0xC8A0] dx=[expr {[rd16 0xC8A0]-$::x0}] tile_sotto=[below] vlim=[format %04X [rd16 0xE3DA]]"; keymatrixup 8 0x80; close $log; exit }
