# Genera docs/SPECIFICHE.pdf: specifica tecnica di THE MANOR (da docs/TECHNICAL.md, docs/*.md, sorgenti e analisi di dist/manor.rom)
# Uso: python docs/make_spec_pdf.py
import os
from reportlab.lib.pagesizes import A4
from reportlab.platypus import (BaseDocTemplate, PageTemplate, Frame, Paragraph, Spacer, Table, TableStyle,
                                PageBreak, KeepTogether, Preformatted)
from reportlab.platypus.tableofcontents import TableOfContents
from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle
from reportlab.lib import colors
from reportlab.lib.units import mm

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "SPECIFICHE.pdf")
ACC = colors.HexColor('#7a3b00')
LIGHT = colors.HexColor('#f4e7d3')
GRID = colors.HexColor('#bbbbbb')

st = getSampleStyleSheet()
TITLE = ParagraphStyle('t', parent=st['Title'], fontSize=26, spaceAfter=6, textColor=ACC)
SUB = ParagraphStyle('sub', parent=st['Normal'], alignment=1, fontSize=12, textColor=colors.HexColor('#555555'), spaceAfter=4)
H1 = ParagraphStyle('h1', parent=st['Heading1'], fontSize=16, textColor=ACC, keepWithNext=1, spaceBefore=10, spaceAfter=6)
H2 = ParagraphStyle('h2', parent=st['Heading2'], fontSize=12.5, textColor=ACC, keepWithNext=1, spaceBefore=8, spaceAfter=4)
N = ParagraphStyle('n', parent=st['Normal'], fontSize=9.5, leading=12.5, spaceAfter=4)
C = ParagraphStyle('c', parent=N, fontSize=8.5, leading=11, spaceAfter=0)
CB = ParagraphStyle('cb', parent=C, fontName='Helvetica-Bold')
CODE = ParagraphStyle('code', parent=st['Code'], fontSize=7.8, leading=9.6, leftIndent=4, backColor=colors.HexColor('#f6f6f6'),
                      borderPadding=4, spaceBefore=2, spaceAfter=8)
NOTE = ParagraphStyle('note', parent=N, backColor=colors.HexColor('#fff6e0'), borderColor=colors.HexColor('#e0b060'),
                      borderWidth=0.6, borderPadding=5, spaceBefore=4, spaceAfter=10)
TOC1 = ParagraphStyle('toc1', parent=N, fontSize=10, leading=11.5, leftIndent=0, spaceAfter=1)
TOC2 = ParagraphStyle('toc2', parent=N, fontSize=9, leading=11, leftIndent=14, spaceAfter=0, textColor=colors.HexColor('#444444'))

W = 174 * mm


class Doc(BaseDocTemplate):
    def __init__(self, fn):
        super().__init__(fn, pagesize=A4, leftMargin=18*mm, rightMargin=18*mm, topMargin=18*mm, bottomMargin=16*mm,
                         title="THE MANOR - Specifica tecnica", author="THE MANOR project")
        fr = Frame(self.leftMargin, self.bottomMargin, self.width, self.height, id='f')
        self.addPageTemplates([PageTemplate('p', [fr], onPage=self.deco)])

    def deco(self, cv, doc):
        if doc.page == 1:
            return
        cv.saveState()
        cv.setFont('Helvetica', 7.5)
        cv.setFillColor(colors.HexColor('#777777'))
        cv.drawString(18*mm, 10*mm, "THE MANOR - Specifica tecnica v2.0 (2026-12-26)")
        cv.drawRightString(A4[0]-18*mm, 10*mm, "pag. %d" % doc.page)
        cv.setStrokeColor(GRID)
        cv.line(18*mm, A4[1]-13*mm, A4[0]-18*mm, A4[1]-13*mm)
        cv.restoreState()

    def afterFlowable(self, f):
        if isinstance(f, Paragraph) and f.style.name in ('h1', 'h2'):
            lvl = 0 if f.style.name == 'h1' else 1
            key = 'k%d' % id(f)
            self.canv.bookmarkPage(key)
            self.canv.addOutlineEntry(f.getPlainText(), key, level=lvl, closed=lvl > 0)
            self.notify('TOCEntry', (lvl, f.getPlainText(), self.page, key))


S = []


def h1(t): S.append(Paragraph(t, H1))
def h2(t): S.append(Paragraph(t, H2))
def p(t): S.append(Paragraph(t, N))
def note(t): S.append(Paragraph(t, NOTE))
def code(t): S.append(Preformatted(t.strip('\n'), CODE))


def table(rows, widths, header=True, firstcol=False):
    data = []
    for i, r in enumerate(rows):
        data.append([Paragraph(str(x), CB if (header and i == 0) or (firstcol and j == 0) else C) for j, x in enumerate(r)])
    t = Table(data, colWidths=[w*mm for w in widths], repeatRows=1 if header else 0)
    sty = [('GRID', (0, 0), (-1, -1), 0.4, GRID), ('VALIGN', (0, 0), (-1, -1), 'TOP'),
           ('TOPPADDING', (0, 0), (-1, -1), 2.5), ('BOTTOMPADDING', (0, 0), (-1, -1), 2.5)]
    if header:
        sty.append(('BACKGROUND', (0, 0), (-1, 0), LIGHT))
    if firstcol:
        sty.append(('BACKGROUND', (0, 1 if header else 0), (0, -1), colors.HexColor('#faf3e8')))
    t.setStyle(TableStyle(sty))
    S.append(t)
    S.append(Spacer(1, 6))


def reqs(rows):
    """Tabella di requisiti: (id, testo, verifica)."""
    table([("ID", "Requisito", "Verifica")] + list(rows), [20, 118, 36], firstcol=True)


# ============================================================ copertina
S.append(Spacer(1, 50*mm))
S.append(Paragraph("THE MANOR", TITLE))
S.append(Paragraph("Specifica tecnica e funzionale", SUB))
S.append(Paragraph("Platformer per MSX2+ (V9958) - ROM 512 KB per cartuccia Yamanooto (Konami5 + SCC + flash)", SUB))
S.append(Spacer(1, 18*mm))
table([
    ("Documento", "SPEC-MANOR, versione 2.0 (sostituisce la 1.0 del 18 novembre 2026)"),
    ("Data", "26 dicembre 2026"),
    ("Fonti", "docs/TECHNICAL.md e docs/*.md; sorgenti src/*.asm, tools/*.py, net/server/*.py; "
              "analisi binaria di dist/manor.rom (524 288 byte, build del 26/12/2026)"),
    ("Regola di precedenza", "Dove questo documento e il codice non concordano, vale il codice. Le discrepanze "
                             "trovate durante la stesura sono elencate nel capitolo 15. La colonna Verifica indica <b>come</b> si "
                             "controlla un requisito: per la versione 2.0 si sono letti codice e ROM, e si sono provati in openMSX solo i test citati nel capitolo 15."),
    ("Crediti", "THE MANOR di Nicola Brogelli e Fausto Pracek. Tile, palette, sprite e livelli originali da <i>Il Maniero</i> di Nicola Brogelli (uso autorizzato)."),
], [40, 134], header=False, firstcol=True)
S.append(PageBreak())

toc = TableOfContents()
toc.levelStyles = [TOC1, TOC2]
S.append(Paragraph("Indice", H1.clone('toch', spaceBefore=0)))
S.append(toc)
S.append(PageBreak())

# ============================================================ 1
h1("1. Scopo, ambito e convenzioni")
p("Questo documento trasforma la panoramica tecnica (<b>docs/TECHNICAL.md</b>) in una specifica verificabile: ogni "
  "requisito ha un identificativo, un enunciato preciso e il modo in cui si verifica (test openMSX, ispezione del "
  "codice, analisi della ROM). Copre il prodotto rilasciato (<b>dist/manor.rom</b>), il server dei livelli e gli "
  "strumenti di generazione.")
