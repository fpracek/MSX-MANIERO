; generato da tools/gen_swsprites.py - NON modificare a mano (segmento ROM 35, finestra 8000)
        disp 0x8000
p1l_jump:
        ld hl,p1l_jump_d
        ld a,e : add a,2 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi
        ld a,e : add a,127 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,127 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi : outi : outi
        ld a,e : add a,129 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,127 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi : outi : outi
        ld a,e : add a,129 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi
        ld a,e : add a,4 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi
        ret
p1l_jump_d:   db 17,17,17,17,17,221,219,189,221,17,17,45,221,219,189,221,34,17,18,45,221,221,221,221,210,33,17,34,34,34,34,34,34,17,17,17,17,17,17,17,26,250,234,255,174,209,17,31,239,17,254,225,17,31,239,17,254,209,26,250,234,255,174,225,18,221,221,219,221,33,17,119,114,34,34,39,247,17,17,119,114,34,34,119,119,17,23,119,17,17,119,113,17,17,17,17
p2r_idle:
        ld hl,p2r_idle_d
        ld a,e : add a,130 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi
        ld a,e : add a,127 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,127 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi : outi : outi
        ld a,e : add a,129 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ret
p2r_idle_d:   db 17,17,17,17,17,221,219,189,221,17,17,34,221,219,189,221,210,17,18,45,221,221,221,221,210,33,17,34,34,34,34,34,34,17,17,17,17,17,17,17,21,202,255,172,175,161,28,207,241,252,241,241,21,207,241,252,241,241,28,202,255,172,175,161,18,221,189,221,221,33,17,18,34,34,33,17,23,247,114,34,39,113,23,119,113,23,119,113,17,17,17,17,17,17
p2r_runb:
        ld hl,p2r_runb_d
        ld a,e : add a,130 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi
        ld a,e : add a,127 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,127 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi : outi : outi
        ld a,e : add a,129 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,129 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi
        ld a,e : add a,130 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi
        ret
p2r_runb_d:   db 17,17,17,17,17,221,219,189,221,17,17,34,221,219,189,221,210,17,18,45,221,221,221,221,210,33,17,34,34,34,34,34,34,17,17,17,17,17,17,17,21,202,255,172,175,161,28,207,241,252,241,241,21,207,241,252,241,241,28,202,255,172,175,161,18,221,189,221,221,33,17,114,34,34,33,17,17,114,34,34,39,113,17,17,23,119,113,17,17,17
p2r_jump:
        ld hl,p2r_jump_d
        ld a,e : add a,2 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi
        ld a,e : add a,127 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,127 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi : outi : outi
        ld a,e : add a,129 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,129 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi
        ld a,e : add a,129 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi
        ret
p2r_jump_d:   db 17,17,17,17,17,221,219,189,221,17,17,34,221,219,189,221,210,17,18,45,221,221,221,221,210,33,17,34,34,34,34,34,34,17,17,17,17,17,17,17,21,202,255,172,175,161,28,207,241,252,241,241,21,207,241,252,241,241,28,202,255,172,175,161,18,221,189,221,221,33,17,18,39,247,33,17,18,119,119,33,17,119,113,17,17,17
p2l_idle:
        ld hl,p2l_idle_d
        ld a,e : add a,130 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi
        ld a,e : add a,127 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,127 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi : outi : outi
        ld a,e : add a,129 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,129 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi
        ld a,e : add a,129 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi
        ret
p2l_idle_d:   db 17,17,17,17,17,221,219,189,221,17,17,45,221,219,189,221,34,17,18,45,221,221,221,221,210,33,17,34,34,34,34,34,34,17,17,17,17,17,17,17,26,250,202,255,172,81,31,31,207,31,252,193,31,31,207,31,252,81,26,250,202,255,172,193,18,221,221,219,221,33,17,18,34,34,33,17,18,39,247,113,17,23,119,113,17,17,17
p2l_runa:
        ld hl,p2l_runa_d
        ld a,e : add a,130 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi
        ld a,e : add a,127 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,127 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi : outi : outi
        ld a,e : add a,129 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi
        ld a,e : add a,129 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi
        ret
