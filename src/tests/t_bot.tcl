cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc wr {a v} { debug write memory $a $v }
after time 25 { keymatrixdown 8 0x40; after time 0.25 {keymatrixup 8 0x40} }
after time 27 { keymatrixdown 7 0x80; after time 0.25 {keymatrixup 7 0x80} }
after time 30 { for {set c 6} {$c < 128} {incr c} { wr [expr {0xC000+11*128+$c}] 1 } }
after time 32 { keymatrixdown 5 0x02; after time 0.25 {keymatrixup 5 0x02} }
after time 37 { keymatrixdown 8 0x80 }
for {set k 0} {$k < 80} {incr k} { after time [expr {38 + $k*0.061}] [list screenshot "$R/bt_$k.png"] }
after time 44 { exit }