h2("1.1 Convenzioni")
table([
    ("Termine", "Significato"),
    ("DEVE / NON DEVE", "Requisito obbligatorio; una violazione e' un difetto."),
    ("DOVREBBE", "Raccomandato; ci si puo' discostare con una motivazione documentata."),
    ("PUO'", "Facoltativo."),
    ("Prefissi ID", "HW piattaforma, ROM immagine/segmenti, MEM memoria, VDP video, SPR sprite, TALL livelli alti, "
                    "HUD, IRQ interruzione di linea, GP gameplay, AR armi e oggetti, EN nemici, CO co-op, ED editor, AU audio, "
                    "FMT formati, FL flash, NET rete, SRV server, BLD build/test, COD regole di codice."),
    ("Verifica", "T = test openMSX (src/tests/*.tcl via rt.sh); I = ispezione del codice; R = analisi della ROM; "
                 "M = misura (profilo/timing); H = hardware reale (non ancora eseguita)."),
    ("Numeri", "Esadecimali con prefisso 0x; multi-byte little-endian salvo indicazione; px = pixel; "
               "fotogramma = 1/60 s (NTSC)."),
], [32, 142])

h2("1.2 Descrizione del prodotto")
p("THE MANOR e' un platformer scritto interamente in assembly Z80 (sintassi sjasmplus) con: menu iniziale, campagna di "
  "5 livelli alti (512x512 px: La Torre piu' quattro dalla ROM di <i>Il Maniero</i>) con storia, scorrimento orizzontale e "
  "verticale, scale e corde, due armi, forzieri e boss finale; editor di livelli con prova immediata; due giocatori sulla "
  "stessa macchina o in rete; nemici con proprieta' configurabili; musica ed effetti su SCC; HUD da sala giochi; livelli "
  "condivisi e classifiche via UDP tramite scheda di rete UNAPI e server Python. Per Windows c'e' anche l'editor "
  "<b>Creator</b> (tools/Creator).")

# ============================================================ 2
h1("2. Piattaforma hardware")
reqs([
    ("HW-01", "Il gioco DEVE girare su MSX2+ e MSX turbo R (VDP V9958) con cartuccia Yamanooto (mapper Konami5, SCC, flash).", "T, H"),
    ("HW-02", "Su MSX2 (V9938) l'editor DEVE funzionare con lo scorrimento a passi (fallback); la campagna NON DEVE "
              "partire: il menu campagna mostra \"The campaign needs an MSX2+ / (V9958). Press ESC.\"", "T (t_nov.tcl)"),
    ("HW-03", "Il VDP DEVE essere riconosciuto all'avvio dai bit 5-1 di S#1 (0 = V9938, 2 = V9958) in <b>detect_vdp</b> "
              "(ring.asm); il risultato sta in <b>p_ring</b>.", "I"),
    ("HW-04", "Modo video: SCREEN 5, 256x212 di cui 192 righe usate, 16 colori dalla palette assets/palette.bin "
              "(indice 0 = cielo/trasparente, 1 = contorno, 15 = bianco, 12 = rosso, 11 = oro). Tile 16x16.", "I, T"),
    ("HW-05", "R#5 DEVE avere i bit 1-0 = 1 (valore BIOS 0xEF): con 0xEC le tabelle colore dei piani sprite 8-31 "
              "coincidono con quelle dei piani 0-7.", "I"),
    ("HW-06", "Senza flash Yamanooto il menu DEVE avvisare \"NO FLASH - USE YAMANOOTO ROM\" (v_flash = 0).", "T"),
    ("HW-07", "La rete richiede un'implementazione UNAPI TCP/IP inizializzata prima del gioco (in openMSX: driver "
              "unapinet.rom nello slot A, gioco nello slot B). Se manca: \"No UNAPI card\".", "T (t_pub.tcl)"),
])

# ============================================================ 3
h1("3. Immagine ROM e segmenti")
h2("3.1 Intestazione e formato")
reqs([
    ("ROM-01", "La ROM DEVE essere lunga esattamente 524 288 byte (512 KB = 64 segmenti da 8 KB), riempita con 0xFF. I segmenti 37-62 sono liberi per codice e dati; il 63 non si usa (0x3F mappa l'SCC).", "R"),
    ("ROM-02", "Intestazione MSX a 0x4000: \"AB\", INIT = 0x4010, STATEMENT/DEVICE/TEXT = 0.", "R"),
    ("ROM-03", "Il mapper e' Konami5 (SCC): finestre 8000-9FFF (registro 0x9000, BANKW) e A000-BFFF (registro 0xB000). "
               "La pagina 1 (4000-7FFF) contiene fissi i segmenti 0-1.", "I"),
    ("ROM-04", "I settori flash DEVONO essere allineati a 64 KB (8 segmenti): SET = segmenti 16-23, DRAFT = 24-31.", "I, R"),
    ("ROM-05", "Il build produce <b>src/editor.rom</b> (con menu) e <b>src/editor_test.rom</b> (-DTESTBUILD, "
               "senza menu, per i test). La copia di rilascio e' <b>dist/manor.rom</b>.", "I"),
])
h2("3.2 Mappa dei segmenti (misurata su dist/manor.rom)")
p("Colonna \"Usati\" = byte fino all'ultimo byte diverso da 0xFF (stima: i dati possono contenere 0xFF in coda).")
table([
    ("Seg.", "Finestra", "Contenuto", "Usati / 8192", "Libero"),
    ("0-1", "4000 fissa", "Codice principale: editor.asm e include, palette, tileset.inc", "8192 + 8109", "83 B"),
    ("2", "A000 / 8000", "Nomi dei tile; testi e cartelli della storia, titolo, menu (menu2.asm), ridefinizione tasti (keys.asm)", "7845", "347 B"),
    ("3", "A000", "Motore: swengine, swai, swcam, tall, hud, irq, vscroll, swtab.inc", "8147", "45 B"),
    ("4", "A000", "Sprite hardware eroe/nemici (sprites.bin), eroe 2 a offset 3328, musica/SFX a offset 2048 (AUD)", "4532", "3660 B"),
    ("5", "A000", "Tileset, tile 0-63 (tiles_seg.bin)", "8192", "0"),
    ("6", "A000", "Campagna (campaign.bin): indice + 5 blob livello", "3753", "4439 B"),
    ("7", "A000", "Tileset, tile 64-127 (tiles_seg2.bin)", "8192", "0"),
    ("8", "A000", "Tile 128-135 (tiles_seg3.bin), solo in gioco", "1024", "7168 B"),
    ("9", "-", "Modulo di rete (netpub.asm e gioco online), copiato in RAM a NETRT 0xE400 all'avvio", "1948", "6244 B"),
    ("10-13", "8000", "Frame compilati degli sprite software (swfr10..13.inc, generati)", "8116 / 8095 / 8037 / 8057", "76-155 B"),
    ("14", "8000 / A000", "Font dell'HUD, nome del livello (titolo.asm), bullets.asm con forzieri, piattaforme e boss", "8154", "38 B"),
    ("15", "A000 / 8000", "Classifica (netscore.asm, copiato in REC); da 0x1000: colpo del boss, parcheggio nemici, monete dei nemici, IA, font arcade, dissolvenze, barra del travestimento", "7809", "383 B"),
    ("16", "8000", "Settore SET: record impostazioni di sviluppo (settings_dev.bin, 128 B)", "128", "settore flash"),
    ("17-23", "-", "Resto del settore SET (append dei record)", "0", "settore flash"),
    ("24-31", "8000", "Settore DRAFT (bozza), cancellato nella ROM rilasciata", "0", "settore flash"),
    ("32", "8000", "Riepilogo di fine livello, controllo di raggiungibilita' (swreach), avvisi rari (msg32)", "1825", "6367 B"),
    ("33-35", "8000", "Altri frame compilati: nemici storditi e abbattuti, eroe travestito (swfr33..35.inc)", "7898/8113/5123", "3069 B nel 35"),
    ("36", "A000", "Musica del menu (menumus.asm, menumus.bin)", "1122", "7070 B"),
    ("37-62", "-", "Liberi", "0", "208 KB"),
    ("63", "8000", "Da non usare: il suo numero (0x3F = SCCMAP) mappa l'SCC (registri a 0x9800)", "-", "-"),
], [12, 19, 86, 32, 25])
reqs([
    ("ROM-06", "Se un segmento trabocca (ASSERT in editor.asm) il codice DEVE essere spostato in un segmento libero (32, 36-62), "
               "non accorciato a caso. NON si mette codice nei segmenti 16-31: il gioco li cancella.", "I"),
    ("ROM-07", "Ogni segmento DEVE essere riempito fino a 0x2000 con <b>ds ...,0xFF</b>; il build DEVE fallire se un "
               "segmento supera 8 KB (ASSERT per ogni segmento).", "I"),
])

