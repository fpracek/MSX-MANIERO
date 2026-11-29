cartb E:/TEMP/Claude/SAMPRWORLD/repo/editor/editor_test.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/editor/tests
proc tap {row mask {d 0.25}} { keymatrixdown $row $mask; after time $d [list keymatrixup $row $mask] }
proc rd {a} { return [debug read memory [expr {$a}]] }
proc str {a n} { set s ""; for {set i 0} {$i<$n} {incr i} { set c [rd [expr {$a+$i}]]; if {$c == 0} break; append s [format %c $c] }; return $s }
after time 20 { tap 5 0x08 }
after time 22 { tap 5 0x04 }
set t 24
foreach {row mask} {4 0x01 4 0x02 4 0x04 4 0x08 4 0x10 4 0x20 4 0x40 4 0x80} { after time $t [list tap $row $mask]; set t [expr {$t+1.2}] }
after time 36 { set f [open "$R/keys_result.txt" w]; puts $f "[str 0xEB5E 17]"; close $f; exit }
