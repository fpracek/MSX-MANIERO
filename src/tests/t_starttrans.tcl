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
after time 44.00 { screenshot "$R/st_00.png" }
after time 44.25 { screenshot "$R/st_01.png" }
after time 44.50 { screenshot "$R/st_02.png" }
after time 44.75 { screenshot "$R/st_03.png" }
after time 45.00 { screenshot "$R/st_04.png" }
after time 45.25 { screenshot "$R/st_05.png" }
after time 45.50 { screenshot "$R/st_06.png" }
after time 45.75 { screenshot "$R/st_07.png" }
after time 46.00 { screenshot "$R/st_08.png" }
after time 46.25 { screenshot "$R/st_09.png" }
after time 46.50 { screenshot "$R/st_10.png" }
after time 46.75 { screenshot "$R/st_11.png" }
after time 47.00 { screenshot "$R/st_12.png" }
after time 47.25 { screenshot "$R/st_13.png" }
after time 47.50 { screenshot "$R/st_14.png" }
after time 47.75 { screenshot "$R/st_15.png" }
after time 48.00 { screenshot "$R/st_16.png" }
after time 48.25 { screenshot "$R/st_17.png" }
after time 48.50 { screenshot "$R/st_18.png" }
after time 48.75 { screenshot "$R/st_19.png" }
after time 49.00 { screenshot "$R/st_20.png" }
after time 49.25 { screenshot "$R/st_21.png" }
after time 49.50 { screenshot "$R/st_22.png" }
after time 49.75 { screenshot "$R/st_23.png" }
after time 50.00 { screenshot "$R/st_24.png" }
after time 50.25 { screenshot "$R/st_25.png" }
after time 50.50 { screenshot "$R/st_26.png" }
after time 50.75 { screenshot "$R/st_27.png" }
after time 51.00 { screenshot "$R/st_28.png" }
after time 51.25 { screenshot "$R/st_29.png" }
after time 51.50 { screenshot "$R/st_30.png" }
after time 51.75 { screenshot "$R/st_31.png" }
after time 52.00 { screenshot "$R/st_32.png" }
after time 52.25 { screenshot "$R/st_33.png" }
after time 52.50 { screenshot "$R/st_34.png" }
after time 52.75 { screenshot "$R/st_35.png" }
after time 53.00 { screenshot "$R/st_36.png" }
after time 53.25 { screenshot "$R/st_37.png" }
after time 53.50 { screenshot "$R/st_38.png" }
after time 53.75 { screenshot "$R/st_39.png" }
after time 54.00 { screenshot "$R/st_40.png" }
after time 54.25 { screenshot "$R/st_41.png" }
after time 54.50 { screenshot "$R/st_42.png" }
after time 54.75 { screenshot "$R/st_43.png" }
after time 55.00 { screenshot "$R/st_44.png" }
after time 55.25 { screenshot "$R/st_45.png" }
after time 55.50 { screenshot "$R/st_46.png" }
after time 55.75 { screenshot "$R/st_47.png" }
after time 56.00 { screenshot "$R/st_48.png" }
after time 56.25 { screenshot "$R/st_49.png" }
after time 56.50 { screenshot "$R/st_50.png" }
after time 56.75 { screenshot "$R/st_51.png" }
after time 57.00 { screenshot "$R/st_52.png" }
after time 57.25 { screenshot "$R/st_53.png" }
after time 57.50 { screenshot "$R/st_54.png" }
after time 57.75 { screenshot "$R/st_55.png" }
after time 58.00 { screenshot "$R/st_56.png" }
after time 58.25 { screenshot "$R/st_57.png" }
after time 58.50 { screenshot "$R/st_58.png" }
after time 58.75 { screenshot "$R/st_59.png" }
after time 59.00 { screenshot "$R/st_60.png" }
after time 59.25 { screenshot "$R/st_61.png" }
after time 59.50 { screenshot "$R/st_62.png" }
after time 59.75 { screenshot "$R/st_63.png" }
after time 60.00 { screenshot "$R/st_64.png" }
after time 60.25 { screenshot "$R/st_65.png" }
after time 60.50 { screenshot "$R/st_66.png" }
after time 60.75 { screenshot "$R/st_67.png" }
after time 61.00 { screenshot "$R/st_68.png" }
after time 61.25 { screenshot "$R/st_69.png" }
after time 61.50 { screenshot "$R/st_70.png" }
after time 61.75 { screenshot "$R/st_71.png" }
after time 63 { exit }
