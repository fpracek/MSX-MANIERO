cartb E:/TEMP/Claude/SAMPRWORLD/repo/editor/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/editor/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
proc rd16 {a} { return [expr {[rd $a] + 256*[rd [expr {$a+1}]]}] }
proc wr {a v} { debug write memory [expr {$a}] $v }
proc wr16 {a v} { wr $a [expr {$v & 255}]; wr [expr {$a+1}] [expr {($v >> 8) & 255}] }
proc tap {row mask} { keymatrixdown $row $mask; after time 0.25 [list keymatrixup $row $mask] }
set log [open "$R/resp_result.txt" w]
proc st {tag} { puts $::log "$tag: x=[rd16 0xC8A0] y=[rd16 0xC8A5] cr=[rd 0xC7AE] camy=[rd16 0xC6DA] dead=[rd 0xC8B1] life=[rd 0xC7C8]"; flush $::log }
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
after time 51 { wr16 0xC8A0 400; wr16 0xC8A5 20; wr16 0xC8AA 20 }
after time 55 { st a; screenshot $R/resp_a.png }
after time 58 { st b; screenshot $R/resp_b.png }
after time 62 { st c; screenshot $R/resp_c.png }
after time 64 { close $log; exit }
