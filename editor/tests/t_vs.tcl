cartb E:/TEMP/Claude/SAMPRWORLD/repo/editor/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/editor/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
proc rd16 {a} { return [expr {[rd $a] + 256*[rd [expr {$a+1}]]}] }
proc tap {row mask} { keymatrixdown $row $mask; after time 0.25 [list keymatrixup $row $mask] }
set log [open "$R/vs_result.txt" w]
proc dump {tag} {
  set a "$tag: camy=[rd16 0xC6DA] cr=[rd 0xC7AE] kt=[rd 0xC6D6],[rd 0xC6D7],[rd 0xC6D8],[rd 0xC6D9] vcy=[rd16 0xC6D0],[rd16 0xC6D2],[rd16 0xC6D4] S=[rd 0xC771] pcam=[rd16 0xC7AA]"
  set e "ev:"
  for {set i 0} {$i < 16} {incr i} { append e " [rd [expr {0xC6E8+$i}]]" }
  set r "regs: r2=[debug read "VDP regs" 2] r19=[debug read "VDP regs" 19] r23=[debug read "VDP regs" 23] r26=[debug read "VDP regs" 26] r27=[debug read "VDP regs" 27]"
  puts $::log "$a\n$e\n$r"; flush $::log
}
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
after time 52 { dump a; screenshot $R/vs_a.png }
after time 53 { close $log; exit }
