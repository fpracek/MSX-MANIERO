cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
set log [open "$R/right_result.txt" w]
proc rd {a} { return [debug read memory $a] }
proc noen {} { for {set i 0} {$i < 8} {incr i} { debug write memory [expr {0xCA00+8*$i}] 0 }; after time 0.1 noen }
proc tap {row mask {t 0.25}} { keymatrixdown $row $mask; after time $t [list keymatrixup $row $mask] }
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
after time 46 { noen }
after time 50 { keymatrixdown 8 0x80 }
after time 75 { puts $log "cam=[expr {[rd 0xC8C0]+256*[rd 0xC8C1]}] cmax=[expr {[rd 0xC7F9]}] px=[expr {[rd 0xC8A0]+256*[rd 0xC8A1]}]"; close $log; screenshot "$R/right1.png"; exit }
