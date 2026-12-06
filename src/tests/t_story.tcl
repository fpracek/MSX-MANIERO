# storia: introduzione + cartello del capitolo 1, poi finale (vittoria forzata a livello 4 con 4 pagine)
cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
proc wr {a v} { debug write memory [expr {$a}] $v }
proc tap {row mask {t 0.25}} { keymatrixdown $row $mask; after time $t [list keymatrixup $row $mask] }
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
after time 42 { screenshot "$R/story1.png" }
after time 44 { tap 8 0x01 }
after time 45.5 { screenshot "$R/story2.png" }
after time 48.5 { screenshot "$R/story3.png" }
after time 52 { screenshot "$R/story4.png"; exit }
