cartb E:/TEMP/Claude/SAMPRWORLD/repo/editor/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/editor/tests
proc tap {row mask} { keymatrixdown $row $mask; after time 0.25 [list keymatrixup $row $mask] }
set log [open "$R/hr.txt" w]
set on 0
proc samp {} { if {$::on} { set s [debug read "VDP status regs" 2]; puts $::log "[machine_info VDP_msx_x256_pos] [machine_info VDP_msx_y_pos] [expr {($s>>5)&1}]" }; after time 0.00037 samp }
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
after time 50 { set ::on 1; samp }
after time 50.5 { set ::on 0; close $::log; exit }