# ============================================================ 4
h1("4. Modello di memoria")
h2("4.1 Spazio CPU")
table([
    ("Indirizzi", "Contenuto", "Note"),
    ("0000-3FFF", "BIOS principale (pagina 0)", "non modificato"),
    ("4000-7FFF", "Cartuccia, segmenti 0-1", "codice principale, quasi pieno"),
    ("8000-9FFF", "Finestra banco (0x9000)", "di norma SCC (0x3F); flash, frame sprite (10-13, 33-35), codice nei segmenti 2, 14, 15, 32"),
    ("A000-BFFF", "Finestra banco (0xB000)", "segmenti 2-8 (motore 3, sprite 4, tile, campagna), 36"),
    ("C000-FFFF", "RAM", "stack con cima a 0xF380"),
], [28, 60, 86])
h2("4.2 Mappa della RAM (tutti equ nei sorgenti)")
table([
    ("Indirizzo", "Nome", "Dimensione", "Uso"),
    ("0xC000", "MAP", "1536 B", "finestra di gioco/editor: 12 righe x 128 colonne (stride 128)"),
    ("0xC600", "EPT", "16 x 8 B", "record delle proprieta' dei nemici del livello"),
    ("0xC690", "ENP", "8 x 8 B", "proprieta' dei nemici in gioco"),
    ("0xC720 / 0xC738", "HS0 / HS1", "22 B ciascuno", "stato salvato degli eroi in co-op"),
    ("0xC760", "PXV", "160 B", "variabili del motore (libere da +0x9B)"),
    ("0xC764 / 0xC765", "-", "1 B", "input forzati P2 / P1 nella build di test"),
    ("0xC800", "V", "-", "variabili editor/gioco (v_*, p_*)"),
    ("0xC840", "P", "15 B", "parametri del comando VDP"),
    ("0xC900", "FLRT", "-", "routine flash copiate in RAM"),
    ("0xCA00", "ENT", "8 x 8 B", "nemici attivi: tipo (3 = moneta), x(2), y, direzione (bit 0) + stordimento (bit 1-7), sprite, ..."),
    ("0xCC00", "FBUF", "-", "buffer impostazioni; v_flash = FBUF+0xB7, v_unsaved = FBUF+0xB6"),
    ("0xCD00..", "SWO/SWOK/SWX/SWY", "-", "lista oggetti sprite software (frame, x mondo, y; stato per vista)"),
    ("0xCE40..", "bs_* / ENS / PK", "-", "stato del boss; stato dei nemici (16 B) e 4 posti di parcheggio (0xCE90)"),
    ("0xD000", "REC", "2 KB", "record bozza (DR, seq, len, blob, somma); blob del livello da avviare; modulo della classifica"),
    ("0xD800", "BIG", "2048 B", "livello alto intero: 32 righe x 64 colonne"),
    ("0xE000 / 0xE100", "TXBUF / RXBUF", "256 B", "buffer UDP"),
    ("0xE200", "SETREC", "128 B", "copia del record impostazioni"),
    ("0xE280-0xE33F", "-", "3 x 64 B", "anelli dei tasti per il gioco online"),
    ("0xE380..", "r_t, r_it, r_dt", "-", "tempo, oggetti e vite perse per la classifica"),
    ("0xE3A0..", "lb_*, bl_*, wp_*", "-", "ticket; munizioni (E3B0), pistola posseduta (E3B7), colpi (E3B8), rl_mask (E3CC), piattaforme (E3DC)"),
    ("0xE400", "NETRT", "~2 KB", "modulo di rete (da segmento 9)"),
    ("0xEC00-0xED00", "ISRTAB", "257 B", "tabella vettori IM 2, tutti 0xED (I = 0xEC)"),
    ("0xED04", "SFXRAM", "192 B", "copia della tabella degli effetti"),
    ("0xEDC4 / 0xEDD4", "KMAP / KMAP2", "16 B", "tasti dei due giocatori (riga / maschera)"),
    ("0xEDED", "ISRADR", "-", "gestore dell'interruzione di linea"),
], [28, 32, 24, 90])
reqs([
    ("MEM-01", "Il codice che commuta la finestra 8000 DEVE ripristinare il banco SCCMAP (0x3F) prima di restituire il "
               "controllo (l'SCC vive a 0x9800).", "I"),
    ("MEM-02", "Il codice nel segmento 3 si entra solo tramite i trampolini di swspr.asm (<b>sw_tr</b> azzera A, "
               "<b>seg3_tr</b> preserva A). Il codice del segmento 3 NON DEVE chiamare un trampolino: chiama le routine "
               "<b>_i</b> direttamente.", "I"),
    ("MEM-03", "Il blob di un livello alto in REC (oggi al massimo 855 B) NON DEVE sovrapporsi a BIG (0xD800).", "I, R"),
    ("MEM-04", "Il codice copiato in RAM (ISR, routine flash) DEVE essere indipendente dalla posizione (solo salti relativi).", "I"),
])

# ============================================================ 5
h1("5. Video, scorrimento e VRAM")
h2("5.1 Pagine di VRAM (V9958)")
table([
    ("Pagina", "Contenuto"),
    ("0, 1, 2", "Tre viste (triplo buffer): anello di 256 px, righe 0-191 (nei livelli alti anche anello verticale di 192 righe); righe 192-195 specchio della cucitura; righe 196-203 fascia bassa dell'HUD; pagina 0, righe 204-211 fascia alta"),
    ("3", "Master dello sfondo (righe 0-191, tile del livello, stesso anello delle viste) + tileset (192-255)"),
    ("2 riga 192", "Copia della mappa durante la prova (0x16000); area di lavoro sprite (0x17000)"),
], [24, 150])
h2("5.2 Scorrimento orizzontale")
reqs([
    ("VDP-01", "Su V9958 lo scorrimento DEVE essere hardware e a pixel a 60 Hz: R#27 = (8 - cam%8) % 8, "
               "R#26 = ((cam%256) + 7) / 8. La colonna di mondo w sta alla x (w mod 256) dell'anello.", "T (t_ring.tcl)"),
    ("VDP-02", "R#25 MSK DEVE nascondere gli 8 px a sinistra (colonna di ritorno dell'anello).", "I"),
    ("VDP-03", "A ogni fotogramma si DEVONO disegnare solo le colonne che entrano (max 6-7 px), mai l'intero schermo. Le strisce si disegnano ogni 8 px di camera.", "M"),
    ("VDP-04", "Camera a un giocatore: obiettivo x-112, zona morta +-12 px, passo 1-6 px/fotogramma; l'eroe resta fra "
               "x=103 e x=143 dello schermo.", "T (t_cam.tcl)"),
    ("VDP-05", "Su V9938 lo scorrimento DEVE usare passi da 8 px (16 px se l'eroe e' lontano dal centro) con HMMM "
               "asincrona e doppio buffer sulle pagine 0/1 (~10 fotogrammi per passo).", "T"),
    ("VDP-06", "Ogni coppia di byte scritta sulla porta 0x99 nel codice normale DEVE stare fra <b>di</b> e "
               "<b>call vei</b>; si DEVONO usare le primitive esistenti (wrreg, vdp_wait, vdp_cmd, vram_w*).", "I"),
])

