cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
proc wr {a v} { debug write memory $a $v }
set f [open $R/left3.txt w]
proc L {t} { global f; set x [expr {[rd 0xC8A0]+256*[rd 0xC8A1]}]; if {$x>32767} {set x [expr {$x-65536}]}; set c [expr {[rd 0xC8C0]+256*[rd 0xC8C1]}]; puts $f "$t x=$x cam=$c screen=[expr {$x-$c}]"; flush $f }
after time 25 { keymatrixdown 8 0x40; after time 0.25 {keymatrixup 8 0x40} }
after time 27 { keymatrixdown 7 0x80; after time 0.25 {keymatrixup 7 0x80} }
after time 30 { for {set c 6} {$c < 128} {incr c} { wr [expr {0xC000+11*128+$c}] 1 } }
after time 32 { keymatrixdown 5 0x02; after time 0.25 {keymatrixup 5 0x02} }
after time 38 { keymatrixdown 8 0x80 }
after time 44 { L right; keymatrixup 8 0x80; keymatrixdown 8 0x10 }
for {set k 0} {$k < 30} {incr k} { after time [expr {44.2 + $k*0.4}] [list L back$k] }
after time 58 { L end; screenshot "$R/left3_0.png"; keymatrixup 8 0x10; close $f; exit }
