"""THE MANOR - Creator: gestione dei nemici (posizione, comportamento, escursione). Genera docs/NEMICI.pdf.
Immagini in docs/img/nemici_*.png (schermate del Creator)."""
import os
from reportlab.lib.pagesizes import A4
from reportlab.platypus import SimpleDocTemplate, Paragraph, Spacer, Table, TableStyle, Image, KeepTogether, PageBreak
from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle
from reportlab.lib import colors
from reportlab.lib.units import mm

HERE = os.path.dirname(os.path.abspath(__file__))
IMG = os.path.join(HERE, "img")

st = getSampleStyleSheet()
H1 = ParagraphStyle('h1', parent=st['Title'], fontSize=22, spaceAfter=4)
SUB = ParagraphStyle('sub', parent=st['Normal'], alignment=1, textColor=colors.HexColor('#555555'), spaceAfter=12)
H2 = ParagraphStyle('h2', parent=st['Heading2'], textColor=colors.HexColor('#7a3b00'), spaceBefore=12, spaceAfter=4)
N = ParagraphStyle('n', parent=st['Normal'], fontSize=10, leading=14)
K = ParagraphStyle('k', parent=N, fontName='Helvetica-Bold')
CAP = ParagraphStyle('cap', parent=N, fontSize=8.5, leading=11, textColor=colors.HexColor('#555555'), alignment=1, spaceAfter=8)
BOX = ParagraphStyle('box', parent=N, backColor=colors.HexColor('#fff4d6'), borderColor=colors.HexColor('#e0b050'),
                     borderWidth=0.8, borderPadding=6, spaceBefore=6, spaceAfter=10)


def table(rows, w=(42, 128), head=None):
    data = [[Paragraph(c, K if j == 0 else N) for j, c in enumerate(r)] for r in rows]
    if head:
        data.insert(0, [Paragraph(h, K) for h in head])
    t = Table(data, colWidths=[x * mm for x in w])
    style = [
        ('GRID', (0, 0), (-1, -1), 0.4, colors.HexColor('#bbbbbb')),
        ('BACKGROUND', (0, 0), (0, -1), colors.HexColor('#f4e7d3')),
        ('VALIGN', (0, 0), (-1, -1), 'TOP'),
        ('TOPPADDING', (0, 0), (-1, -1), 3), ('BOTTOMPADDING', (0, 0), (-1, -1), 3),
    ]
    if head:
        style.append(('BACKGROUND', (0, 0), (-1, 0), colors.HexColor('#e8d2b0')))
    t.setStyle(TableStyle(style))
    return t


def img(name, width_mm, caption=None):
    from PIL import Image as PI
    p = os.path.join(IMG, name)
    w, h = PI.open(p).size
    out = [Image(p, width=width_mm * mm, height=width_mm * mm * h / w)]
    if caption:
        out.append(Paragraph(caption, CAP))
    return KeepTogether(out)


def steps(items):
    return table([("%d" % (i + 1), t) for i, t in enumerate(items)], w=(10, 160))


s = []
s.append(Paragraph("THE MANOR - Creator: gestione dei nemici", H1))
s.append(Paragraph("Aggiungere, spostare e regolare i nemici di un livello: comportamento, velocita', vita e <b>escursione</b>", SUB))

s.append(Paragraph("In breve", H2))
s.append(Paragraph(
    "L'escursione si chiama <b>Raggio</b> e si imposta in due punti:<br/>"
    "&bull; <b>prima di piazzare</b> il nemico: campo <b>Raggio</b> nella barra <b>Nuovi nemici</b> (vale per i nemici che aggiungerai);<br/>"
    "&bull; <b>su un nemico gia' presente</b>: strumento <b>Nemici</b>, clic sul nemico nella mappa e voce <b>Raggio (tile)</b> nel "
    "<b>pannello delle proprieta'</b> in basso a destra.", BOX))
s.append(img("nemici_panoramica.png", 170,
             "La scheda Livelli con un nemico selezionato. I numeri corrispondono ai passi della tabella qui sotto."))
s.append(table([
    ("1  Strumento Nemici", "Va attivato prima di tutto: con gli altri strumenti un clic sulla mappa disegna tile invece di selezionare il nemico."),
    ("2  Nuovi nemici", "Tipo (Goblin / Pipistrello), sprite, comportamento e <b>Raggio</b> dei nemici <b>che aggiungerai</b>. "
                        "Non cambia i nemici gia' piazzati (quando ne selezioni uno, la barra copia i suoi valori)."),
    ("3  Il nemico", "Clic = seleziona (riquadro giallo). Trascina = sposta. Tasto destro o Canc = elimina."),
    ("4  Raggio (tile)", "<b>L'escursione</b>: si scrive il numero e si conferma con Invio (o cliccando altrove). Le altre voci del pannello sono "
                         "nella tabella del capitolo 3."),
    ("5  Riga rossa", "Mostra dove si muovera' davvero il nemico nel gioco. Si aggiorna subito quando cambi il raggio o sposti il nemico."),
    ("6  Salva / Prova", "<b>Salva livello</b> (o File > Salva tutto, Ctrl+S), poi <b>Prova livello</b> o Gioco > Compila e avvia (F5)."),
], w=(38, 132)))

