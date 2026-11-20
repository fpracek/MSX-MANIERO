cartb E:/TEMP/Claude/SAMPRWORLD/repo/editor/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/editor/tests
proc tap {row mask} { keymatrixdown $row $mask; after time 0.25 [list keymatrixup $row $mask] }
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
after time 52 { screenshot $R/r23.png }
after time 53 { exit }
