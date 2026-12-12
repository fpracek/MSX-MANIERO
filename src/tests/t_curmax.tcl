cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor_test.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
set log [open "$R/curmax_result.txt" w]
after time 18 { debug write memory 0xC800 120 }
after time 19 { keymatrixdown 8 0x80 }
after time 33 { keymatrixup 8 0x80; puts $log "curx=[debug read memory 0xC800]"; close $log; exit }
