# tasto V nell'editor: nella ROM di rilascio non deve convalidare il livello (v_valid 0xC896 resta 0). MANOR_ROM, OUT come in t_finale.tcl
set throttle off
cartb $env(MANOR_ROM) -romtype Yamanooto
reset
proc rd {a} { return [debug read memory $a] }
proc tap {row mask {t 0.1}} { keymatrixdown $row $mask; after time $t [list keymatrixup $row $mask] }
set log [open "$env(OUT)/v.txt" w]
after time 24 { tap 8 0x40 }
after time 25 { tap 8 0x40 }
after time 27 { tap 7 0x80 0.25 }
after time 40 { puts $log "editor: v_valid=[rd 0xC896]"; tap 5 0x08 0.25 }
after time 43 { puts $log "dopo V: v_valid=[rd 0xC896]"; set throttle on }
after time 45 { screenshot "$env(OUT)/v.png"; close $log; exit }
