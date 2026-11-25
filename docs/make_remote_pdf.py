from reportlab.lib.pagesizes import A4
from reportlab.platypus import SimpleDocTemplate, Paragraph, Spacer, Table, TableStyle, Preformatted
from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle
from reportlab.lib import colors
from reportlab.lib.units import mm

st = getSampleStyleSheet()
H1 = ParagraphStyle('h1', parent=st['Title'], fontSize=22, spaceAfter=4)
SUB = ParagraphStyle('sub', parent=st['Normal'], alignment=1, textColor=colors.HexColor('#555555'), spaceAfter=12)
H2 = ParagraphStyle('h2', parent=st['Heading2'], textColor=colors.HexColor('#7a3b00'), spaceBefore=12, spaceAfter=4)
N = ParagraphStyle('n', parent=st['Normal'], fontSize=10, leading=14)
K = ParagraphStyle('k', parent=N, fontName='Helvetica-Bold')
C = ParagraphStyle('c', parent=st['Code'], fontSize=9, leading=12, backColor=colors.HexColor('#f2f2f2'), borderPadding=4, spaceBefore=3, spaceAfter=6)

def table(rows, w=(42, 128)):
    data = [[Paragraph(k, K), Paragraph(v, N)] for k, v in rows]
    t = Table(data, colWidths=[w[0]*mm, w[1]*mm])
    t.setStyle(TableStyle([
        ('GRID', (0,0), (-1,-1), 0.4, colors.HexColor('#bbbbbb')),
        ('BACKGROUND', (0,0), (0,-1), colors.HexColor('#f4e7d3')),
        ('VALIGN', (0,0), (-1,-1), 'TOP'),
        ('TOPPADDING', (0,0), (-1,-1), 3), ('BOTTOMPADDING', (0,0), (-1,-1), 3),
    ]))
    return t

def code(t): return Preformatted(t, C)

s = []
s.append(Paragraph("IL MANIERO - Giocare in due da remoto", H1))
s.append(Paragraph("Due MSX2+ su due computer diversi, collegati tramite il server (UDP, porta 9100)", SUB))

s.append(Paragraph("Come funziona", H2))
s.append(Paragraph("Ogni giocatore usa il proprio MSX (o openMSX). I due si collegano allo <b>stesso server</b> ed entrano nella <b>stessa stanza</b>. "
    "Il server si limita a inoltrare i tasti premuti: ogni macchina fa girare tutto il gioco e le due partite restano identiche "
    "(ritardo dei comandi: 5 fotogrammi). Il primo che entra nella stanza e' l'<b>host</b>: comanda l'eroe 1 e sceglie il livello; "
    "l'altro comanda l'eroe 2 e parte da solo.", N))

s.append(Paragraph("Cosa serve", H2))
s.append(table([
    ("Un computer-server", "Python 3.8+ (solo libreria standard). Deve essere raggiungibile da entrambi i giocatori, sempre acceso durante la partita."),
    ("Rete", "Porta <b>UDP 9100</b> aperta sul firewall del server; se e' dietro un router, inoltrata verso di esso. In rete locale basta l'indirizzo IP del server."),
    ("Ogni giocatore", "openMSX con l'estensione <b>unapinet</b> (macchina MSX2+ o turbo R, per es. Panasonic_FS-A1ST), oppure un MSX2+ con scheda di rete UNAPI. File del gioco: cartella <b>dist/</b> del repository."),
]))

s.append(Paragraph("1. Avviare il server (solo sul computer-server)", H2))
s.append(code("cd dist\npython levelserver.py 0.0.0.0"))
s.append(Paragraph("Con <font face='Courier'>0.0.0.0</font> il server ascolta su tutte le interfacce. Senza l'indirizzo ascolta solo su "
    "<font face='Courier'>127.0.0.1</font> (due istanze sullo stesso PC). Alla prima partenza crea la cartella <font face='Courier'>store/</font>. "
    "In alternativa: <font face='Courier'>start_server.bat</font> (Windows) o <font face='Courier'>start_server.sh</font>.", N))