# ============================================================ 6
h1("6. Sprite software (triplo buffer)")
p("Gli sprite hardware (8 per riga, 1 colore per riga per sprite) non bastano: 71 degli 84 frame del Maniero hanno 5 "
  "colori in una riga. Su V9958 eroe, giocatore 2 e nemici sono <b>codice Z80 compilato</b> che scrive in VRAM solo i "
  "pixel opachi (circa 16 coppie di indirizzo VRAM per frame).")
reqs([
    ("SPR-01", "Pipeline per fotogramma (swengine.asm): (1) mostra la vista S (R#2 + scroll della sua camera); (2) le "
               "colonne entranti si disegnano nel master e si copiano nella vista D=(S+1)%3; (3) per ogni oggetto "
               "(SWN = 18: 0-7 nemici, 8 giocatore 2, 9 giocatore 1, 10-11 colpi, 12 moneta bonus, 13-16 piattaforme o boss, 17 colpo del boss) si cancella il vecchio rettangolo nella vista E=(S+2)%3 "
               "copiandolo dal master e lo si disegna in D; (4) D si mostra al vblank successivo (sw_show).", "I, T (t_sw*.tcl)"),
    ("SPR-02", "Gli sprite stanno su x pari (2 px per byte). Uno sprite sulla cucitura dell'anello (x&gt;240) o sul confine "
               "di 16 KB (riga 128) si disegna nell'area di lavoro e si copia con LMMM trasparente.", "T (t_wrap.tcl)"),
    ("SPR-03", "Gli oggetti non interamente sullo schermo NON DEVONO essere disegnati.", "I"),
    ("SPR-04", "126 frame generati da tools/gen_swsprites.py (sprite.png + palette.json; ritocchi del Creator in "
               "swsprite_edits.json): eroe e giocatore 2 (cammino, scale, morte, travestimento), soldato/medico/poliziotto "
               "(6+6 frame, stordito, abbattuto), colpi, moneta, piattaforme, boss, frusta, lapide. Il massimo e' 128 (righe "
               "di swtab.inc). I file swfr*.inc e swtab.inc sono generati e NON DEVONO essere modificati a mano.", "I"),
    ("SPR-05", "Budget (misure di novembre): eroe fermo ~2,5 ms, +0,8 ms per oggetto, ciclo ~9 ms con l'eroe e ~12 ms con 4 nemici su 16,7 ms. "
               "Con 8 nemici in vista il fotogramma NON DEVE superare 16,7 ms (altrimenti ottimizzare la cancellazione).", "M (t_perf.tcl)"),
    ("SPR-06", "Il pattern dei frame emessi da gen_swsprites.py e' un contratto con la ISR (IRQ-04) e NON DEVE cambiare "
               "senza aggiornare sw_inframe.", "I"),
])

# ============================================================ 7
h1("7. Livelli alti e scorrimento verticale")
reqs([
    ("TALL-01", "Un livello con h = 32 e' un livello alto: mappa RLE di 64x32 tile decodificata da blob_decode in BIG "
                "(p_tall = 1).", "T (t_tall.tcl)"),
    ("TALL-02", "La logica (fisica, nemici) lavora su MAP, finestra di 12 righe a partire dalla riga p_cr (0..CRMAX = 20), che segue "
                "la camera con 2 righe di isteresi senza ridisegnare: MAP &lt;- BIG e y ribasate. Le modifiche a MAP vanno anche "
                "in BIG (le monete prese restano prese).", "I"),
    ("TALL-03", "L'immagine si disegna da BIG: master e viste sono anelli verticali di 192 righe (riga k nella casella k mod 12). "
                "Quando entra una riga si disegna e si copia solo quella.", "I, T (t_tall.tcl, t_climb*.tcl)"),
    ("TALL-04", "Lo scorrimento verticale DEVE essere continuo: la camera p_camy (0..336) si muove di 1-6 px per fotogramma con zona "
                "morta di 8 px. Costo misurato il 2/12: 60 fotogrammi/s camminando, ~54 sulle scale.", "M (t_vs.tcl)"),
    ("TALL-05", "Con due giocatori la camera sta fra i due e la finestra scorre solo se entrambi restano visibili; altrimenti "
                "chi guida viene bloccato al bordo.", "T (t_tall2.tcl)"),
    ("TALL-06", "Se il livello contiene una chiave, l'uscita funziona solo a chiave raccolta (p_needk).", "T"),
    ("TALL-07", "I livelli alti richiedono V9958 (sprite software + scroll hardware).", "T (t_nov.tcl)"),
    ("TALL-08", "Su V9958 anche i livelli piatti (128x12) si giocano con questo motore, con lo stesso HUD: flat_conv li copia in BIG "
                "(p_flat = 1, camera Y 0-16).", "T (t_flat.tcl)"),
])

# ============================================================ 8
h1("8. HUD e interruzione di linea")
h2("8.1 Disposizione")
table([
    ("Righe", "Contenuto"),
    ("0-7", "HUD alto: 1UP 000000 · HI 000500 · 2UP 000000"),
    ("8-183", "Area di gioco: 176 righe = 11 righe di tile (p_voff = 8, p_vh = 176)"),
    ("184-191", "HUD basso: LIFE (cuori) · AMMO (5 caselle) oppure WHIP · KEY (icona + contatore 2 cifre)"),
], [24, 150])
reqs([
    ("HUD-01", "Le fasce 256x8 DEVONO essere disegnate con il font ridefinito (hudfont.inc, tools/gen_hudfont.py) nel "
               "pagina 0 (righe 204-211 la fascia alta, 196-203 la bassa, questa copiata nelle pagine 1-2) e aggiornate solo dove cambiano.", "I"),
    ("HUD-02", "Punteggi BCD a 3 byte (6 cifre): moneta 10, gemma 50, chiave 100, nemico abbattuto 50, livello 1000, moneta bonus 100, PERFECT 1000. "
               "HI resta per tutta la sessione.", "T (t_coin.tcl, t_tall3.tcl)"),
    ("HUD-03", "Vite: 3 per livello; il cuore da' una vita fino a LIFEMAX = 5; a zero vite game over (ritorno al menu, "
               "punteggi azzerati).", "T (t_tall3.tcl)"),
    ("HUD-04", "AMMO mostra le munizioni (0-5); con la frusta in mano compare WHIP con il suo disegno. In due giocatori l'etichetta "
               "resta AMMO e il cambio d'arma da' un avviso.", "T (t_whiphud.tcl)"),
    ("HUD-05", "Gli avvisi (porta chiusa, forzieri, pagine, reliquiari, armi) compaiono nella fascia bassa per 100 fotogrammi.", "T (t_door.tcl)"),
    ("HUD-06", "Con la divisa addosso, al posto di AMMO / WHIP compaiono COP e una barra del tempo che resta (rossa negli ultimi ~2 s). "
               "In due mostra il travestimento che scade per primo.", "T (t_cstbar.tcl)"),
])
h2("8.2 Interruzione di linea (irq.asm)")
reqs([
    ("IRQ-01", "Nei livelli alti una ISR IM 2 DEVE gestire quattro eventi per fotogramma (tabella isr_ev): riga 8 = scroll X/Y e pagina "
               "del gioco; cucitura dell'anello (facoltativo); riga 184 = HUD basso; riga 191 = HUD alto del fotogramma dopo. "
               "R#19 si confronta con riga + R#23. Costanti LTOP = 5, LBOT = 181. Solo IE1 attivo; IE0 spento, il vblank si "
               "legge a polling da S#0.", "T (t_lat.tcl, t_frames.tcl)"),
    ("IRQ-02", "La ISR e' attivata da irq_start in play_init e disattivata da irq_stop in play_end; fuori dai livelli "
               "alti le interruzioni restano disabilitate.", "I"),
    ("IRQ-03", "vdp_wait imposta R#15 = 2 una volta sola; la ISR, dopo aver letto S#1, DEVE ripristinare R#15 dal valore "
               "in <b>vdp_r15</b>.", "I"),
    ("IRQ-04", "Se il PC interrotto e' fra i due out di una coppia nei frame compilati (sw_inframe riconosce "
               "ld a,e / add a,N / ld e,a / out (0x99),a / ld a,d / adc a,0 / ld d,a / out (0x99),a), la ISR DEVE "
               "azzerare il latch leggendo S#0, memorizzare il flag vblank in <b>isr_vb</b> (onorato da sw_vwait) e "
               "rimandare il primo byte (E) all'uscita.", "I, T"),
    ("IRQ-05", "La tabella vettori DEVE essere di 257 byte tutti uguali (0xED) perche' su hardware reale il byte di "
               "vettore viene dal bus dati.", "I, H"),
    ("IRQ-06", "Prestazione di riferimento (novembre): 8 s di corsa (t_frames.tcl) &gt;= 371 fotogrammi (erano 307 con la ricopia "
               "delle fasce).", "M"),
])

