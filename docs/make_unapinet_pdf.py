# Genera docs/UNAPINET.pdf: analisi della ROM dist/unapinet.rom (driver MSX-UNAPI TCP/IP sopra il bridge openMSX UnapiNet)
# Uso: python docs/make_unapinet_pdf.py
import os
import hashlib
from reportlab.lib.pagesizes import A4
from reportlab.platypus import (BaseDocTemplate, PageTemplate, Frame, Paragraph, Spacer, Table, TableStyle,
                                PageBreak, Preformatted)
from reportlab.platypus.tableofcontents import TableOfContents
from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle
from reportlab.lib import colors
from reportlab.lib.units import mm

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
ROM = os.path.join(ROOT, "dist", "unapinet.rom")
OUT = os.path.join(HERE, "UNAPINET.pdf")
ACC = colors.HexColor('#1f4e79')
LIGHT = colors.HexColor('#dde8f3')
GRID = colors.HexColor('#bbbbbb')

st = getSampleStyleSheet()
TITLE = ParagraphStyle('t', parent=st['Title'], fontSize=24, spaceAfter=6, textColor=ACC)
SUB = ParagraphStyle('sub', parent=st['Normal'], alignment=1, fontSize=12, textColor=colors.HexColor('#555555'), spaceAfter=4)
H1 = ParagraphStyle('h1', parent=st['Heading1'], fontSize=16, textColor=ACC, spaceBefore=10, spaceAfter=6)
H2 = ParagraphStyle('h2', parent=st['Heading2'], fontSize=12.5, textColor=ACC, spaceBefore=8, spaceAfter=4)
N = ParagraphStyle('n', parent=st['Normal'], fontSize=9.5, leading=12.5, spaceAfter=4)
C = ParagraphStyle('c', parent=N, fontSize=8.5, leading=11, spaceAfter=0)
CB = ParagraphStyle('cb', parent=C, fontName='Helvetica-Bold')
CODE = ParagraphStyle('code', parent=st['Code'], fontSize=7.8, leading=9.6, backColor=colors.HexColor('#f6f6f6'),
                      borderPadding=4, spaceBefore=2, spaceAfter=8)
NOTE = ParagraphStyle('note', parent=N, backColor=colors.HexColor('#eef4fb'), borderColor=colors.HexColor('#7aa6d6'),
                      borderWidth=0.6, borderPadding=5, spaceBefore=4, spaceAfter=10)
TOC1 = ParagraphStyle('toc1', parent=N, fontSize=10, leftIndent=0, spaceAfter=1)
TOC2 = ParagraphStyle('toc2', parent=N, fontSize=9, leftIndent=14, spaceAfter=0, textColor=colors.HexColor('#444444'))


class Doc(BaseDocTemplate):
    def __init__(self, fn):
        super().__init__(fn, pagesize=A4, leftMargin=18*mm, rightMargin=18*mm, topMargin=18*mm, bottomMargin=16*mm,
                         title="unapinet.rom - Analisi del driver UNAPI TCP/IP", author="IL MANIERO project")
        fr = Frame(self.leftMargin, self.bottomMargin, self.width, self.height, id='f')
        self.addPageTemplates([PageTemplate('p', [fr], onPage=self.deco)])

    def deco(self, cv, doc):
        if doc.page == 1:
            return
        cv.saveState()
        cv.setFont('Helvetica', 7.5)
        cv.setFillColor(colors.HexColor('#777777'))
        cv.drawString(18*mm, 10*mm, "unapinet.rom - analisi del driver UNAPI TCP/IP (2026-11-18)")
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
    t.setStyle(TableStyle(sty))
    S.append(t)
    S.append(Spacer(1, 6))


# ------------------------------------------------------------ dati ricavati dal file
rom = open(ROM, 'rb').read()
used = len(rom.rstrip(b'\xff'))
sha = hashlib.sha256(rom).hexdigest()
md5 = hashlib.md5(rom).hexdigest()
init_addr = rom[2] | (rom[3] << 8)

