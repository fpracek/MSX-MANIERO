cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
set f [open $R/left.txt w]
proc L {t} { global f; set x [expr {[rd 0xC8A0]+256*[rd 0xC8A1]}]; if {$x>32767} {set x [expr {$x-65536}]}; puts $f "$t x=$x cam=[expr {[rd 0xC8C0]+256*[rd 0xC8C1]}]"; flush $f }
after time 25 { keymatrixdown 8 0x40; after time 0.25 {keymatrixup 8 0x40} }
after time 27 { keymatrixdown 7 0x80; after time 0.25 {keymatrixup 7 0x80} }
after time 32 { keymatrixdown 5 0x02; after time 0.25 {keymatrixup 5 0x02} }
after time 38 { L start; keymatrixdown 8 0x10 }
after time 41 { L t3 }
after time 44 { L t6; screenshot "$R/left_0.png" }
after time 47 { L t9; keymatrixup 8 0x10; close $f; exit }
