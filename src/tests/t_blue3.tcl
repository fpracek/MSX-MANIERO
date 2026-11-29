cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
set f [open $R/blue3.txt w]
after time 25 { keymatrixdown 8 0x40; after time 0.25 {keymatrixup 8 0x40} }
after time 27 { keymatrixdown 7 0x80; after time 0.25 {keymatrixup 7 0x80} }
after time 32 { keymatrixdown 5 0x02; after time 0.25 {keymatrixup 5 0x02} }
after time 38 {
  puts $f "row100 p0: [debug read_block VRAM [expr {100*128+60}] 4]"
  foreach r {203 204 211 212 213 214} { set b [debug read_block VRAM [expr {$r*128}] 12]; binary scan $b H* h; puts $f "row $r: $h" }
  close $f; exit }
