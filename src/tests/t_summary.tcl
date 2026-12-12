# riepilogo di fine livello: vittoria forzata, schermata LEVEL SUMMARY con contatori, PERFECT +1000, SPAZIO per proseguire
cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
proc wr {a v} { debug write memory [expr {$a}] $v }
proc tap {row mask {t 0.25}} { keymatrixdown $row $mask; after time $t [list keymatrixup $row $mask] }
set log [open "$R/summary_result.txt" w]
proc L {s} { global log; puts $log $s; flush $log }
proc noen {} { for {set i 0} {$i < 8} {incr i} { debug write memory [expr {0xCA00+8*$i}] 0 }; after time 0.1 noen }
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
after time 41 noen
after time 62 {
  L "score prima=[rd 0xC7BF],[rd 0xC7C0],[rd 0xC7C1]"
  wr 0xE3D0 2; wr 0xE383 0; wr 0xC8B8 12; wr 0xC8E9 3; wr 0xE3CD 2; wr 0xE3CE 1
  wr 0xC8B6 1; wr 0xC8BE 1
}
after time 70 { L "t60 win=[rd 0xC8B6]"; screenshot "$R/summary1.png" }
after time 74 { screenshot "$R/summary2.png"; L "score dopo=[rd 0xC7BF],[rd 0xC7C0],[rd 0xC7C1]"; tap 8 0x01 }
after time 80 { screenshot "$R/summary3.png"; L "fine"; close $log; exit }
