# riepilogo di fine livello: vittoria forzata, schermata LEVEL SUMMARY con contatori, PERFECT +1000, SPAZIO per proseguire
cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
proc wr {a v} { debug write memory [expr {$a}] $v }
proc tap {row mask {t 0.25}} { keymatrixdown $row $mask; after time $t [list keymatrixup $row $mask] }
set log [open "$R/fade_result.txt" w]
proc L {s} { global log; puts $log $s; flush $log }
proc noen {} { for {set i 0} {$i < 8} {incr i} { debug write memory [expr {0xCA00+8*$i}] 0 }; after time 0.1 noen }
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
after time 41 noen
after time 25.2 { screenshot "$R/fade_in0.png" }
after time 41.15 { screenshot "$R/fade_in1.png" }
after time 41.3 { screenshot "$R/fade_in2.png" }
after time 42 { screenshot "$R/fade_in3.png" }
after time 62 {
  L "score prima=[rd 0xC7BF],[rd 0xC7C0],[rd 0xC7C1]"
  wr 0xE3D0 2; wr 0xE383 0; wr 0xC8B8 12; wr 0xC8E9 3; wr 0xE3CD 2; wr 0xE3CE 1
  wr 0xC8B6 1; wr 0xC8BE 1
}
proc P {t} { set r [debug read_block {VDP palette} 22 2]; binary scan $r H* h; L "t=$t $h" }
for {set i 0} {$i < 40} {incr i} { after time [expr {40.0+$i*0.05}] [list P [expr {40.0+$i*0.05}]] }
for {set i 0} {$i < 30} {incr i} { after time [expr {62.0+$i*0.05}] [list P [expr {62.0+$i*0.05}]] }
after time 70 { close $log; exit }
