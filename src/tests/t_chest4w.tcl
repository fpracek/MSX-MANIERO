cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
proc wr {a v} { debug write memory [expr {$a}] $v }
set log [open "$R/chest4_result.txt" w]
proc L {s} { global log; puts $log $s; flush $log }
proc tap {row mask {t 0.25}} { keymatrixdown $row $mask; after time $t [list keymatrixup $row $mask] }
after time 24 { tap 7 0x80 }
after time 28 { wr 0xCCB2 7; tap 8 0x40 0.1 }
after time 29 { tap 8 0x40 0.1 }
after time 30 { tap 8 0x40 0.1 }
after time 40 { tap 7 0x80 }
proc wr16 {a v} { wr $a [expr {$v & 255}]; wr [expr {$a+1}] [expr {($v >> 8) & 255}] }
proc noen {} { for {set i 0} {$i < 8} {incr i} { debug write memory [expr {0xCA00+8*$i}] 0 }; after time 0.1 noen }
after time 41 noen
after time 52 { set cr [rd 0xC7AE]; L "cr=$cr"; wr16 0xC8A0 208; wr16 0xC8A5 [expr {(24-$cr)*16}] }
after time 52.5 { debug set_watchpoint write_mem 0xE3C8 {} { L "bl_die<-[rd 0xE3C8] pc=[format %04X [reg PC]]" }; debug set_watchpoint write_mem 0xE3CC {} { L "rl_mask write pc=[format %04X [reg PC]] v=[rd 0xE3CC]" }; debug set_watchpoint write_mem 0xE3C9 {} { L "ch_k<- pc=[format %04X [reg PC]]" } }
after time 53 { L "hero=[rd 0xC8A0],[rd 0xC8A5] cr=[rd 0xC7AE]"; screenshot "$R/c4_0.png"; tap 4 0x08 0.2 }
after time 53.5 { screenshot "$R/c4_1.png"; L "dopo N: mask=[rd 0xE3CC] snd=[rd 0xE3B2] pc=[format %04X [reg PC]] sp=[format %04X [reg SP]]" }
after time 55 { screenshot "$R/c4_2.png"; L "t55 pc=[format %04X [reg PC]]" ; exit }
