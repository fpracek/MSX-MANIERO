cartb E:/TEMP/Claude/SAMPRWORLD/repo/editor/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/editor/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
proc rd16 {a} { return [expr {[rd $a] + 256*[rd [expr {$a+1}]]}] }
proc tap {row mask} { keymatrixdown $row $mask; after time 0.25 [list keymatrixup $row $mask] }
set log [open "$R/ev.txt" w]
set on 0
proc ev {n} { if {$::on} { puts $::log "[machine_info VDP_frame_count] $n x=[rd16 0xC8A0]" } }
debug set_bp 0x7AEE {} {ev VW}
debug set_bp 0x76A8 {} {ev COIN}
debug set_bp 0xAF69 {} {ev HUDDRAW}
debug set_bp 0x5E1A {} {ev SFX}
debug set_bp 0xAB33 {} {ev SHIFT}
debug set_bp 0xBAC1 {} {ev FILLALL}
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
after time 50 { keymatrixdown 8 0x80; set ::on 1 }
after time 56 { set ::on 0; close $::log; exit }
