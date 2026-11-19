cartb E:/TEMP/Claude/SAMPRWORLD/repo/editor/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/editor/tests
proc tap {row mask} { keymatrixdown $row $mask; after time 0.25 [list keymatrixup $row $mask] }
set on 0
set lastf 0
array set cnt {}
proc vw {} { set ::lastf [machine_info VDP_frame_count] }
debug set_bp 0x7AEE {} vw
proc samp {} {
  global cnt on lastf
  if {$on && ([machine_info VDP_frame_count] - $lastf) >= 4} {
    set p [reg PC]; set s [reg SP]
    set ret [expr {[debug read memory $s]+256*[debug read memory [expr {$s+1}]]}]
    set ret2 [expr {[debug read memory [expr {$s+2}]]+256*[debug read memory [expr {$s+3}]]}]
    set k "$p $ret2"
    if {[info exists cnt($k)]} {incr cnt($k)} else {set cnt($k) 1}
  }
  after time 0.0003 samp
}
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
after time 50 { keymatrixdown 8 0x80; set ::on 1; samp }
after time 58 { set ::on 0; keymatrixup 8 0x80
  set f [open "$R/stall.txt" w]
  foreach k [array names cnt] { puts $f "$k $cnt($k)" }
  close $f; exit }
