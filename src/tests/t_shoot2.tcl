# 5 monete = +1 munizione (max 5)
cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
proc wr {a v} { debug write memory [expr {$a}] $v }
proc rd16 {a} { return [expr {[rd $a] + 256*[rd [expr {$a+1}]]}] }
proc tap {row mask {t 0.25}} { keymatrixdown $row $mask; after time $t [list keymatrixup $row $mask] }
set log [open "$R/shoot2_result.txt" w]
proc L {s} { global log; puts $log $s; flush $log }
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
after time 52 {
  set found -1
  for {set i 0} {$i < 1536} {incr i} { if {[rd [expr {0xC000+$i}]] == 27} { set found $i; break } }
  set col [expr {$found % 128}]; set row [expr {$found / 128}]
  L "moneta col=$col row=$row; ammo=[rd 0xE3B0] coin=[rd 0xE3B1]"
  wr 0xE3B1 4
  wr 0xC8A0 [expr {($col*16) & 255}]; wr 0xC8A1 [expr {($col*16) >> 8}]; wr 0xC8A5 [expr {$row*16}]
}
after time 53 { L "dopo raccolta: ammo=[rd 0xE3B0] coin=[rd 0xE3B1] coins=[rd 0xC8B8]"; screenshot "$R/shoot_coin.png" }
after time 54 { close $log; exit }
