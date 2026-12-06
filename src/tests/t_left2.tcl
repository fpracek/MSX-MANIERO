cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc tap {row mask {t 0.25}} { keymatrixdown $row $mask; after time $t [list keymatrixup $row $mask] }
set log [open "$R/left2_result.txt" w]
proc cam {} { return [expr {[debug read memory 0xC8F0]}] }
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
after time 50 { keymatrixdown 8 0x80 }
after time 62 { screenshot "$R/left6.png" }
after time 64 { keymatrixup 8 0x80; keymatrixdown 8 0x10 }
after time 78 { keymatrixup 8 0x10; screenshot "$R/left5.png" }
after time 80 { exit }
