cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc tap {row mask} { keymatrixdown $row $mask; after time 0.25 [list keymatrixup $row $mask] }
set f [open $R/r1.txt w]
proc L {t} { global f; puts $f "$t r1=[format %02X [debug read "VDP regs" 1]] r8=[format %02X [debug read "VDP regs" 8]] r9=[format %02X [debug read "VDP regs" 9]]"; flush $f }
after time 20 { debug write memory 0xC760 0 }
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
after time 50 { L tall }
after time 52 { tap 7 0x04 }
after time 55 { tap 7 0x04 }
after time 56 { L menu }
after time 58 { tap 8 0x40 }
after time 59 { tap 7 0x80 }
after time 60 { L editor }
after time 63 { tap 5 0x02 }
after time 67 { L flat; close $f; exit }
