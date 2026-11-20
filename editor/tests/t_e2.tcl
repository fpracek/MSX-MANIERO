cartb E:/TEMP/Claude/SAMPRWORLD/repo/editor/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/editor/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
proc tap {row mask} { keymatrixdown $row $mask; after time 0.25 [list keymatrixup $row $mask] }
set log [open "$R/e2.txt" w]
set on 0
proc w {} { if {$::on} { puts $::log "W st=[rd 0xC7F0] y=[machine_info VDP_msx_y_pos] x=[machine_info VDP_msx_x256_pos]" } }
debug set_bp 0xEE64 {} w
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
after time 51 { set ::on 1 }
after time 51.5 { screenshot $R/e2.png }
after time 52 { set ::on 0; close $::log; exit }
