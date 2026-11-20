cartb E:/TEMP/Claude/SAMPRWORLD/repo/editor/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/editor/tests
proc tap {row mask} { keymatrixdown $row $mask; after time 0.25 [list keymatrixup $row $mask] }
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
after time 51 { keymatrixdown 8 0x80 }
set n 0
proc shot {} { global R n; if {$n < 40} { screenshot "$R/bl_[format %02d $n].png"; incr n; after time 0.05 shot } }
after time 52 { shot }
after time 56 { exit }
