cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
set f [open $R/isrpos.txt w]
after time 25 { keymatrixdown 8 0x40; after time 0.25 {keymatrixup 8 0x40} }
after time 27 { keymatrixdown 7 0x80; after time 0.25 {keymatrixup 7 0x80} }
after time 32 { keymatrixdown 5 0x02; after time 0.25 {keymatrixup 5 0x02} }
after time 37 {
  set ::n 0
  debug set_bp 0xEE64 {} {
    incr ::n
    if {$::n < 400} {
      puts $::f "ev=[debug read memory 0xC7F0] y=[machine_info VDP_msx_y_pos] x=[machine_info VDP_msx_x256_pos]"
    }
  }
}
after time 40 { close $f; exit }
