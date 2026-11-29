cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc tap {row mask} { keymatrixdown $row $mask; after time 0.25 [list keymatrixup $row $mask] }
after time 25 { tap 8 0x40 }
after time 27 { tap 7 0x80 }
after time 30 { screenshot "$R/after_2.png" }
after time 32 { tap 5 0x02 }
after time 40 { screenshot "$R/fresh_3.png"; set f [open $R/after_dump_B.txt w]; puts $f "vram: [debug read_block VRAM [expr {0x7800+180*8}] 32]"; puts $f "sat: [debug read_block VRAM [expr {0x7600+40}] 24]"; puts $f "cols: [debug read_block VRAM [expr {0x7400+160}] 96]"; puts $f "mem: [debug read_block memory [expr {0xA000+3072+80}] 32]"; close $f; exit }
