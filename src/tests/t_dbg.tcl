cartb E:/TEMP/Claude/SAMPRWORLD/repo/dist/manor_dbg.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc tap {row mask {t 0.25}} { keymatrixdown $row $mask; after time $t [list keymatrixup $row $mask] }
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
after time 42.5 { tap 8 0x01 0.05 }
after time 44 { tap 8 0x01 0.05 }
after time 52 { keymatrixdown 8 0x01 }
after time 52.8 { screenshot "$R/dbg_a.png" }
after time 53 { keymatrixup 8 0x01 }
after time 53.8 { screenshot "$R/dbg_b.png" }
after time 55 { exit }
