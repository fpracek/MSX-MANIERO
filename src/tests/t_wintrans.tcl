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
after time 62.30 { screenshot "$R/wn_00.png" }
after time 62.55 { screenshot "$R/wn_01.png" }
after time 62.80 { screenshot "$R/wn_02.png" }
after time 63.05 { screenshot "$R/wn_03.png" }
after time 63.30 { screenshot "$R/wn_04.png" }
after time 63.55 { screenshot "$R/wn_05.png" }
after time 63.80 { screenshot "$R/wn_06.png" }
after time 64.05 { screenshot "$R/wn_07.png" }
after time 64.30 { screenshot "$R/wn_08.png" }
after time 64.55 { screenshot "$R/wn_09.png" }
after time 64.80 { screenshot "$R/wn_10.png" }
after time 65.05 { screenshot "$R/wn_11.png" }
after time 65.30 { screenshot "$R/wn_12.png" }
after time 65.55 { screenshot "$R/wn_13.png" }
after time 65.80 { screenshot "$R/wn_14.png" }
after time 66.05 { screenshot "$R/wn_15.png" }
after time 66.30 { screenshot "$R/wn_16.png" }
after time 66.55 { screenshot "$R/wn_17.png" }
after time 66.80 { screenshot "$R/wn_18.png" }
after time 67.05 { screenshot "$R/wn_19.png" }
after time 67.30 { screenshot "$R/wn_20.png" }
after time 67.55 { screenshot "$R/wn_21.png" }
after time 67.80 { screenshot "$R/wn_22.png" }
after time 68.05 { screenshot "$R/wn_23.png" }
after time 68.30 { screenshot "$R/wn_24.png" }
after time 68.55 { screenshot "$R/wn_25.png" }
after time 68.80 { screenshot "$R/wn_26.png" }
after time 69.05 { screenshot "$R/wn_27.png" }
after time 69.30 { screenshot "$R/wn_28.png" }
after time 69.55 { screenshot "$R/wn_29.png" }
after time 69.80 { screenshot "$R/wn_30.png" }
after time 70.05 { screenshot "$R/wn_31.png" }
after time 70.30 { screenshot "$R/wn_32.png" }
after time 70.55 { screenshot "$R/wn_33.png" }
after time 70.80 { screenshot "$R/wn_34.png" }
after time 71.05 { screenshot "$R/wn_35.png" }
after time 71.30 { screenshot "$R/wn_36.png" }
after time 71.55 { screenshot "$R/wn_37.png" }
after time 71.80 { screenshot "$R/wn_38.png" }
after time 72.05 { screenshot "$R/wn_39.png" }
after time 73 { exit }