p2l_runa_d:   db 17,17,17,17,17,221,219,189,221,17,17,45,221,219,189,221,34,17,18,45,221,221,221,221,210,33,17,34,34,34,34,34,34,17,17,17,17,17,17,17,26,250,202,255,172,81,31,31,207,31,252,193,31,31,207,31,252,81,26,250,202,255,172,193,18,221,221,219,221,33,17,18,34,127,119,17,17,114,34,119,119,17,17,119,119,17,17,17,17
p2l_runb:
        ld hl,p2l_runb_d
        ld a,e : add a,130 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi
        ld a,e : add a,127 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,127 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi : outi : outi
        ld a,e : add a,129 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,127 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi : outi
        ld a,e : add a,129 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi
        ld a,e : add a,3 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi
        ret
p2l_runb_d:   db 17,17,17,17,17,221,219,189,221,17,17,45,221,219,189,221,34,17,18,45,221,221,221,221,210,33,17,34,34,34,34,34,34,17,17,17,17,17,17,17,31,31,207,31,252,193,31,31,207,31,252,81,26,250,202,255,172,193,21,204,204,204,204,81,17,127,114,34,43,33,17,17,119,119,34,34,39,113,23,119,17,23,119,113,17,17,17,17,17
p2l_jump:
        ld hl,p2l_jump_d
        ld a,e : add a,2 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi
        ld a,e : add a,127 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,127 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi : outi : outi
        ld a,e : add a,129 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,127 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi : outi : outi
        ld a,e : add a,129 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi
        ld a,e : add a,4 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi
        ret
p2l_jump_d:   db 17,17,17,17,17,221,219,189,221,17,17,45,221,219,189,221,34,17,18,45,221,221,221,221,210,33,17,34,34,34,34,34,34,17,17,17,17,17,17,17,26,250,202,255,172,81,17,31,207,17,252,193,17,31,207,17,252,81,26,250,202,255,172,193,18,221,221,219,221,33,17,119,114,34,34,39,247,17,17,119,114,34,34,119,119,17,23,119,17,17,119,113,17,17,17,17
p1_climb_a:
        ld hl,p1_climb_a_d
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi : outi : outi
        ld a,e : add a,129 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi
        ret
p1_climb_a_d:   db 17,17,17,17,17,17,31,241,221,221,221,221,17,26,161,221,221,221,221,210,17,18,45,221,221,221,221,210,33,17,34,34,34,34,34,34,17,17,17,17,17,17,17,18,221,221,221,221,33,29,221,221,221,221,17,17,18,221,221,221,221,31,241,29,221,221,221,221,26,161,18,221,221,221,221,17,17,17,18,34,34,39,113,23,247,114,23,119,113,23,119,113,17,17,17,17,17,17
p1_climb_b:
        ld hl,p1_climb_b_d
        ld a,e : add a,130 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,127 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi : outi
        ld a,e : add a,127 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi : outi : outi
        ld a,e : add a,129 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,127 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi : outi
        ld a,e : add a,129 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,131 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi
        ret
p1_climb_b_d:   db 17,17,17,17,17,17,17,221,221,221,221,31,241,17,34,221,221,221,221,26,161,18,45,221,221,221,221,210,33,17,34,34,34,34,34,34,17,17,17,17,17,17,17,18,221,221,221,221,33,17,17,221,221,221,221,209,31,241,221,221,221,221,33,26,161,221,221,221,221,209,17,17,221,221,221,221,33,23,247,114,34,33,17,23,119,113,34,39,113,17,17,17,23,119,113,17,17,17
p1_climb_m:
        ld hl,p1_climb_m_d
        ld a,e : add a,130 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi
        ld a,e : add a,127 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,127 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi : outi : outi
        ld a,e : add a,129 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ld a,e : add a,128 : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a
        outi : outi : outi : outi : outi : outi
        ret
p1_climb_m_d:   db 17,17,17,17,17,221,221,221,221,17,17,34,221,221,221,221,210,17,18,45,221,221,221,221,210,33,17,34,34,34,34,34,34,17,17,17,17,17,17,17,17,17,31,241,221,221,221,221,31,241,26,161,221,221,221,221,26,161,17,17,221,221,221,221,17,17,29,221,221,221,221,209,18,221,221,221,221,33,17,18,34,34,33,17,23,247,114,34,39,113,23,119,113,23,119,113,17,17,17,17,17,17
swfr35_end:
        ent
