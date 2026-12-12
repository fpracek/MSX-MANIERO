cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
set f [open "$R/torch_result.txt" w]
proc tap {row mask {t 0.25}} { keymatrixdown $row $mask; after time $t [list keymatrixup $row $mask] }
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
after time 42.5 { tap 8 0x01 0.05 }
after time 44 { tap 8 0x01 0.05 }
for {set t 50} {$t < 60} {set t [expr {$t+0.1}]} { after time $t [list apply {{t} { global f; puts $f "t=$t torch=[debug read memory [expr {0xC000+5*128+13}]] q=[debug read memory 0xCE64] tick=[debug read memory 0xC8E8]" }} $t] }
after time 51 { screenshot "$R/torch_a.png" }
after time 51.15 { screenshot "$R/torch_b.png" }
after time 51.3 { screenshot "$R/torch_c.png" }
after time 51.45 { screenshot "$R/torch_d.png" }
after time 61 { close $f; exit }
