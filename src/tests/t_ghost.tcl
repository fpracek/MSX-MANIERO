cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc tap {row mask {t 0.25}} { keymatrixdown $row $mask; after time $t [list keymatrixup $row $mask] }
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
after time 42.5 { tap 8 0x01 0.05 }
after time 44 { tap 8 0x01 0.05 }
after time 50 { keymatrixdown 8 0x80 }
set i 0
for {set t 52} {$t < 76} {set t [expr {$t+3}]} { after time $t [list screenshot "$R/gh_$i.png"]; incr i }
for {set t 50} {$t < 76} {set t [expr {$t+1.3}]} { after time $t { tap 8 0x01 0.3 } }
after time 78 { exit }
