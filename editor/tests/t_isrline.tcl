cartb E:/TEMP/Claude/SAMPRWORLD/repo/editor/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/editor/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
proc tap {row mask} { keymatrixdown $row $mask; after time 0.25 [list keymatrixup $row $mask] }
set log [open "$R/isrline.txt" w]
set on 0
proc entry {} { if {$::on} { puts $::log "ENTRY st=[rd 0xC770] y=[machine_info VDP_msx_y_pos] x=[machine_info VDP_msx_x256_pos]" } }
proc wr {} { if {$::on} { puts $::log "WRITE st=[rd 0xC770] y=[machine_info VDP_msx_y_pos] x=[machine_info VDP_msx_x256_pos] r23=[reg B]" } }
debug set_bp 0xEE22 {} entry
debug set_bp 0xEE54 {} wr
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
after time 52 { set ::on 1 }
after time 52.1 { set ::on 0; close $::log; exit }