s.append(PageBreak())
s.append(Paragraph("1. Aggiungere un nemico", H2))
s.append(steps([
    "Scheda <b>Livelli</b>: scegli il livello nell'elenco <b>Livello</b> in alto.",
    "Clic su <b>Nemici</b> nella barra degli strumenti.",
    "Nella barra <b>Nuovi nemici</b> scegli tipo, sprite, comportamento e <b>Raggio</b> (escursione, 0-15 tile).",
    "Clic su una cella <b>vuota</b> della mappa: il nemico compare li' ed e' gia' selezionato.",
    "Se serve, regola le altre proprieta' (velocita', vita, rilevamento) nel pannello a destra (capitolo 3).",
]))
s.append(img("nemici_barra.png", 130, "La barra Nuovi nemici: tipo, sprite, comportamento e Raggio dei prossimi nemici."))
s.append(Paragraph("Massimo 16 nemici per livello. Il nemico occupa la sua cella come un tile 'marcatore'; nel gioco la cella diventa vuota.", N))

s.append(Paragraph("2. Selezionare, spostare, eliminare un nemico gia' presente", H2))
s.append(steps([
    "Strumento <b>Nemici</b> attivo.",
    "<b>Clic sul nemico</b>: compare il riquadro giallo, il cerchio tratteggiato del rilevamento e, a destra, il pannello <b>1 Nemico / "
    "2 Comportamento</b>. Se il pannello mostra invece <i>1 Livello</i>, il nemico non e' selezionato.",
    "<b>Spostare</b>: tieni premuto il tasto sinistro sul nemico e trascina. Si sposta solo su celle vuote (non sopra monete, decorazioni o muri).",
    "<b>Eliminare</b>: tasto destro sul nemico, oppure selezionalo e premi <b>Canc</b>.",
    "<b>Annulla</b> / <b>Ripeti</b> (in alto) annullano spostamenti e modifiche.",
]))
s.append(Paragraph("Colonna e Riga nel pannello sono in sola lettura: la posizione si cambia solo trascinando.", N))

s.append(Paragraph("3. Il pannello delle proprieta'", H2))
s.append(img("nemici_proprieta.png", 110, "Il pannello con il nemico selezionato: l'escursione e' Raggio (tile)."))
s.append(table([
    ("Tipo", "Goblin (cammina sul pavimento) o Pipistrello (vola in orizzontale, ondeggiando)."),
    ("Sprite", "Aspetto: DelTipo (soldato per il goblin, medico per il pipistrello), Soldato, Medico, Poliziotto."),
    ("Comportamento", "<b>Pattuglia</b>: va avanti e indietro. <b>Dormiglione</b>: fermo finche' l'eroe non e' vicino. "
                      "<b>Inseguitore</b>: se l'eroe e' vicino gli va incontro. <b>Pauroso</b>: se l'eroe e' vicino scappa. "
                      "Lontano dall'eroe, inseguitore e pauroso pattugliano. (Solo goblin: il pipistrello pattuglia sempre.)"),
    ("Velocita'", "Lenta = un passo ogni 2 fotogrammi, Normale = un passo, Veloce = due passi. (Solo goblin.)"),
    ("<b>Raggio (tile)</b>", "<b>Escursione</b>, da 0 a 15 tile: vedi il capitolo 4."),
    ("Vita", "1-3: quanti salti sulla testa servono per eliminarlo."),
    ("Rilevamento (tile)", "1-15: distanza a cui l'eroe sveglia il dormiglione, attira l'inseguitore o spaventa il pauroso "
                           "(cerchio tratteggiato giallo sulla mappa)."),
], w=(38, 132)))
s.append(Paragraph("Per cambiare un valore: clic sulla voce, scrivi (o scegli dall'elenco) e premi <b>Invio</b>. Il titolo della finestra "
                   "mostra <i>(modifiche non salvate)</i> e il nome del livello prende un asterisco.", N))

s.append(PageBreak())
s.append(Paragraph("4. L'escursione (Raggio)", H2))
s.append(table([
    ("Goblin", "Parte dalla sua cella e cammina. Torna indietro quando si e' allontanato di <b>Raggio</b> tile dal punto di partenza "
               "(da entrambi i lati). Si gira prima se trova un <b>muro</b> o il <b>bordo di un precipizio</b>. "
               "Raggio <b>0</b> = nessun limite: cammina fino a muri o precipizi."),
    ("Pipistrello", "Parte verso <b>destra</b>, vola per <b>Raggio</b> tile, poi torna indietro per altrettanti: oscilla fra la partenza e "
                    "Raggio tile a destra. Si gira prima contro un muro. Raggio <b>0</b> = 6 tile."),
    ("Limite", "Da 0 a 15. Il gioco usa raggio x 16 pixel in un byte: valori piu' alti non funzionerebbero, per questo il Creator li ferma a 15."),
], w=(30, 140)))