s.append(Paragraph("2. Avviare il gioco (su ciascun giocatore)", H2))
s.append(Paragraph("Windows: doppio clic su <font face='Courier'>dist/run_game.bat</font> (se openmsx.exe non e' nel PATH: "
    "<font face='Courier'>set OPENMSX=C:&#92;openMSX&#92;openmsx.exe</font>). Linux/macOS: <font face='Courier'>./run_game.sh</font>. "
    "A mano: slot A = <font face='Courier'>unapinet.rom</font>, slot B = <font face='Courier'>maniero.rom</font> con mapper <b>Yamanooto</b>.", N))

s.append(Paragraph("3. Impostazioni di rete (su ciascun giocatore)", H2))
s.append(Paragraph("Menu iniziale &rarr; <b>NETWORK SETTINGS</b> (oppure tasto <b>N</b> nell'editor). ENTER salva nella flash.", N))
s.append(table([
    ("Server", "Indirizzo IP o nome DNS del computer-server (per es. 192.168.1.20). <b>Non</b> 127.0.0.1, tranne per due istanze sullo stesso PC."),
    ("Port", "9100"),
    ("User / Key", "Per giocare online non vengono controllati; servono solo per pubblicare livelli sul server."),
]))

s.append(Paragraph("4. Iniziare la partita", H2))
s.append(table([
    ("Passo 1", "Nel menu iniziale scegliere <b>PLAYERS</b> e premere ENTER finche' compare <b>ONLINE</b> (cicla: 1, 2, ONLINE). Farlo su entrambe le macchine."),
    ("Passo 2", "Scegliere <b>PLAY THE CAMPAIGN</b>. Si apre la schermata <i>ONLINE - 2 PLAYERS</i>: connessione al server e ingresso nella stanza."),
    ("Passo 3", "Scegliere la <b>stessa stanza</b> (1-9) con SINISTRA/DESTRA. Compare \"ROOM n - waiting for player 2\"."),
    ("Passo 4", "Quando entra il secondo giocatore compare \"Player 2 is here!\". L'<b>host</b> (il primo entrato) sceglie il livello con SU/GIU e preme INVIO. "
                "L'ospite vede \"Waiting for the host to pick a level\" e parte da solo."),
]))

s.append(Paragraph("Controlli durante la partita", H2))
s.append(table([
    ("Movimento", "Frecce oppure joystick 1; SU/GIU' per le scale"),
    ("Salto", "SPAZIO oppure pulsante del joystick 1"),
    ("ESC", "Chiude la partita su <b>entrambe</b> le macchine"),
]))
s.append(Paragraph("Ognuno usa i propri tasti per il proprio eroe: l'host comanda l'eroe 1 (cappello marrone), l'ospite l'eroe 2.", N))

s.append(Paragraph("Se qualcosa non va", H2))
s.append(table([
    ("No UNAPI network card", "Manca unapinet.rom nello slot A (deve stare nello slot A, non B) o l'estensione unapinet di openMSX."),
    ("Server not answering", "Indirizzo o porta sbagliati nelle impostazioni, server spento, firewall/router che bloccano UDP 9100."),
    ("Room is full", "La stanza ha gia' due giocatori: scegliere un'altra stanza. Un giocatore sparito libera il posto dopo 15 secondi di silenzio."),
    ("Waiting for player 2 senza fine", "I due giocatori sono in stanze diverse o su server diversi."),
    ("Connection lost", "Il partner e' scomparso per circa 10 secondi (chiuso, caduta di rete). ENTER torna al menu; per riprendere rientrare nella stanza."),
    ("Gioco a scatti", "Il ritardo della rete si somma ai 5 fotogrammi di ritardo dei comandi; la partita va alla velocita' del giocatore piu' lento."),
]))

s.append(Paragraph("Limiti attuali", H2))
s.append(Paragraph("Solo la campagna (livelli alti, richiede MSX2+/V9958). Provato solo con due openMSX sullo stesso PC; non ancora su internet ne' su scheda UNAPI reale. "
    "I dati viaggiano in chiaro e senza autenticazione: usare solo reti fidate. Dettagli tecnici: docs/COOP.md.", N))

SimpleDocTemplate("GIOCO_REMOTO.pdf", pagesize=A4, leftMargin=20*mm, rightMargin=20*mm, topMargin=18*mm, bottomMargin=18*mm,
                  title="IL MANIERO - Giocare da remoto").build(s)
