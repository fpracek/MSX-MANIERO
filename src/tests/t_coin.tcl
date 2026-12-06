cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc tap {row mask {t 0.25}} { keymatrixdown $row $mask; after time $t [list keymatrixup $row $mask] }
proc noen {} { for {set i 0} {$i < 8} {incr i} { debug write memory [expr {0xCA00+8*$i}] 0 }; after time 0.1 noen }
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
after time 42.5 { tap 8 0x01 0.05 }
after time 44 { tap 8 0x01 0.05 }
after time 46 { noen }
after time 50 { keymatrixdown 8 0x80 }
after time 52 { screenshot "$R/coin1.png"; set d [debug read_block {VDP palette} 0 32]; binary scan $d c* l; set o ""; foreach b $l { append o [format %02x [expr {$b & 255}]] " " }; set f [open "$R/pal_result.txt" w]; puts $f $o; close $f }
after time 54 { screenshot "$R/coin2.png" }
after time 58 { screenshot "$R/coin3.png"; keymatrixup 8 0x80; keymatrixdown 8 0x10 }
after time 64 { screenshot "$R/coin4.png" }
after time 66 { exit }
