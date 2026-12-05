cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc wr16 {a v} { debug write memory $a [expr {$v & 255}]; debug write memory [expr {$a+1}] [expr {($v >> 8) & 255}] }
set f [open $R/isr2.txt w]
after time 25 { keymatrixdown 8 0x40; after time 0.25 {keymatrixup 8 0x40} }
after time 27 { keymatrixdown 7 0x80; after time 0.25 {keymatrixup 7 0x80} }
after time 32 { keymatrixdown 5 0x02; after time 0.25 {keymatrixup 5 0x02} }
after time 37 {
  debug set_bp 0xEDED {} {
    set sp [reg SP]; set ::rp [expr {[debug read memory $sp]+256*[debug read memory [expr {$sp+1}]]}]
    set ::ey [machine_info VDP_msx_y_pos]; set ::ex [machine_info VDP_msx_x256_pos]
  }
  debug set_bp 0xEE79 {} { set ::wy [machine_info VDP_msx_y_pos]; set ::wx [machine_info VDP_msx_x256_pos] }
  debug set_bp 0xEE85 {} {
    puts $::f "[debug read memory 0xC7F0] [machine_info VDP_msx_y_pos] entry y=$::ey x=$::ex w1=$::wy,$::wx"
  }
}
after time 38 { keymatrixdown 8 0x80 }
after time 56 { keymatrixup 8 0x80; close $f; exit }
