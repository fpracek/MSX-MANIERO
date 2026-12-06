cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc tap {row mask {t 0.25}} { keymatrixdown $row $mask; after time $t [list keymatrixup $row $mask] }
after time 24 { tap 7 0x80 }
after time 28 { screenshot "$R/font1.png" }
after time 40 { tap 7 0x80 }
after time 46 { screenshot "$R/font2.png" }
after time 56 { screenshot "$R/font3.png"; exit }
