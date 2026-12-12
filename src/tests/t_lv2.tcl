cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
set log [open "$R/lv2_result.txt" w]
proc rd {a} { return [debug read memory $a] }
proc rd16 {a} { return [expr {[rd $a] + 256*[rd [expr {$a+1}]]}] }
proc tap {row mask {t 0.25}} { keymatrixdown $row $mask; after time $t [list keymatrixup $row $mask] }
after time 24 { debug write memory 0xCCB2 1; tap 7 0x80 }
after time 27 { tap 8 0x40 0.1 }
after time 40 { tap 7 0x80 }
after time 42.5 { tap 8 0x01 0.05 }
after time 44 { tap 8 0x01 0.05 }
for {set t 46} {$t < 80} {set t [expr {$t+2}]} { after time $t [list apply {{t} { puts $::log "t=$t sel=[rd 0xCCB1] x=[rd16 0xC8A0] y=[rd16 0xC8A5] vx=[rd16 0xC8A2] cam=[rd16 0xC8C0] cr=[rd 0xC7AE] dead=[rd 0xC8B1] ground=[rd 0xC8B3]"; flush $::log }} $t] }
after time 82 { screenshot "$R/lv2_end.png"; close $log; exit }
