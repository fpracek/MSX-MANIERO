cartb E:/TEMP/Claude/SAMPRWORLD/repo/editor/editor_test.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/editor/tests
proc tap {row mask {d 0.25}} { keymatrixdown $row $mask; after time $d [list keymatrixup $row $mask] }
after time 17 { screenshot "$R/flat_0.png" }
after time 18 { tap 5 0x02 }
after time 21 { screenshot "$R/flat_1.png" }
after time 23 { exit }
