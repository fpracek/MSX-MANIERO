cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
set log [open "$R/pal_result.txt" w]
proc tap {row mask {t 0.25}} { keymatrixdown $row $mask; after time $t [list keymatrixup $row $mask] }
proc pal {} { set s ""; foreach b [debug read_block {VDP palette} 0 32] { append s [format %02x $b] " " }; return $s }
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
after time 42.5 { tap 8 0x01 0.05 }
after time 44 { tap 8 0x01 0.05 }
foreach t {43 45 46 47 50 55} { after time $t [list apply {{t} { puts $::log "t=$t [pal] fd=[debug read memory 0xCCB4]"; flush $::log }} $t] }
after time 56 { close $log; exit }