# ============================================================ 9
h1("9. Gameplay")
h2("9.1 Menu e flusso")
table([
    ("Schermata", "Voci / testi (inglese)", "Comportamento"),
    ("Menu iniziale", "PLAY (1 PLAYER, 2 PLAYERS) · ONLINE (PLAY ONLINE, SERVER LEVELS, NETWORK SETTINGS) · CREATE LEVELS · "
                      "OPTIONS (REDEFINE KEYS, MUSIC, SOUND FX)", "SU/GIU' sceglie, INVIO o SPAZIO conferma, ESC o BACK torna "
                      "indietro; musica propria, punteggi in alto"),
    ("Campagna", "CAMPAIGN - 5 LEVELS · [X] = cleared · LOCKED: CLEAR PREV.",
     "SU/GIU', INVIO gioca, TAB classifica, ESC indietro; progressi in flash"),
    ("Storia", "introduzione, CHAPTER n + titolo + obiettivo, finale", "testo battuto a macchina; un tasto lo completa"),
    ("Riepilogo", "STAGE n CLEAR! · COINS · BONUS COIN · ENEMIES · CHESTS · DIARY PAGE · RELIC · LIVES LOST · PERFECT!",
     "poi LEVEL CLEARED!, invio del risultato e classifica"),
    ("Online", "ONLINE - 2 PLAYERS · ROOM n", "SX/DX sceglie la stanza; l'host sceglie il livello"),
    ("Livelli server", "SERVER LEVELS page N", "6 per pagina; SX/DX pagina; INVIO scarica e gioca"),
    ("Impostazioni", "Server, Port, User, Key, Network (DHCP / STATIC), IP, Netmask, Gateway, DNS", "INVIO salva un nuovo record in flash"),
    ("Editor", "vedi capitolo 11", "T prova, U pubblica, D sfoglia"),
], [28, 84, 62])
reqs([
    ("GP-01", "Tutto il testo a schermo DEVE essere in inglese (commenti e documentazione possono essere in italiano).", "I"),
    ("GP-02", "La campagna contiene 5 livelli alti nell'ordine La Torre, Cellar, Cellar II, Great Hall, Tower (cp_n = 5, massimo 9 "
              "cartelli di capitolo). Un livello si gioca solo se il precedente e' superato; il progresso e' una maschera di bit nel "
              "record impostazioni (offset 0x52) e ogni vittoria aggiunge un record.", "R, T (t_progress.tcl, t_gate.tcl)"),
    ("GP-05", "Cartello, musica e finale DEVONO corrispondere al livello giocato e il finale DEVE seguire la sconfitta del boss. "
              "Il finale segue l'ultimo livello (cp_n-1).", "T (t_finale.tcl)"),
    ("GP-06", "I comandi da tastiera dei due giocatori DEVONO essere ridefinibili (OPTIONS &gt; REDEFINE KEYS) e salvati in flash; i "
              "joystick restano fissi.", "T (t_keys.tcl)"),
])
h2("9.2 Fisica (play.asm, virgola fissa 8.8 px/fotogramma)")
table([
    ("Costante", "Valore", "Significato"),
    ("GRAV", "0x0030 (0,1875)", "gravita' per fotogramma (in acqua 0x0010)"),
    ("MAXFALL", "4 px/f", "velocita' massima di caduta (in acqua 1 px/f)"),
    ("JUMPV", "0xFC60 (-3,625)", "velocita' iniziale del salto; rilasciando il tasto vy viene limitata a -2 (salto variabile)"),
    ("Apice", "~33 px / 20 f", "altezza massima a tasto premuto: si sale su un gradino di 2 tile, non di 3; salto minimo ~14 px"),
    ("SPRINGV", "0xF900 (-7)", "spinta della molla"),
    ("ACC / VMAX", "0,1875 / 1,5 px/f", "accelerazione e velocita' orizzontale massima"),
    ("Terreni lenti", "75% / 50%", "legno 1,125 px/f, erba e acqua 0,75 px/f (lim_x in bullets.asm)"),
    ("Scala, corda", "+-1 px/f", "su/giu'; salto dalla scala vy = -3; nuoto vy = -2,5"),
    ("Hitbox x", "bordo destro x+12", "collisioni orizzontali con i tile; con una chiave il portone si apre (try_door)"),
], [28, 34, 112])
reqs([
    ("GP-03", "Il modello di raggiungibilita' (swreach.asm in src, tools/make_levels.py offline) DEVE usare gli stessi "
              "limiti della fisica: salto di buche fino a 3-4 celle, gradini fino a 2 righe, scale (la cima di una scala "
              "e' un appoggio), molle, piattaforme a senso unico, urto della testa contro i soffitti.", "T (t_reach.tcl)"),
    ("GP-04", "Le chiavi nei livelli stanno a y piattaforma + 1; esiste sempre un percorso partenza -&gt; chiave -&gt; uscita.", "I (Creator, scheda Verifica)"),
])
h2("9.3 Armi, oggetti e forzieri")
reqs([
    ("AR-01", "Si parte con la sola <b>frusta</b> (~28 px, 14 fotogrammi, nessuna munizione). La <b>pistola</b> sta nel forziere T_CHGUN, "
              "passa da un livello all'altro e si perde morendo: resta a terra dove l'eroe e' caduto. Si azzera al game over.", "T (t_gun.tcl)"),
    ("AR-02", "Pistola: un colpo in volo per giocatore, gittata 96 px, riserva comune massima 5 (si parte da 3), +1 ogni 5 monete.",
              "T (t_shoot.tcl)"),
    ("AR-03", "Il tasto azione (N / X / pulsante B) apre porte e forzieri; se non c'e' niente da aprire cambia arma (joystick: GIU' + B).", "T"),
    ("AR-04", "L'uscita dei livelli si apre col tasto azione e, se il livello ha una chiave, solo a chiave raccolta; altrimenti "
              "THE DOOR IS LOCKED!", "T (t_door.tcl)"),
    ("AR-05", "Forzieri larghi 2 tile e tutti uguali: casuale, munizioni, vita, tesoro (+500), pistola, esca (costa una vita), "
              "reliquiario (+1000).", "T (t_chest.tcl)"),
    ("AR-06", "Una pagina del diario (+500) e un reliquiario nei livelli 2-5; con le 4 pagine il finale cambia testo.", "T (t_page.tcl, t_relic.tcl)"),
    ("AR-07", "Raccolte tutte le monete compare la moneta bonus (+100); con la bonus e nessuna vita persa il riepilogo da' PERFECT +1000.",
              "T (t_bonus.tcl, t_summary.tcl)"),
    ("AR-08", "La divisa (T_UNIF) nasconde l'eroe a nemici e boss per ~10 s; si perde attaccando, morendo o a fine livello.", "T"),
    ("AR-09", "Leve e cancelli (un solo gruppo), piattaforme mobili (massimo 2), blocchi che crollano, molle, checkpoint che cambia colore.",
              "T (t_lever.tcl, t_plat.tcl, t_chkon.tcl)"),
])
h2("9.4 Nemici e boss")
reqs([
    ("EN-01", "Massimo E_MAX = 8 nemici attivi (ENT) e 16 record di proprieta' per livello.", "I"),
    ("EN-02", "Comportamenti: 0 pattuglia, 1 dormiglione, 2 inseguitore (allerta a velocita' doppia), 3 pauroso, 4 sentinella (da' "
              "l'allarme), 5 scalatore, 6 capo, 7 seguace; 255 = posizione della moneta bonus. Velocita' 1-3; raggio in tile (0 = "
              "illimitato); vita 1-3; rilevamento 1-15 tile; sprite 0 = del tipo, 1 soldato, 2 medico, 3 poliziotto.",
              "T (t_ai.tcl, t_climber.tcl, t_props.tcl)"),
    ("EN-03", "Nei livelli alti un nemico che esce dalla finestra si parcheggia (4 posti) e rientra dov'era; gli abbattuti non "
              "rinascono. A posti finiti riparte dalla posizione iniziale.", "T (t_park.tcl)"),
    ("EN-04", "Il primo balzo stordisce il nemico per ~2 s (innocuo); un secondo balzo, dopo 40 fotogrammi, gli toglie una vita. "
              "Proiettile e frusta colpiscono subito.", "T (t_stun.tcl)"),
    ("EN-05", "Il nemico abbattuto lascia una moneta (+10) che scade dopo 510 fotogrammi; vale per la munizione ogni 5 monete.", "T (t_shootkill.tcl)"),
    ("EN-06", "Boss (T_BOSS, livello 5): sprite 32x32, 8 punti vita, 3 fasi, spara nelle fasi 2-3; +200 a colpo, +5000 e vittoria "
              "alla sconfitta; una munizione ogni ~4 s a chi e' a secco. Il livello non ha porta.", "T (t_boss.tcl, t_bshot.tcl)"),
])
h2("9.5 Due giocatori (coop.asm, swcam.asm)")
table([
    ("", "Giocatore 1", "Giocatore 2"),
    ("Movimento", "frecce oppure joystick 1", "joystick 2 oppure A/D, W/S (scale)"),
    ("Salto", "SPAZIO / pulsante A", "Z / pulsante A"),
    ("Azione", "N / pulsante B", "X / pulsante B"),
    ("Arma", "M / pulsante B", "C / pulsante B"),
], [28, 73, 73])
reqs([
    ("CO-01", "Condivisi: monete, chiavi, nemici uccisi, checkpoint, portale, ESC. Separati: posizione, velocita', salto, "
              "vita. Gli eroi non collidono fra loro.", "T (t_coop.tcl)"),
    ("CO-02", "Camera di gruppo: la camera sta fra max(x)-240 e min(x) (ancora = punto medio); muri invisibili a cam e "
              "cam+240. Se un eroe e' morto la camera segue l'altro.", "T"),
    ("CO-03", "Morte: rinascita dopo 76 fotogrammi (43 se si cade nel vuoto) accanto all'altro eroe, con 60 fotogrammi di invulnerabilita'; se sono morti entrambi si riparte dall'ultimo "
              "checkpoint (camera inclusa).", "T (t_coop2.tcl)"),
    ("CO-04", "Ogni eroe ha un blocco di salvataggio di 22 byte (HS0/HS1); play_2p carica/esegue/salva a turno. Con un "
              "giocatore il comportamento DEVE essere identico alla versione a un giocatore.", "T"),
    ("CO-05", "Byte di input nel formato di v_k8: b7 destra, b4 sinistra, b5 su, b6 giu', b0 salto, b2 azione, b3 "
              "arma; b1 = ESC nel gioco online.", "I"),
])
h2("9.6 Gioco online (netonline.asm)")
reqs([
    ("CO-06", "Due MSX nella stessa stanza (1-9) simulano tutto in lockstep con 5 fotogrammi di ritardo e si scambiano solo i tasti "
              "attraverso il server. Il primo entrato e' l'host: sceglie il livello e comanda l'eroe 1.", "T (t_online.tcl, run_online.sh)"),
    ("CO-07", "La simulazione DEVE restare deterministica (nessun numero casuale non sincronizzato).", "T"),
    ("CO-08", "Se il partner sparisce per ~10 s compare \"Connection lost - ENTER\". Non c'e' rientro automatico.", "T"),
])

