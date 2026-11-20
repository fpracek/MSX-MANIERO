cartb E:/TEMP/Claude/SAMPRWORLD/repo/editor/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/editor/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
proc rd16 {a} { return [expr {[rd $a] + 256*[rd [expr {$a+1}]]}] }
proc tap {row mask} { keymatrixdown $row $mask; after time 0.25 [list keymatrixup $row $mask] }
set log [open "$R/jump_result.txt" w]
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
set n 0
proc shot {} { global R n log; if {$n < 140} { screenshot "$R/jp_[format %03d $n].png"; puts $log "jp $n camy=[rd16 0xC6DA] S=[rd 0xC771] y=[rd16 0xC8A5] cr=[rd 0xC7AE] vcy=[rd16 0xC6D0],[rd16 0xC6D2],[rd16 0xC6D4]"; flush $log; incr n; after time 0.034 shot } }
proc jump {} { keymatrixdown 8 0x01; after time 0.4 { keymatrixup 8 0x01 }; after time 1.2 jump }
after time 51 { jump }
after time 51.5 { shot }
after time 57 { close $log; exit }
