cartb E:/TEMP/Claude/SAMPRWORLD/repo/editor/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/editor/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
proc tap {row mask} { keymatrixdown $row $mask; after time 0.25 [list keymatrixup $row $mask] }
set lg [open "$R/e1.txt" w]
proc mm {} {
  set pg [expr {([debug read "VDP regs" 2] >> 5) & 3}]
  set a [debug read_block "physical VRAM" [expr {$pg*0x8000}] 512]
  set b [debug read_block "physical VRAM" [expr {$pg*0x8000 + 192*128}] 512]
  if {$a eq $b} { return 0 }
  binary scan $a c* x; binary scan $b c* y; set n 0
  for {set i 0} {$i < 512} {incr i} { if {[lindex $x $i] != [lindex $y $i]} { incr n } }
  return $n
}
debug set_bp 0xEE88 {} { if {[machine_info time] > 52} { puts $::lg "mm=[mm] [machine_info VDP_line_in_frame] [expr {[machine_info VDP_cycle_in_frame] % 1368}] old=[rd 0xC6E9] hy=[expr {[rd 0xC8A5]+256*[rd 0xC8A6]}] new=[reg B] camy=[expr {[rd 0xC6DA]+256*[rd 0xC6DB]}]" } }
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
after time 52 { keymatrixdown 8 0x80 }
for {set k 0} {$k < 60} {incr k} {
  after time [expr {53 + $k*1.1}] { keymatrixdown 8 0x01 }
  after time [expr {53.35 + $k*1.1}] { keymatrixup 8 0x01 }
  if {$k % 7 == 3} { after time [expr {53 + $k*1.1}] { keymatrixup 8 0x80; keymatrixdown 8 0x10 } ; after time [expr {54 + $k*1.1}] { keymatrixup 8 0x10; keymatrixdown 8 0x80 } }
}
after time 125 { exit }
