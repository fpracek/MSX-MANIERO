cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc tap {row mask} { keymatrixdown $row $mask; after time 0.25 [list keymatrixup $row $mask] }
after time 20 { debug write memory 0xC760 0 }
after time 24 { tap 7 0x80 }
after time 38 { for {set i 0} {$i<24} {incr i} { debug write_block "VRAM" [expr {0x7600+40+$i*4}] [list [expr {20+$i*5}] 40 0 0] } }
after time 40 { tap 7 0x80 }
after time 54 { screenshot "$R/hudspr_ctl.png"; puts [debug read_block VRAM 0x7628 16]; exit }
