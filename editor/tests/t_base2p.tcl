# riferimento: velocita' del gioco a 2 giocatori OFFLINE (fotogrammi di gioco per fotogramma video), stessa scena dell'online
cartb E:/TEMP/Claude/SAMPRWORLD/repo/editor/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/editor/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
proc tap {row mask {d 0.2}} { keymatrixdown $row $mask; after time $d [list keymatrixup $row $mask] }
set tag off
set e2 [open "$R/e2_$::tag.txt" w]
debug set_bp 0xEE64 {} { if {[debug read memory 0xC7F0] == 2 && [machine_info time] > 60} { puts $::e2 "[machine_info VDP_line_in_frame] [expr {[machine_info VDP_cycle_in_frame] % 1368}]" } }
set log [open "$R/base2p.txt" w]
proc smp {} { puts $::log "fc=[machine_info VDP_frame_count] fn=[expr {[rd 0xC78E]+256*[rd 0xC78F]}] ovr=[expr {[rd 0xC78C]+256*[rd 0xC78D]}]" ; flush $::log }
foreach t {21 22 23 24} { after time $t { tap 8 0x40 } }
after time 25 { tap 7 0x80 }
foreach t {27 28 29 30} { after time $t { tap 8 0x20 } }
after time 31 { tap 7 0x80 }
after time 45 { tap 7 0x80 }
after time 55 { keymatrixdown 8 0x80 }
for {set k 0} {$k < 30} {incr k} { after time [expr {56 + $k*1.0}] smp }
for {set k 0} {$k < 120} {incr k} { after time [expr {58 + $k*0.263}] [list screenshot "$R/off_[format %03d $k].png"] }
after time 92 { exit }
