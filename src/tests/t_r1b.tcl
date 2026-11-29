cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc tap {row mask} { keymatrixdown $row $mask; after time 0.25 [list keymatrixup $row $mask] }
set f [open $R/r1b.txt w]
proc L {t} { global f; puts $f "$t r1=[format %02X [debug read "VDP regs" 1]] r8=[format %02X [debug read "VDP regs" 8]] r9=[format %02X [debug read "VDP regs" 9]]"; flush $f }
after time 25 { tap 8 0x40 }
after time 27 { tap 7 0x80 }
after time 30 { L editor }
after time 32 { tap 5 0x02 }
after time 40 { L flat; close $f; exit }
