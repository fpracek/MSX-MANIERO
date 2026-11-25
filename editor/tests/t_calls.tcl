cartb E:/TEMP/Claude/SAMPRWORLD/repo/editor/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/editor/tests
proc tap {row mask {d 0.25}} { keymatrixdown $row $mask; after time $d [list keymatrixup $row $mask] }
foreach t {21 22 23 24} { after time $t { tap 8 0x40 } }; after time 25 { tap 7 0x80 }; foreach t {27 28 29 30} { after time $t { tap 8 0x20 } } ; after time 31 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
after time 52 { keymatrixdown 8 0x80 }
set on 0; array set cc {}; set nf 0
debug set_watchpoint write_mem 0xC78E {} { if {$::on} { incr ::nf } }
debug set_bp $::env(TCL_ADDR) {} { if {$::on} { set sp [reg SP]; set ra [expr {[debug read memory $sp] + 256*[debug read memory [expr {$sp+1}]]}]; if {[info exists ::cc($ra)]} {incr ::cc($ra)} else {set ::cc($ra) 1} } }
after time 55 { set ::on 1 }
for {set k 0} {$k < 40} {incr k} { after time [expr {55 + $k*1.2}] { tap 8 0x01 0.3 } }
after time 80 { set f [open "$R/calls.txt" w]; puts $f "frames $::nf"; foreach p [lsort [array names ::cc]] { puts $f "[format %04X $p] $::cc($p)" }; close $f; exit }
