# regolarita' del passo: fotogrammi video fra due fotogrammi di gioco (watch su sw_fn). TWO=1 per 2 giocatori
set two [info exists ::env(TWO)]
cartb E:/TEMP/Claude/SAMPRWORLD/repo/editor/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/editor/tests
proc tap {row mask {d 0.25}} { keymatrixdown $row $mask; after time $d [list keymatrixup $row $mask] }
set lg [open "$R/pace_[expr {$two ? 2 : 1}].txt" w]
set on 0
debug set_watchpoint write_mem 0xC78E {} { if {$::on} { puts $::lg [machine_info VDP_frame_count] } }
if {$two} { foreach t {21 22 23 24} { after time $t { tap 8 0x40 } }; after time 25 { tap 7 0x80 }; foreach t {27 28 29 30} { after time $t { tap 8 0x20 } } ; after time 31 { tap 7 0x80 } } else { after time 24 { tap 7 0x80 } }
after time 40 { tap 7 0x80 }
after time 52 { keymatrixdown 8 0x80 }
after time 55 { set ::on 1 }
for {set k 0} {$k < 40} {incr k} { after time [expr {55 + $k*1.2}] { tap 8 0x01 0.3 } }
after time 56 { keymatrixup 8 0x80; keymatrixdown 8 0x10 }
for {set k 0} {$k < 12} {incr k} { after time [expr {56 + $k*4}] { keymatrixup 8 0x10; keymatrixdown 8 0x80 }; after time [expr {58 + $k*4}] { keymatrixup 8 0x80; keymatrixdown 8 0x10 } }
after time 105 { close $::lg; exit }
