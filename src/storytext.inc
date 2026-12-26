; storytext.inc - testi della storia (ALLINEAMENTO 1.2 / 5.2). Stanno in coda al segmento 2, finestra 8000, insieme al codice che li mostra (story.asm).
; Righe da 28 caratteri al massimo; un blocco finisce con un byte 0 in piu'; una riga vuota e' " ".
st_intro:
        db "AN AGENT SLIPS INTO A CASTLE",0
        db "HELD BY THE ENEMY.",0
        db " ",0
        db "HIS MISSION: RECOVER A",0
        db "MYSTERIOUS ARTIFACT.",0
        db " ",0
        db "FIVE CHAPTERS. ONE COLONEL.",0
        db 0
st_ch:  dw st_c1,st_c2,st_c3,st_c4,st_c5,st_c6,st_c7,st_c8,st_c9
st_c1:  db "CHAPTER 1",0
        db " ",0
        db "THE OLD TOWER",0
        db "FIND A WAY IN",0
        db 0
st_c2:  db "CHAPTER 2",0
        db " ",0
        db "THE CELLARS",0
        db "FIND THE GATE KEY",0
        db 0
st_c3:  db "CHAPTER 3",0
        db " ",0
        db "THE LOWER VAULTS",0
        db "DO NOT RAISE THE ALARM",0
        db 0
st_c4:  db "CHAPTER 4",0
        db " ",0
        db "THE GREAT HALL",0
        db "THE BANNERS WATCH YOU",0
        db 0
st_c5:  db "CHAPTER 5",0
        db " ",0
        db "THE TOWER",0
        db "COLONEL KRAUS WAITS",0
        db 0
st_c6:  db "CHAPTER 6",0
        db " ",0
        db "BONUS LEVEL",0
        db "REACH THE EXIT",0
        db 0
st_c7:  db "CHAPTER 7",0
        db " ",0
        db "BONUS LEVEL",0
        db "REACH THE EXIT",0
        db 0
st_c8:  db "CHAPTER 8",0
        db " ",0
        db "BONUS LEVEL",0
        db "REACH THE EXIT",0
        db 0
st_c9:  db "CHAPTER 9",0
        db " ",0
        db "BONUS LEVEL",0
        db "REACH THE EXIT",0
        db 0
st_fin_s:
        db "MISSION COMPLETE",0
        db " ",0
        db "COLONEL KRAUS IS DOWN AND",0
        db "THE ARTIFACT IS YOURS.",0
        db " ",0
        db "ITS SECRET STAYS HIDDEN.",0
        db "FIND ALL 4 DIARY PAGES.",0
        db 0
st_fin_f:
        db "MISSION COMPLETE",0
        db " ",0
        db "KESSLER'S DIARY REVEALS IT:",0
        db "THE ARTIFACT IS A MAP OF",0
        db "THE VALLEY'S TREASURES.",0
        db " ",0
        db "THE END",0
        db 0
st_rel: db "RELICS ",0
st_pag: db "/4   PAGES ",0
st_of:  db "/4",0
