cartb E:/TEMP/Claude/SAMPRWORLD/repo/editor/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/editor/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
proc tap {row mask} { keymatrixdown $row $mask; after time 0.25 [list keymatrixup $row $mask] }
set log [open "$R/isrx.txt" w]
set on 0
proc w0 {} { if {$::on} { puts $::log "SYNC st=[rd 0xC7F0] y=[machine_info VDP_msx_y_pos] x=[machine_info VDP_msx_x256_pos]" } }
proc w2 {} { if {$::on} { puts $::log "E2 y=[machine_info VDP_msx_y_pos] x=[machine_info VDP_msx_x256_pos]" } }
proc en {} { if {$::on} { puts $::log "IN st=[rd 0xC7F0] y=[machine_info VDP_msx_y_pos] x=[machine_info VDP_msx_x256_pos]" } }
debug set_bp 0xEE64 {} w0
debug set_bp 0xEE76 {} w2
debug set_bp 0xEE22 {} en
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
after time 50 { keymatrixdown 8 0x80; set ::on 1 }
after time 51 { set ::on 0; close $::log; exit }
