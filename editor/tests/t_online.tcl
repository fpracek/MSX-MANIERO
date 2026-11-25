# gioco online: due istanze openMSX (ROLE=host|guest) + server su 127.0.0.1:9100. Registra lo stato degli eroi ogni 32 fotogrammi di lockstep.
set role $::env(ROLE)
carta E:/TEMP/Claude/SAMPRWORLD/repo/dist/unapinet.rom
cartb E:/TEMP/Claude/SAMPRWORLD/repo/editor/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/editor/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
proc tap {row mask {d 0.2}} { keymatrixdown $row $mask; after time $d [list keymatrixup $row $mask] }
set log [open "$R/online_$role.txt" w]
proc L {s} { global log; puts $log $s; flush $log }
proc hx {a n} { set s ""; for {set i 0} {$i < $n} {incr i} { append s [format %02X [rd [expr {$a+$i}]]] }; return $s }
set tag onl
set e2 [open "$R/e2_$::tag.txt" w]
debug set_bp 0xEE64 {} { if {[debug read memory 0xC7F0] == 2 && [machine_info time] > 60} { puts $::e2 "[machine_info VDP_line_in_frame] [expr {[machine_info VDP_cycle_in_frame] % 1368}]" } }
set seen 0
set cn 0
if {$role eq "host"} {
    set lg [open "$R/tick_host.txt" w]
    debug set_bp 0xEA80 {} { set ::c1 [machine_info VDP_cycle_in_frame]; set ::l1 [machine_info VDP_line_in_frame] }
    debug set_bp 0xEAA3 {} { if {$::cn < 300 && [machine_info time] > 60} { incr ::cn; set d [expr {([machine_info VDP_cycle_in_frame] - $::c1 + 1368*313*20) % (1368*313)}]; puts $::lg "start=$::l1 dur=[format %.1f [expr {$d/1368.0}]]" } }
}
debug set_bp 0xEB4B {} {
    set nf [rd 0xEB50]
    if {($nf % 32) == 0} { L "rt=[format %.1f [openmsx_info realtime]] mt=[format %.1f [machine_info time]] fc=[machine_info VDP_frame_count] nf=$nf hs0=[hx 0xC720 12] hs1=[hx 0xC738 12] exit=[rd 0xC8BE] lost=[rd 0xEB57]" }
}
after time 18 { debug write memory 0xEB4E $::env(ROOM) }
foreach t {21 22 23 24} { after time $t { tap 8 0x40 } }
after time 25 { tap 7 0x80 }
after time 26 { tap 7 0x80 }
foreach t {27 28 29 30} { after time $t { tap 8 0x20 } }
after time 31 { tap 7 0x80 }
if {$role eq "host"} { after time 45 { tap 7 0x80 } }
after time 40 { screenshot "$R/online_${role}_lobby.png" }
after time 55 { keymatrixdown 8 0x80 }
for {set k 0} {$k < 12} {incr k} {
    if {$role eq "host"} { after time [expr {56 + $k*3.0}] { tap 8 0x01 0.3 } } else { after time [expr {57.5 + $k*3.0}] { tap 8 0x01 0.3 } }
}
# periodic
for {set k 0} {$k < 20} {incr k} { after time [expr {62 + $k*2.0}] { L "t: nf=[rd 0xEB50] wt=[expr {[rd 0xEB5C]+256*[rd 0xEB5D]}] exit=[rd 0xC8BE] lost=[rd 0xEB57] st=[rd 0xC7F0]" } }
after time 70 { screenshot "$R/online_${role}_play.png" }
if {$role eq "host"} { for {set k 0} {$k < 120} {incr k} { after time [expr {58 + $k*0.263}] [list screenshot "$R/onl_[format %03d $k].png"] } }
if {[info exists ::env(GUEST_EXIT)] && $role eq "guest"} { after time $::env(GUEST_EXIT) { L "guest esce"; exit } }
after time 96 { L "ESC"; tap 7 0x04 }
after time 101 { screenshot "$R/online_${role}_after.png"; L "end exit=[rd 0xC8BE] lost=[rd 0xEB57] nf=[rd 0xEB50]"; exit }