# ============================================================ 10
h1("10. Audio (SCC)")
reqs([
    ("AU-01", "Registri SCC con banco 0x3F in 0x9000: onde 0x9800-0x987F, frequenze 0x9880, volumi 0x988A, abilitazione 0x988F.", "I"),
    ("AU-02", "Canali: 1 melodia (quadra), 2 basso (triangolo), 3 arpeggio (impulso 25%), 4 effetti.", "T (t_audio.tcl)"),
    ("AU-03", "Quattro brani da 64 righe, scelti da (cp_sel-1) &amp; 3; dati nel segmento 4 a offset 2048 (tools/gen_music.py). Il menu ha "
              "un brano proprio (segmento 36, ~35 s in loop). MUSIC e SOUND FX si spengono da OPTIONS.", "T"),
    ("AU-04", "Effetti: SFX_JUMP 0, SFX_COIN 1, SFX_STOMP 3, SFX_HIT 4, SFX_DIE 5, SFX_WIN 6, SFX_KEY 10, SFX_CHEST 12, SFX_TALLY 15 "
              "(frusta), SFX_PERF 16, SFX_ALARM 21; si lanciano con <b>ld a,SFX_x / call sfx_a</b>.", "I"),
    ("AU-05", "snd_tick DEVE essere chiamato una volta per fotogramma, dopo il vblank.", "I"),
])

# ============================================================ 11
h1("11. Editor di livelli")
table([
    ("Tasto", "Funzione"),
    ("Frecce / SPAZIO / X o DEL", "muovi cursore / piazza tile / cancella"),
    (", e . / P / TAB", "tile precedente/successivo / prendi tile / elenco blocchi"),
    ("INVIO su un nemico", "proprieta' del nemico (comportamento, velocita', raggio, vita, rilevamento, sprite)"),
    ("T", "prova (la bozza si salva prima); a portale raggiunto \"Cleared! Validated\""),
    ("S / L", "salva bozza in flash / ricarica bozza"),
    ("C", "controllo raggiungibilita' di monete e uscita"),
    ("SELECT", "nuovo livello, con conferma entro ~3 s (cancella la bozza)"),
    ("U / D / N", "pubblica (chiede il nome) / sfoglia server / impostazioni di rete"),
    ("F1", "menu (salva prima la bozza)"),
    ("V", "valida senza giocare: SOLO con DEVBUILD equ 1"),
], [48, 126])
reqs([
    ("ED-01", "Un livello DEVE contenere almeno partenza e portale per essere provato e pubblicato.", "T"),
    ("ED-02", "Il flag <b>val</b> vale 1 solo se il livello e' stato superato e non piu' modificato; qualsiasi modifica "
              "della mappa lo azzera. U con val = 0 mostra \"Clear it first\".", "T (t_pub.tcl)"),
    ("ED-03", "A pubblicazione riuscita (\"Published id N\") il settore DRAFT DEVE essere cancellato e val azzerato.", "T"),
    ("ED-04", "DEVBUILD (tasto V) DEVE valere 1 solo nella build di test (-DTESTBUILD); la ROM di rilascio NON DEVE "
              "contenere do_devvalid ne' il messaggio \"Validated (DEV)\".", "I, R, T (t_vkey.tcl)"),
])

