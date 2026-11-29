cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
set f [open $R/left2.txt w]
proc L {t} { global f; set x [expr {[rd 0xC8A0]+256*[rd 0xC8A1]}]; if {$x>32767} {set x [expr {$x-65536}]}; puts $f "$t x=$x cam=[expr {[rd 0xC8C0]+256*[rd 0xC8C1]}] tall=[rd 0xC7AF] flat=[rd 0xC8FF]"; flush $f }
after time 20 { debug write memory 0xC760 0 }
after time 24 { keymatrixdown 7 0x80; after time 0.25 {keymatrixup 7 0x80} }
after time 40 { keymatrixdown 7 0x80; after time 0.25 {keymatrixup 7 0x80} }
after time 50 { L start; keymatrixdown 8 0x10 }
after time 53 { L t3 }
after time 56 { L t6; screenshot "$R/left2_0.png" }
after time 60 { L t10; keymatrixup 8 0x10; close $f; exit }
