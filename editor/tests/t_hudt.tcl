cartb E:/TEMP/Claude/SAMPRWORLD/repo/editor/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/editor/tests
proc tap {row mask} { keymatrixdown $row $mask; after time 0.25 [list keymatrixup $row $mask] }
set log [open "$R/hudt.txt" w]
set on 0
proc ev {n} { if {$::on} { puts $::log "$n [machine_info VDP_frame_count] line=[machine_info VDP_msx_y_pos]" } }
debug set_bp 0xB0C5 {} {ev UPD_IN}
debug set_bp 0xB0F2 {} {ev FILETTI_IN}
debug set_bp 0xB119 {} {ev FILETTI_OUT}
debug set_bp 0xB21A {} {ev SYNC_IN}
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
after time 50 { keymatrixdown 8 0x80; set ::on 1 }
after time 58 { set ::on 0; close $::log; exit }