# ------------------------------------------------------------ copertina
S.append(Spacer(1, 50*mm))
S.append(Paragraph("unapinet.rom", TITLE))
S.append(Paragraph("Analisi del driver MSX-UNAPI <b>TCP/IP</b> per il bridge di rete openMSX <i>UnapiNet</i>", SUB))
S.append(Spacer(1, 8*mm))
S.append(Paragraph("Progetto IL MANIERO - dist/unapinet.rom - 18 novembre 2026", SUB))
S.append(Spacer(1, 25*mm))
table([
    ("Voce", "Valore"),
    ("File", "dist/unapinet.rom"),
    ("Dimensione", "%d byte (%d KB), mappati in 4000h-BFFFh" % (len(rom), len(rom)//1024)),
    ("Byte effettivamente usati", "%d (4000h-%04Xh); il resto e' riempito con FFh" % (used, 0x4000 + used - 1)),
    ("Intestazione", "\"AB\", INIT = %04Xh, STATEMENT/DEVICE/TEXT = 0000h" % init_addr),
    ("SHA-256", sha),
    ("MD5", md5),
    ("Sorgente", "net/unapi/unapinet.asm (sjasmplus) - coerente con il binario (indirizzi, tabella, stringhe, accessi I/O)"),
    ("API implementata", "TCP/IP UNAPI 1.1 (implementazione 1.0), identificatore \"TCP/IP\""),
], [45, 129])
S.append(PageBreak())

toc = TableOfContents()
toc.levelStyles = [TOC1, TOC2]
S.append(Paragraph("Indice", H1))
S.append(toc)
S.append(PageBreak())

# ============================================================ 1
h1("1. Sintesi")
p("<b>unapinet.rom</b> e' una piccola ROM di cartuccia MSX (884 byte di codice e dati) che implementa la specifica "
  "<b>MSX-UNAPI TCP/IP</b> traducendo ogni chiamata in comandi verso il <b>bridge UnapiNet</b> dell'emulatore openMSX, "
  "raggiungibile sulle porte I/O <b>28h</b> (comando) e <b>29h</b> (dati). E' lo strato che permette al gioco IL MANIERO "
  "di parlare UDP con il server dei livelli (<font face='Courier'>levelserver.py</font>, porta 9100) dentro openMSX.")
p("Il driver non contiene uno stack TCP/IP: lo stack e' quello del sistema operativo host, a cui l'estensione openMSX "
  "inoltra le richieste. La ROM si limita a: (1) agganciarsi all'hook <font face='Courier'>EXTBIO</font> per farsi trovare "
  "con il meccanismo di scoperta UNAPI; (2) esporre un punto d'ingresso con la tabella di funzioni UNAPI; "
  "(3) serializzare parametri e risultati byte per byte sulle porte del bridge.")
note("<b>Principio di progetto.</b> Il client (il gioco) non accede mai alle porte 28h/29h: usa soltanto le chiamate standard "
     "UNAPI (EXTBIO con DE = 2222h, poi CALSLT al punto d'ingresso). Sostituendo questa ROM con una vera scheda di rete UNAPI "
     "(es. GR8NET, ObsoNET, DenYoNet) il gioco funziona senza modifiche.")

h2("1.1 Funzionalita' offerte")
table([
    ("Area", "Supporto", "Note"),
    ("Informazioni / capacita'", "Si'", "Funzioni 0-3"),
    ("ICMP echo (ping)", "Si'", "Funzioni 4-5"),
    ("DNS (nome -> IPv4)", "Si'", "Funzioni 6-7; risoluzione asincrona fatta dall'host"),
    ("UDP", "Si'", "Funzioni 8-12; fino a 4 connessioni, datagrammi fino a 1024 byte"),
    ("TCP", "No", "Funzioni 13-22 -> ERR_NOT_IMP"),
    ("IP grezzo, configurazione IP, TTL/ToS, ping automatico", "No", "Funzioni 23-29 -> ERR_NOT_IMP"),
], [55, 20, 99])

# ============================================================ 2
h1("2. Contesto d'uso")
p("Configurazione richiesta (README.md, docs/PROVA_RETE.md):")
code("""
openmsx -machine Panasonic_FS-A1ST -ext unapinet
  (console)  carta unapinet.rom                    <- slot A: driver UNAPI
  (console)  cartb maniero.rom -romtype Yamanooto  <- slot B: il gioco
  (console)  reset
""")
table([
    ("Componente", "Ruolo"),
    ("Estensione openMSX <i>unapinet</i>", "Dispositivo virtuale sulle porte 28h/29h; esegue DNS, UDP e ICMP usando i socket dell'host."),
    ("unapinet.rom (slot A)", "Driver: implementa l'API UNAPI TCP/IP e la traduce nel protocollo a porte del bridge."),
    ("maniero.rom (slot B)", "Client: trova l'implementazione con EXTBIO e la usa (editor/netpub.asm, codice eseguito in pagina 3)."),
    ("levelserver.py", "Server UDP dei livelli sull'host (LIST, GET, PUTBEG/PUTCHK/PUTEND)."),
], [48, 126])
note("<b>Perche' lo slot A.</b> Il BIOS esegue le routine INIT delle cartucce in ordine di slot. Il gioco, una volta partito, "
     "non restituisce piu' il controllo al BIOS: se il driver fosse in uno slot successivo il suo INIT non verrebbe mai eseguito, "
     "l'hook EXTBIO non verrebbe installato e il gioco mostrerebbe \"No UNAPI card\".")

# ============================================================ 3
h1("3. Struttura della ROM")
h2("3.1 Intestazione")
code("""
4000h  41 42        "AB"            firma ROM MSX
4002h  10 40        INIT = 4010h
4004h  00 00 x6     STATEMENT, DEVICE, TEXT, riservati = 0
""")
h2("3.2 Mappa dei simboli")
p("Indirizzi ricavati dal binario (ricerca delle sequenze di opcode e lettura della tabella delle funzioni), "
  "coerenti con l'ordine del sorgente:")
table([
    ("Indirizzo", "Simbolo", "Contenuto"),
    ("4010h", "init", "Installazione dell'hook EXTBIO e stampa del banner"),
    ("4053h", "do_extbio", "Gestore EXTBIO: scoperta UNAPI (DE = 2222h)"),
    ("409Dh", "pass_old", "Inoltro della chiamata al vecchio hook (catena)"),
    ("40AAh", "toupper", "Conversione in maiuscolo per il confronto dell'identificatore"),
    ("40B3h", "getslt", "Slot id (formato CALSLT) della pagina 1"),
    ("40D2h", "getwrk", "Indirizzo dell'area SLTWRK di 8 byte di questo slot"),
    ("4104h", "unapi_entry", "Punto d'ingresso UNAPI: dispatch sulla funzione in A"),
    ("411Ch", "fntab", "Tabella di 30 puntatori (60 byte)"),
    ("4158h", "f_notimp", "Restituisce ERR_NOT_IMP (1)"),
    ("415Bh", "f_info", "Funzione 0"),
    ("4166h", "f_capab", "Funzione 1"),
    ("419Fh", "f_ipinfo", "Funzione 2"),
    ("41CAh", "f_netstate", "Funzione 3"),
    ("41D5h", "f_sendecho", "Funzione 4"),
    ("41E8h", "f_rcvecho", "Funzione 5"),
    ("41FEh", "f_dnsq", "Funzione 6"),
    ("4216h", "f_dnss", "Funzione 7"),
    ("4245h", "f_udpopen", "Funzione 8"),
    ("4272h", "f_udpclose", "Funzione 9"),
    ("427Eh", "f_udpstate", "Funzione 10"),
    ("429Ch", "f_udpsend", "Funzione 11"),
    ("42DCh", "f_udprcv", "Funzione 12"),
    ("4332h", "id_str", "\"TCP/IP\",0 - identificatore della specifica"),
    ("4339h", "info_str", "\"UnapiNet bridge (MSXMAKER)\",0 - nome dell'implementazione"),
    ("4354h", "banner", "\"UNAPI TCP/IP: UnapiNet bridge\",CR,LF,0"),
    ("4374h-BFFFh", "-", "Riempimento FFh (%d byte)" % (len(rom) - used)),
], [24, 28, 122])
p("La ROM non usa RAM propria oltre agli 8 byte di SLTWRK del proprio slot e allo stack del chiamante: "
  "e' completamente stateless (lo stato delle connessioni vive nel bridge).")

# ============================================================ 4
h1("4. Inizializzazione (INIT, 4010h)")
p("Il BIOS chiama INIT con la ROM visibile in pagina 1. La routine:")
table([
    ("Passo", "Azione"),
    ("1", "DI. Legge HOKVLD (FB20h): se il bit 0 e' a zero, nessuno ha ancora inizializzato EXTBIO; lo imposta e riempie "
          "i 5 byte di EXTBIO (FFCAh) con RET (C9h)."),
    ("2", "getwrk: calcola SLTWRK + primario*32 + secondario*8 e vi copia i 5 byte correnti di EXTBIO (il vecchio hook)."),
    ("3", "getslt: calcola lo slot id della pagina 1 (bit 7 = espanso, bit 3-2 = sottoslot, bit 1-0 = primario)."),
    ("4", "Scrive il nuovo hook: <font face='Courier'>F7 &lt;slot&gt; 53 40 C9</font> = RST 30h (CALLF) a do_extbio nel proprio slot, poi RET."),
    ("5", "EI e stampa con CHPUT (00A2h) il banner \"UNAPI TCP/IP: UnapiNet bridge\"."),
], [14, 160])
code("""
EXTBIO (FFCAh) dopo INIT:   F7  ss  53 40  C9
                            |   |   |      +-- RET
                            |   |   +--------- indirizzo do_extbio (4053h)
                            |   +------------- slot id di unapinet.rom
                            +----------------- RST 30h = CALLF (chiamata inter-slot)
SLTWRK[slot] (8 byte):      copia dei 5 byte del vecchio EXTBIO (catena)
""")
note("<b>Uso di SLTWRK.</b> La convenzione MSX assegna a ogni slot 8 byte di SLTWRK (2 per pagina), di solito usati come "
     "puntatore a un'area di lavoro allocata. Il driver vi memorizza direttamente il codice del vecchio hook e, per inoltrare, "
     "salta a quei byte in RAM (pagina 3). E' una scorciatoia legittima finche' nessun'altra ROM nello stesso slot usa "
     "le stesse voci, ed evita di dover allocare RAM con HIMEM.")

# ============================================================ 5
h1("5. Scoperta UNAPI via EXTBIO (do_extbio, 4053h)")
p("Il gestore viene invocato per ogni chiamata a EXTBIO. Se DE &ne; 2222h (o A = FFh, riservato al RAM helper UNAPI) "
  "la chiamata passa intatta al vecchio hook. Altrimenti confronta la stringa in <b>ARG</b> (F847h), convertita in maiuscolo, "
  "con \"TCP/IP\":")
table([
    ("Ingresso", "Se l'identificatore coincide", "Se non coincide"),
    ("A = 0 (conta)", "B = B + 1, poi inoltra al vecchio hook (altre implementazioni possono aggiungersi)", "Inoltra"),
    ("A = 1 (questa)", "Ritorna: A = slot id, B = FFh (segmento fittizio = ROM), HL = 4104h (unapi_entry)", "Inoltra"),
    ("A = n &gt; 1", "A = n - 1, poi inoltra (la n-esima implementazione e' piu' avanti nella catena)", "Inoltra"),
], [26, 104, 44])
p("La routine <b>pass_old</b> ripristina AF, HL e DE, mette in cima allo stack l'indirizzo dell'area SLTWRK e fa RET: "
  "l'esecuzione prosegue sui 5 byte del vecchio hook con tutti i registri del chiamante intatti.")
p("Uso lato client (editor/netpub.asm, <font face='Courier'>n_discover</font>):")
code("""
        call setarg          ; ARG = "TCP/IP",0
        xor a
        ld b,a
        ld de,0x2222
        call EXTBIO          ; B = numero di implementazioni TCP/IP
        ...
        call setarg
        ld a,1
        ld de,0x2222
        call EXTBIO          ; A = slot, HL = punto d'ingresso
        ld (u_slotb),a
        ld (u_entry),hl      ; poi: CALSLT (IY = slot, IX = entry) con A = funzione
""")

# ============================================================ 6
h1("6. Punto d'ingresso e dispatch (unapi_entry, 4104h)")
p("Il client chiama il punto d'ingresso con CALSLT, numero di funzione in A e parametri negli altri registri. Il codice:")
code("""
unapi_entry:
        bit 7,a          ; 128-255: funzioni specifiche dell'implementazione -> ritorno immediato
        ret nz
        cp 30            ; NFUNC: oltre la tabella -> ritorno immediato
        ret nc
        ...              ; DE = fntab[A]; ripristina HL e DE originali
        ret              ; "salta" al gestore con lo stack del chiamante
""")
p("Il salto avviene con il trucco <font face='Courier'>ex (sp),hl / ret</font>, cosi' che ogni gestore riceva HL, DE e BC "
  "esattamente come passati dal client. La tabella contiene 13 gestori reali (0-12) e 17 copie di f_notimp (13-29).")

# ============================================================ 7
h1("7. Protocollo verso il bridge (porte 28h/29h)")
p("Ogni operazione segue lo stesso schema:")
table([
    ("Fase", "Porta", "Descrizione"),
    ("1. Parametri", "OUT 29h", "Il driver scrive i byte dei parametri nella coda d'ingresso del bridge (in ordine little-endian per i valori a 16 bit)."),
    ("2. Comando", "OUT 28h", "Scrive il codice di comando: il bridge esegue l'operazione usando i parametri accodati."),
    ("3. Risultato", "IN 29h", "Il primo byte letto e' lo stato (0 = ok; i codici coincidono con quelli UNAPI), poi gli eventuali dati."),
], [24, 18, 132])
h2("7.1 Comandi usati")
table([
    ("Cmd", "Nome", "Parametri (OUT 29h)", "Risposta (IN 29h)"),
    ("01h", "DNS_QUERY", "nome host, <b>senza</b> NUL finale", "stato (0 avviata, 4 nome non valido)"),
    ("02h", "DNS_STATUS", "-", "stato, fase (0/1/2/FFh), poi IP[4] se fase 2 o codice errore se FFh"),
    ("09h", "UDP_OPEN", "porta locale (2)", "stato, numero di connessione"),
    ("0Ah", "UDP_CLOSE", "connessione (1)", "stato"),
    ("0Bh", "UDP_STATE", "connessione (1)", "stato, dimensione datagramma in attesa (2)"),
    ("0Ch", "UDP_SEND", "conn (1), IP (4), porta (2), lunghezza (2), dati", "stato"),
    ("0Dh", "LOCALIP", "-", "stato, IP[4]"),
    ("0Eh", "NETSTATE", "-", "stato, stato della rete"),
    ("0Fh", "UDP_RECV", "conn (1), massimo byte (2)", "stato, IP (4), porta (2), lunghezza (2), dati"),
    ("11h", "ICMP_SEND", "blocco echo da 11 byte", "stato"),
    ("12h", "ICMP_RECV", "-", "stato, blocco echo da 11 byte"),
], [12, 26, 64, 72])
note("Il fatto che DNS_QUERY voglia il nome senza terminatore e' annotato nel sorgente come \"verificato con sonda\" "
     "(net/unapi/probe2.asm / probe3.asm). Non esiste un comando di \"reset\" o sincronizzazione: il protocollo assume che "
     "ogni sequenza OUT/OUT/IN venga completata senza interruzioni.")

# ============================================================ 8
h1("8. Funzioni UNAPI implementate")
p("Convenzione UNAPI: in uscita A = codice d'errore (0 OK, 1 NOT_IMP, 2 NO_NETWORK, 3 NO_DATA, 4 INV_PARAM, 8 DNS, ...). "
  "Gli indirizzi IP sono restituiti in L.H.E.D (L = primo ottetto).")
table([
    ("#", "Funzione", "Ingresso", "Uscita / comportamento"),
    ("0", "GET_INFO", "-", "HL = 4339h (\"UnapiNet bridge (MSXMAKER)\"), DE = 0101h (API 1.1), BC = 0100h (impl. 1.0)"),
    ("1", "GET_CAPAB", "B = blocco 1..4",
     "B=1: HL = 0405h (bit 0 echo, bit 2 DNS, bit 10 UDP), DE = 0, B = 3 (Ethernet). "
     "B=2: B = 0 TCP max, C = 4 UDP max, D = 0 TCP liberi, E = 4 UDP liberi, HL = 0 (raw IP). "
     "B=3: HL = DE = 1024 (datagramma max in ingresso/uscita). B=4: HL = DE = 0. Altro: A = 4"),
    ("2", "GET_IPINFO", "B = 1..6", "B=1: IP locale dal bridge (LOCALIP). B=2..6 (peer, maschera, gateway, DNS1, DNS2): 0.0.0.0. Altro: A = 4"),
    ("3", "NET_STATE", "-", "B = stato della rete restituito dal bridge"),
    ("4", "SEND_ECHO", "HL = blocco 11 byte (IP, TTL, id, seq, lunghezza dati)", "Copia il blocco nel bridge; errore del bridge -> A = 2"),
    ("5", "RCV_ECHO", "HL = buffer 11 byte", "Se c'e' una risposta la copia in (HL), altrimenti A = 3"),
    ("6", "DNS_Q", "HL = nome ASCIIZ, B = flag", "Bit 0 di B (solo abort): ritorno immediato. Altrimenti invia il nome; B = 0 (query in corso)"),
    ("7", "DNS_S", "-", "B = 0/1 nessuna/in corso; B = 2 finita, L.H.E.D = IP; errore: A = 8, B = codice DNS. C = 0"),
    ("8", "UDP_OPEN", "HL = porta locale, B = durata (0/1)", "Rifiuta B &gt; 1, porta 0 e FFF0h-FFFEh (A = 4); FFFFh = porta casuale. B = numero di connessione"),
    ("9", "UDP_CLOSE", "B = connessione", "B = 0 (chiudi le transitorie): nessuna operazione. Altrimenti A = stato del bridge"),
    ("10", "UDP_STATE", "B = connessione", "DE = dimensione del datagramma piu' vecchio, B = 1 se DE &ne; 0 altrimenti 0, HL = 0"),
    ("11", "UDP_SEND", "B = conn, HL = dati, DE = blocco (IP[4], porta, lunghezza)", "Invia conn + 8 byte del blocco + dati; A = stato del bridge"),
    ("12", "UDP_RCV", "B = conn, HL = buffer, DE = max byte",
     "DE = FFFFh diventa 1024. Uscita: L.H.E.D = IP sorgente, IX = porta sorgente, BC = byte ricevuti; A = 3 se nessun dato"),
    ("13-29", "TCP_*, RAW_*, CONFIG_*", "-", "A = 1 (ERR_NOT_IMP)"),
], [10, 24, 46, 94])

h2("8.1 Esempio: ricezione UDP (f_udprcv)")
p("E' la routine piu' articolata. Per restituire cinque valori a 16 bit senza RAM propria usa lo stack come area temporanea:")
code("""
        push hl                 ; indirizzo di destinazione
        ...                     ; OUT conn, max(2); OUT 28h <- 0Fh; IN stato
        in/push  IP1 IP2        ; 4 valori letti dal bridge e salvati sullo stack
        in/push  IP3 IP4
        in/push  porta
        in/push  lunghezza
        ld hl,8 / add hl,sp     ; recupera la destinazione sotto i 4 push
        ...                     ; copia BC byte da IN 29h a (HL)
        pop bc / pop ix / pop de / pop hl
        inc sp / inc sp         ; scarta la destinazione
""")

# ============================================================ 9
h1("9. Sequenza tipica del gioco")
p("Durante la pubblicazione o lo scaricamento di un livello (editor/netpub.asm), il codice che chiama UNAPI e' copiato "
  "in pagina 3 (NETRT), perche' CALSLT commuta la pagina 1 sullo slot del driver:")
table([
    ("#", "Chiamata", "Effetto nel driver"),
    ("1", "EXTBIO DE=2222h A=0 / A=1", "Conta e restituisce slot + 4104h"),
    ("2", "Funz. 25 CONFIG_AUTOIP, 26 CONFIG_IP (solo con IP statico)", "ERR_NOT_IMP: il gioco ignora l'errore"),
    ("3", "Funz. 6 DNS_Q, poi 7 DNS_S in ciclo", "DNS_QUERY / DNS_STATUS (saltato per \"localhost\" e IP numerici)"),
    ("4", "Funz. 8 UDP_OPEN", "UDP_OPEN, connessione n"),
    ("5", "Funz. 11 UDP_SEND", "Richiesta LIST / GET / PUTBEG / PUTCHK / PUTEND a levelserver.py:9100"),
    ("6", "Funz. 10 UDP_STATE / 12 UDP_RCV in attesa", "Risposta del server (codice richiesta | 80h, stato)"),
    ("7", "Funz. 9 UDP_CLOSE", "UDP_CLOSE"),
], [8, 72, 94])

# ============================================================ 10
h1("10. Osservazioni e limiti")
p("Emersi dall'analisi; nessuno impedisce l'uso attuale da parte di IL MANIERO, ma vanno tenuti presenti "
  "se il driver viene riusato con altri client.")
table([
    ("#", "Osservazione", "Impatto / suggerimento"),
    ("O1", "Il commento in testa al sorgente dice \"driver ROM 16K\" e \"Funzioni 0-5\", ma l'immagine e' di 32 KB "
           "(ds 0xC000-$) e le funzioni implementate sono 0-12.",
     "Solo documentazione. Con <font face='Courier'>ds 0x8000-$</font> la ROM diventerebbe di 16 KB senza perdere nulla (usa 884 byte)."),
    ("O2", "Funzioni 30-127 e 128-255: ritorno immediato con A invariato (cioe' A = numero di funzione), non con ERR_NOT_IMP.",
     "Un client vede un errore, ma con codice sbagliato. Correggere con <font face='Courier'>ld a,1</font> prima dei due RET."),
    ("O3", "GET_CAPAB B=2 riporta sempre 4 connessioni UDP libere, anche con connessioni aperte.",
     "Il numero reale e' noto solo al bridge; un client che si fida del valore puo' ricevere un errore da UDP_OPEN."),
    ("O4", "La durata della connessione UDP (transitoria/residente) e' validata ma non trasmessa; UDP_CLOSE con B = 0 non chiude nulla.",
     "Connessioni non chiuse esplicitamente restano aperte nel bridge fino al reset. Il gioco le chiude sempre."),
    ("O5", "UDP_STATE: un datagramma di lunghezza 0 e' indistinguibile da \"nessun datagramma\"; HL (porta locale) = 0.",
     "Commentato nel sorgente; irrilevante per il protocollo del server."),
    ("O6", "GET_IPINFO restituisce solo l'IP locale; il byte di stato di LOCALIP non viene controllato.",
     "Maschera, gateway e DNS appaiono come 0.0.0.0 ai programmi di diagnostica."),
    ("O7", "DNS_Q restituisce sempre B = 0 (anche per un IP numerico) e ignora i flag bit 1-2; DNS_S ignora il flag \"cancella risultati\". "
           "L'abort (bit 0) non annulla nulla.",
     "Il gioco risolve da solo \"localhost\" e gli IP numerici; per gli altri nomi il comportamento e' corretto."),
    ("O8", "UDP_SEND non controlla la lunghezza (max 1024 dichiarato).", "Il controllo e' delegato al bridge."),
    ("O9", "Le sequenze OUT/IN sulle porte non sono protette da DI.",
     "Se un'interruzione usasse il bridge a meta' sequenza lo stato si corromperebbe. Il gioco chiama la rete con interruzioni disabilitate."),
    ("O10", "Tutti i puntatori (nome DNS, blocchi echo/UDP, buffer) devono stare fuori dalla pagina 1, che durante la chiamata e' la ROM del driver.",
     "Requisito generale UNAPI per le implementazioni in ROM; rispettato dal gioco (NETRT in pagina 3)."),
    ("O11", "Le porte 28h/29h esistono solo in openMSX con l'estensione unapinet.",
     "Su hardware reale la ROM non serve: va usata la ROM UNAPI della scheda di rete. Il gioco non e' stato provato su schede reali."),
], [10, 86, 78])

# ============================================================ 11
h1("11. Metodo di verifica")
table([
    ("Verifica", "Esito"),
    ("Intestazione e INIT", "\"AB\", INIT = 4010h: corrisponde a <font face='Courier'>dw init</font> dopo 16 byte di intestazione."),
    ("Hook scritto da INIT", "Il binario contiene <font face='Courier'>36 F7 ... 36 53 ... 36 40 ... 36 C9</font>: do_extbio = 4053h."),
    ("Tabella funzioni", "A 411Ch: 13 puntatori distinti (415Bh ... 42DCh) seguiti da 17 copie di 4158h (f_notimp)."),
    ("Accessi alle porte", "11 OUT (28h), 19 OUT (29h), 35 IN (29h); nessun altro I/O oltre alla lettura di A8h (registro slot primario)."),
    ("Stringhe", "\"TCP/IP\" a 4332h, nome implementazione a 4339h, banner a 4354h; fine dei dati a 4373h."),
    ("Riempimento", "Da 4374h a BFFFh solo FFh (%d byte)." % (len(rom) - used)),
], [40, 134])
p("Sorgenti di riferimento nel repository: <font face='Courier'>net/unapi/unapinet.asm</font> (driver), "
  "<font face='Courier'>net/unapi/probe2.asm, probe3.asm</font> (sonde del protocollo del bridge), "
  "<font face='Courier'>net/unapi/client*.asm</font> (client di prova), <font face='Courier'>editor/netpub.asm</font> (client del gioco).")

doc = Doc(OUT)
doc.multiBuild(S)
print("scritto", OUT)