# ============================================================ 12
h1("12. Formati dei dati")
h2("12.1 Blob livello v1 (docs/LEVEL.md)")
code("""
off  campo       descrizione
00   'L','V'     magic
02   ver         1
03   w           colonne (1-255; 128 normali, 64 alti)
04   h           righe (1-16); 32 = livello alto (RLE di 64x32)
05   start_x     colonna di partenza
06   start_y     riga di partenza
07   theme       0 prato, 1 caverna, 2 castello
08   title[16]   ASCII, riempito con 0
18   n_ent       numero di record nemici (<= 16)
19   ent[n]*8    col, riga, comportamento, velocita', raggio, vita, rilevamento, sprite
..   mappa RLE   byte < 0x80 = tile singolo; 0x80|tile, n (2-255) = ripetizione
-2   crc16       CRC16-CCITT-FALSE (init 0xFFFF, poly 0x1021) dei byte precedenti, LE
""")
reqs([
    ("FMT-01", "La mappa RLE decodificata DEVE produrre esattamente w*h tile (2048 per un livello alto).", "R"),
    ("FMT-02", "Tile id 0-127 (RLE a 7 bit); il tileset ne definisce 136 (T_COUNT = 136): quelli da 128 in su nascono solo in gioco e NON DEVONO stare nei livelli; il motore ne regge 144.", "I, R"),
    ("FMT-03", "Il blob NON DEVE superare 4096 byte (MAX_SIZE del server); caso peggiore 128x12 = 1536 B di mappa.", "I"),
])
h2("12.2 Indice della campagna (segmento 6, verificato sulla ROM)")
code("""
00       count (= 5)
01+20*k  off2 (LE, dall'inizio del segmento), len2, title[16]
""")
table([
    ("#", "Titolo", "Offset", "Byte", "Partenza", "Nemici (col,riga,sprite,IA)", "Tile distinti"),
    ("1", "La Torre", "0x0065", "735", "(1,30)", "(28,21,3,0) (25,30,1,0) (23,13,2,1) (14,7,1,0)", "34"),
    ("2", "Cellar", "0x0344", "855", "(2,30)", "(15,30,3,6) (18,30,2,7)", "40"),
    ("3", "Cellar II", "0x069B", "787", "(4,5)", "(15,9,1,0) (23,16,1,0) (22,30,1,0) (9,30,1,3) (13,20,1,3) (4,14,1,3)", "32"),
    ("4", "Great Hall", "0x09AE", "764", "(2,29)", "(13,11,3,0) (16,23,2,0) (19,29,3,0)", "35"),
    ("5", "Tower", "0x0CAA", "511", "(2,29)", "(15,17,1,0) (18,29,3,0) + boss", "25"),
], [7, 22, 16, 12, 17, 78, 22])
p("Tutti i blob sono 64x32, hanno CRC valido e decodificano 2048 tile; theme 0. Nel livello 1 un record 255 in (20,28) indica la moneta "
  "bonus. I livelli sono ritoccati col Creator: <b>make_levels.py non li riproduce piu' e non va rilanciato</b>.")
h2("12.3 Record impostazioni (settore SET, 128 byte, l'ultimo valido vince)")
code("""
00 'N','S'  02 seq  03 flags (bit0 = IP statico)  04 ip_local[4]  08 netmask[4]  0C gateway[4]
10 dns[4]  14 server_ip[4]  18 server_port[2]  1A server_host[28]  36 user[12]  42 key[16]
52 progressi campagna[2]  54 tasti giocatore 1[16]  64 marcatore ('K', 'L', 'M')
65 tasti giocatore 2[16]  75 MUSIC  76 SOUND FX  77 riservato  7F checksum (somma dei 128 byte = 0)
""")
h2("12.4 Record bozza (settore DRAFT)")
code("""
00 'D','R'  02 seq  03 len[2]  05 blob[len] (formato v1 con CRC)  .. val[1]  .. checksum[1] (somma = 0)
Il record successivo parte all'indirizzo allineato a 16 byte; si legge l'ultimo valido.
""")
reqs([
    ("FL-01", "Il settore SET si scrive in append (512 versioni) e si cancella solo quando e' pieno.", "T (t_netset.tcl)"),
    ("FL-02", "Il settore DRAFT si cancella dopo la pubblicazione, con SELECT confermato o quando e' pieno.", "T (t_save.tcl, t_persist.tcl)"),
    ("FL-03", "I livelli scaricati dal server stanno solo in RAM e NON DEVONO toccare la bozza.", "T (t_browse.tcl)"),
    ("FL-04", "Dopo ogni accesso alla flash nella finestra 8000 il banco DEVE tornare a SCCMAP.", "I"),
])

# ============================================================ 13
h1("13. Rete e server dei livelli")
h2("13.1 Protocollo UDP (porta 9100)")
code("""
01 LIST   : 01 rid page                     -> 81 rid status total2 page count rec[count]
            rec (22 B) = id2 size2 title16 rating1 flags1
02 GET    : 02 rid id2 off2 maxlen          -> 82 rid status id2 off2 total2 len data[len]
03 PUTBEG : 03 rid user12 key16 title16 size2 -> 83 rid status upid
04 PUTCHK : 04 rid upid off2 len data[len]  -> 84 rid status
05 PUTEND : 05 rid upid                     -> 85 rid status newid2
10 JOIN   : 10 rid room                     -> 90 rid status slot nplayers
11 INPUT  : 11 room slot frame2 n in[n]     -> inoltrato all'altro: 93 slot frame2 n in[n]
12 PING   : 12 rid payload                  -> 92 rid payload
22 START  : 22 rid user12 key16 level2 cat1 room1 -> A2 rid status ticket4
20 SCORE  : 20 rid user12 key16 level2 cat1 room1 hz1 frames2 items1 deaths1 ticket4
                                            -> A0 rid status rank2 total2 points2 newbest1
21 TOP    : 21 rid level2 cat1 page1        -> A1 rid status total2 count1 record[count] (19 B)
status: 0 ok, 1 auth, 2 formato, 3 troppo grande, 4 upload sconosciuto, 5 offset fuori sequenza,
        6 livello inesistente, 7 limite utente, 8 stanza piena, 9 richiesta errata,
        10 titolo gia' presente, 11 partita troppo breve, 12 ticket non valido,
        13 tempo non coerente con l'orologio
""")
reqs([
    ("NET-01", "Il client usa UNAPI TCP/IP (EXTBIO); il campo Server accetta un nome DNS o un IP decimale "
               "(\"DNS failed\", \"UDP open failed\" in caso di errore).", "T"),
    ("NET-02", "Con IP statico il client chiama TCPIP_CONFIG_AUTOIP (25, B=1 C=0) e TCPIP_CONFIG_IP (26) per IP, "
               "maschera, gateway e DNS; ERR_NOT_IMP si ignora.", "I"),
    ("NET-03", "Errori in browse: \"No levels\", \"Level too big\", \"Unsupported format\", \"Server error\".", "T"),
    ("SRV-01", "Il server (Python 3, solo libreria standard) DEVE rifiutare blob senza magic LV o con CRC errato "
               "(status 2), oltre 4096 B (3) o oltre 50 livelli per utente (7); upload scaduti dopo 60 s.", "T (selftest.py)"),
    ("SRV-02", "LIST restituisce pagine da 6 record. Alla prima partenza il server crea store/ con i 5 livelli della campagna "
               "e l'utente testuser / TESTKEY-0123456.", "T"),
    ("SRV-05", "Classifiche per livello, separate per soli e coppie: punti = max(0, 5000 + 100 per oggetto - 400 per vita persa - 5 "
               "al secondo). Il tempo e' certificato da un ticket monouso confrontato con l'orologio del server.", "T (selftest.py, t_score.tcl)"),
    ("SRV-06", "CAMPAIGN_LEVELS del server DEVE essere uguale a cp_n del gioco. ", "T (selftest.py)"),
    ("SRV-03", "La chiave viaggia in chiaro: il server NON DEVE essere esposto pubblicamente finche' non c'e' un "
               "challenge-response.", "-"),
    ("SRV-04", "(Futuro) la pubblicazione DOVREBBE essere validata lato server rigiocando un replay degli input con "
               "lo stesso motore deterministico.", "-"),
])

