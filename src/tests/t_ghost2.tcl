cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc tap {row mask {t 0.25}} { keymatrixdown $row $mask; after time $t [list keymatrixup $row $mask] }
proc rd {a} { return [debug read memory $a] }
proc rd16 {a} { return [expr {[rd $a] + 256*[rd [expr {$a+1}]]}] }
set f [open "$R/ghost2_result.txt" w]
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
after time 42.5 { tap 8 0x01 0.05 }
after time 44 { tap 8 0x01 0.05 }
after time 50 { keymatrixdown 8 0x80 }
for {set t 50} {$t < 110} {set t [expr {$t+1.3}]} { after time $t { tap 8 0x01 0.3 } }
set i 0
for {set t 52} {$t < 110} {set t [expr {$t+1.5}]} { after time $t [list apply {{i} { global R f; screenshot "$R/g2_$i.png"; puts $f "$i x=[rd16 0xC8A0] y=[rd16 0xC8A5] cr=[rd 0xC7AE]"; flush $f }} $i]; incr i }
after time 112 { exit }
