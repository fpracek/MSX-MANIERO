cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc tap {row mask {t 0.25}} { keymatrixdown $row $mask; after time $t [list keymatrixup $row $mask] }
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
after time 52 { screenshot "$R/left1.png"; debug write memory 0xC8A0 8; debug write memory 0xC8A1 0 }
after time 54 { screenshot "$R/left2.png"; exit }
