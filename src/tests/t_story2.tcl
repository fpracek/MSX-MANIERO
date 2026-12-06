# finale: livello 4 della campagna, vittoria forzata con le 4 pagine del diario
cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
proc wr {a v} { debug write memory [expr {$a}] $v }
proc tap {row mask {t 0.25}} { keymatrixdown $row $mask; after time $t [list keymatrixup $row $mask] }
proc noen {} { for {set i 0} {$i < 8} {incr i} { debug write memory [expr {0xCA00+8*$i}] 0 }; after time 0.1 noen }
after time 24 { tap 7 0x80 }
after time 28 { tap 8 0x40 0.1 }
after time 29 { tap 8 0x40 0.1 }
after time 30 { tap 8 0x40 0.1 }
after time 40 { tap 7 0x80 }
after time 43 { screenshot "$R/story_c4.png" }
after time 45 { tap 8 0x01 }
after time 48 { noen }
after time 62 { wr 0xE3CC 0xF3; wr 0xC8B6 1; wr 0xC8BE 1 }
after time 64 { screenshot "$R/story_f64.png" }
after time 68 { screenshot "$R/story_f68.png"; tap 8 0x01 }
after time 72 { screenshot "$R/story_f72.png"; tap 7 0x80 }
after time 78 { screenshot "$R/story_f76.png" }
after time 82 { screenshot "$R/story_f80.png"; tap 8 0x01 }
after time 84 { screenshot "$R/story_f84.png"; exit }