# ============================================================ 14
h1("14. Build, test e regole di sviluppo")
reqs([
    ("BLD-01", "Build: <b>sh src/build.sh</b> (sjasmplus). Dopo ogni modifica a src/ la ROM di rilascio DEVE "
               "essere copiata in dist/manor.rom.", "I"),
    ("BLD-02", "I test si eseguono SEMPRE con <b>sh src/tests/rt.sh &lt;machine&gt; &lt;script&gt;</b> dalla radice "
               "(cancella l'immagine flash persistente di openMSX). Mai due batch in parallelo.", "-"),
    ("BLD-03", "Test minimi dopo ogni modifica: t_tall.tcl, t_tall2.tcl, t_tall3.tcl; per il motore anche t_play.tcl.", "T"),
    ("BLD-04", "Gli strumenti (Python 3 + Pillow) e i file generati sono versionati; i file generati si rigenerano con "
               "il loro strumento, non si modificano a mano.", "I"),
    ("BLD-05", "I simboli si rigenerano con <b>sjasmplus --sym=file editor.asm</b> (RESB/.sym possono essere vecchi).", "-"),
    ("COD-01", "Nuovo codice nei segmenti 32 e 36-62 (ingresso con fx32 o simili); pagina 1 e segmento 3 solo per il codice "
               "di ogni fotogramma.", "I"),
    ("COD-02", "Nelle routine lunghe usare <b>jp</b> (JR fuori portata e' l'errore piu' frequente); nel codice "
               "copiato in RAM solo salti relativi.", "I"),
    ("COD-03", "Attenzione ai registri sporcati: sw_tr azzera A; in 2P hero_save(p_cur) e' sbagliato perche' il blocco "
               "attivo e' quello del leader.", "I"),
    ("COD-04", "I test in openMSX non provano i tempi dell'hardware reale (flash, comandi VDP, vettore IM 2): ogni "
               "rilascio DOVREBBE essere provato su hardware prima di dichiararlo stabile.", "H"),
    ("COD-05", "Per i controlli dipendenti dal tempo (screenshot, after time) prendere piu' campioni.", "-"),
])

# ============================================================ 15
h1("15. Esito dell'analisi della ROM e discrepanze")
p("Controlli eseguiti il 26/12/2026 su dist/manor.rom: dimensione, intestazione, occupazione per segmento, indice e blob della "
  "campagna (CRC e decodifica RLE), record impostazioni (checksum = 0), settori flash. D1-D5 e D8 sono state corrette lo stesso giorno e "
  "provate in openMSX (t_finale.tcl sui 5 livelli, t_vkey.tcl) e con selftest.py; t_tall, t_tall2 e t_tall3 danno gli stessi "
  "risultati di prima.")
table([
    ("#", "Osservazione", "Stato"),
    ("D1", "Il finale partiva dopo il livello 4 (Great Hall) invece che dopo il boss, nel livello 5 (Tower).", "Corretto: confronto con cp_n-1"),
    ("D2", "Cartelli dei capitoli e musica sfasati di uno dopo l'inserimento di La Torre.", "Corretto: cartello THE OLD TOWER; brano (cp_sel-1) &amp; 3"),
    ("D3", "Il menu della campagna diceva CAMPAIGN - 4 LEVELS.", "Corretto: il numero viene da cp_n"),
    ("D4", "levelserver.py aveva CAMPAIGN_LEVELS = 4: niente classifica per Tower.", "Corretto: 5, in net/server e dist"),
    ("D5", "DEVBUILD valeva 1 anche nella ROM di rilascio.", "Corretto: solo con -DTESTBUILD"),
    ("D6", "Il forziere con la pistola c'e' solo nei livelli 2, 4 e 5; la regola decisa era uno per livello.", "<b>Aperta</b>: aggiungerlo a 1 e 3 o cambiare la regola"),
    ("D7", "Il segmento 16 contiene il record di sviluppo (server \"localhost\", porta 9100, testuser / TESTKEY-0123456).",
           "<b>Aperta</b>: da sostituire prima di un rilascio pubblico"),
    ("D8", "Il risultato partiva solo alla chiusura del riepilogo: chi ci restava piu' di ~8 s si vedeva respingere la corsa (stato 13).",
           "Corretto: invio prima del riepilogo"),
], [9, 105, 60])

# ============================================================ 16
h1("16. Punti aperti e criteri di accettazione")
h2("16.1 Punti aperti")
table([
    ("Area", "Stato", "Criterio di chiusura"),
    ("Campagna", "5 livelli su 9", "Livelli 6-9 con testi e musica"),
    ("Bot di prova", "Ha completato solo Tower, prima dei ritocchi col Creator", "t_campbot.tcl completa tutti i livelli attuali"),
    ("Boss", "Arena non su misura; co-op non provata", "Scontro provato in due giocatori"),
    ("Modalita' e menu", "Mancano turni, attract, BEST 5 locale, vita extra a punteggio", "-"),
    ("Riepilogo", "Mancano bonus tempo e conteggio animato", "-"),
    ("Gioco online", "Provato solo fra due openMSX sullo stesso PC; nessun rientro", "Partita completa via internet"),
    ("Hardware reale", "Nessuna prova completa documentata. issue1.0.jpg mostra \"Sending your score...\": problema da descrivere",
                       "Campagna giocata su MSX2+ reale con Yamanooto e scheda UNAPI"),
    ("Sicurezza server", "Chiave in chiaro, nessun replay", "Challenge-response + validazione replay (SRV-04)"),
    ("Nemici", "Manca l'operaio; JUMPER e TELEPORTER disattivi anche nell'originale", "-"),
], [28, 70, 76])
h2("16.2 Criteri di accettazione del rilascio")
table([
    ("#", "Criterio"),
    ("A1", "Build senza errori; editor.rom = 524 288 byte; copia in dist/manor.rom."),
    ("A2", "t_tall.tcl, t_tall2.tcl, t_tall3.tcl, t_play.tcl, t_coop.tcl, t_menu.tcl verdi (via rt.sh, flash cancellata)."),
    ("A3", "t_frames.tcl: almeno 371 fotogrammi in 8 s di corsa in un livello alto; nessun glitch dell'HUD."),
    ("A4", "I 5 livelli della campagna superano la verifica del Creator (raggiungibilita' + pianificatore)."),
    ("A5", "Pubblica e scarica un livello contro levelserver.py locale (PROVA_RETE.md, passi 1-5)."),
    ("A6", "Nessuna stringa a schermo non in inglese; nessun file generato modificato a mano."),
    ("A7", "Discrepanze aperte D6 e D7 (capitolo 15) chiuse o accettate per iscritto."),
], [10, 164])

doc = Doc(OUT)
doc.multiBuild(S)
print("scritto", OUT)
