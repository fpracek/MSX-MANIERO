# moneta bonus: ultima moneta-tile -> compare la moneta (banner) -> toccarla da' +100
cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
proc wr {a v} { debug write memory [expr {$a}] $v }
proc rd16 {a} { return [expr {[rd $a] + 256*[rd [expr {$a+1}]]}] }
proc tap {row mask {t 0.25}} { keymatrixdown $row $mask; after time $t [list keymatrixup $row $mask] }
set log [open "$R/bonus_result.txt" w]
proc L {s} { global log; puts $log $s; flush $log }
proc sc {} { return "[format %02X [rd 0xC7C1]][format %02X [rd 0xC7C0]][format %02X [rd 0xC7BF]]" }
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
proc noen {} { for {set i 0} {$i < 8} {incr i} { debug write memory [expr {0xCA00+8*$i}] 0 }; after time 0.1 noen }
after time 41 noen
after time 52 {
  L "inizio: left=[rd 0xE3D1] st=[rd 0xE3D0] col=[rd 0xE3D2] row=[rd 0xE3D3] cr=[rd 0xC7AE] score=[sc]"
  set found -1
  for {set i 0} {$i < 1536} {incr i} { if {[rd [expr {0xC000+$i}]] == 27} { set found $i; break } }
  set col [expr {$found % 128}]; set row [expr {$found / 128}]
  wr 0xE3D1 1
  wr 0xE3D3 [expr {[rd 0xC7AE]+9}]; wr 0xE3D2 8
  wr 0xC8A0 [expr {($col*16) & 255}]; wr 0xC8A1 [expr {($col*16) >> 8}]; wr 0xC8A5 [expr {$row*16}]
}
after time 53 { L "ultima moneta: left=[rd 0xE3D1] st=[rd 0xE3D0] bn=[rd 0xE3A8] swo12=[rd 0xCD30] score=[sc]"; screenshot "$R/bonus1.png" }
after time 54 {
  wr 0xE3D2 [expr {[rd16 0xC8A0]/16}]; wr 0xE3D3 [expr {[rd 0xC7AE] + [rd16 0xC8A5]/16}]
  L "bonus spostato sull'eroe: col=[rd 0xE3D2] row=[rd 0xE3D3]"
}
after time 54.1 { L "hero: x=[rd16 0xC8A0] y=[rd16 0xC8A5] st=[rd 0xE3D0] bx=[rd16 0xE3D4] by=[rd 0xE3D6]" }
after time 55 { L "dopo bonus: st=[rd 0xE3D0] swo12=[rd 0xCD30] score=[sc] items=[rd 0xE382]"; screenshot "$R/bonus2.png"; close $log; exit }