s.append(Paragraph("Come vederla sulla mappa", H2))
s.append(table([
    ("Riga rossa", "Sotto <b>ogni</b> nemico: l'escursione <b>reale</b>, calcolata con le stesse regole del gioco (raggio, muri, precipizi). "
                   "Piu' spessa sul nemico selezionato. Se manca, il goblin non ha pavimento sotto e nel gioco cade."),
    ("Tratteggio arancione", "Solo sul nemico selezionato: il raggio impostato. Se e' piu' largo della riga rossa, un muro o un precipizio "
                             "ferma il nemico prima: aumentare il raggio non cambia nulla."),
    ("Cerchio giallo", "Distanza di rilevamento del nemico selezionato."),
], w=(38, 132)))

s.append(Paragraph("Esempio: lo stesso goblin con raggio 0 e con raggio 3", H2))
s.append(img("nemici_raggio_0.png", 150, "Raggio 0: nessun limite, il goblin percorre tutto il pavimento (riga rossa lunga quanto il pavimento)."))
s.append(img("nemici_raggio_3.png", 150, "Raggio 3: il goblin si allontana al massimo di 3 tile per parte (riga rossa corta, tratteggio arancione = raggio)."))
s.append(Paragraph("Verificato nel gioco (openMSX): un goblin con raggio 2 partito da x = 240 px si muove fra 208 e 272 px, "
                   "esattamente come indica la riga rossa.", N))

s.append(PageBreak())
s.append(Paragraph("5. Salvare e provare", H2))
s.append(steps([
    "<b>Salva livello</b> oppure <b>File > Salva tutto</b> (Ctrl+S). Se il livello fa parte della campagna, si aggiorna anche la campagna "
    "e la copia in <font face='Courier'>dist/manor.rom</font>.",
    "<b>Prova livello</b>: apre openMSX direttamente su questo livello, senza ricompilare. <b>Prova da qui...</b>: fa partire l'eroe "
    "dalla cella che scegli (comodo per arrivare subito al nemico).",
    "Oppure <b>Gioco > Compila e avvia in openMSX</b> (F5) per provare tutto il gioco.",
]))
s.append(Paragraph("<b>Attenzione ai livelli della campagna</b> (tall_1 ... tall_4, 01 ... 07): il comando "
                   "<font face='Courier'>python tools/make_levels.py</font> li rigenera dai sorgenti Python e cancella le modifiche fatte "
                   "con il Creator. Dopo averli ritoccati qui non va piu' eseguito (oppure le modifiche vanno riportate nei PATCHES di "
                   "<font face='Courier'>tools/make_tall.py</font>).", BOX))

s.append(Paragraph("6. Problemi frequenti", H2))
s.append(table([
    ("Non vedo la voce Raggio", "Il nemico non e' selezionato: attiva lo strumento <b>Nemici</b> e fai clic sul nemico. Il pannello deve "
                                "mostrare <i>1 Nemico</i> e <i>2 Comportamento</i>."),
    ("Ho cambiato la barra Nuovi nemici ma il nemico non cambia", "Quella barra (anche il suo Raggio) vale solo per i nemici nuovi. "
                                                                 "Per uno gia' piazzato usa il pannello delle proprieta'."),
    ("Cambio il raggio ma la riga rossa resta uguale", "Il nemico e' gia' fermato da un muro o da un precipizio prima del raggio "
                                                       "(confronta con il tratteggio arancione). Prova un raggio piu' piccolo."),
    ("Il numero non resta", "Conferma con <b>Invio</b> o cliccando su un'altra voce. Oltre 15 diventa 15."),
    ("Non riesco a trascinare il nemico", "Si sposta solo su celle vuote; con un altro strumento attivo il clic disegna invece di selezionare."),
    ("Nel gioco non cambia nulla", "Salva (Ctrl+S) prima di provare; se il Creator era aperto da prima di un aggiornamento, chiudilo e riaprilo."),
    ("Manca la riga rossa", "Il goblin non poggia su nulla: nel gioco cade. Spostalo sopra un pavimento o una piattaforma."),
], w=(55, 115)))

doc = SimpleDocTemplate(os.path.join(HERE, "NEMICI.pdf"), pagesize=A4, leftMargin=18 * mm, rightMargin=18 * mm,
                        topMargin=15 * mm, bottomMargin=15 * mm, title="THE MANOR - Creator: gestione dei nemici")
doc.build(s)
print("docs/NEMICI.pdf")
