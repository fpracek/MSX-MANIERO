cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc tap {row mask} { keymatrixdown $row $mask; after time 0.25 [list keymatrixup $row $mask] }
after time 20 { debug write memory 0xC760 0 }
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
after time 52 { tap 7 0x04 }
after time 55 { tap 7 0x04 }
after time 58 { tap 8 0x40 }
after time 59 { tap 7 0x80 }
after time 62 { screenshot "$R/after_2.png" }
after time 63 { tap 5 0x02 }
after time 67 { screenshot "$R/after_3.png"; set f [open $R/after_dump_A.txt w]; puts $f "vram: [debug read_block VRAM [expr {0x7800+180*8}] 32]"; puts $f "sat: [debug read_block VRAM [expr {0x7600+40}] 24]"; puts $f "cols: [debug read_block VRAM [expr {0x7400+160}] 96]"; puts $f "mem: [debug read_block memory [expr {0xA000+3072+80}] 32]"; close $f; exit }
