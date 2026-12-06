cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
after time 20 { debug write memory 0xC760 0 }
after time 24 { keymatrixdown 7 0x80; after time 0.25 {keymatrixup 7 0x80} }
after time 40 { keymatrixdown 7 0x80; after time 0.25 {keymatrixup 7 0x80} }
after time 48 { keymatrixdown 8 0x80 }
for {set i 0} {$i < 30} {incr i} {
  after time [expr {50 + $i*0.09}] [list screenshot "$R/fl_$i.png"]
}
after time 62 { keymatrixup 8 0x80; exit }
