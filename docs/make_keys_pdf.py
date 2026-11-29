from reportlab.lib.pagesizes import A4
from reportlab.platypus import SimpleDocTemplate, Paragraph, Spacer, Table, TableStyle
from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle
from reportlab.lib import colors
from reportlab.lib.units import mm

st = getSampleStyleSheet()
H1 = ParagraphStyle('h1', parent=st['Title'], fontSize=22, spaceAfter=4)
SUB = ParagraphStyle('sub', parent=st['Normal'], alignment=1, textColor=colors.HexColor('#555555'), spaceAfter=12)
H2 = ParagraphStyle('h2', parent=st['Heading2'], textColor=colors.HexColor('#7a3b00'), spaceBefore=12, spaceAfter=4)
N = ParagraphStyle('n', parent=st['Normal'], fontSize=10, leading=13)
K = ParagraphStyle('k', parent=N, fontName='Helvetica-Bold')

def table(rows):
    data = [[Paragraph(k, K), Paragraph(v, N)] for k, v in rows]
    t = Table(data, colWidths=[42*mm, 128*mm])
    t.setStyle(TableStyle([
        ('GRID', (0,0), (-1,-1), 0.4, colors.HexColor('#bbbbbb')),
        ('BACKGROUND', (0,0), (0,-1), colors.HexColor('#f4e7d3')),
        ('VALIGN', (0,0), (-1,-1), 'TOP'),
        ('TOPPADDING', (0,0), (-1,-1), 3), ('BOTTOMPADDING', (0,0), (-1,-1), 3),
    ]))
    return t

s = []
s.append(Paragraph("IL MANIERO - Complete key legend", H1))
s.append(Paragraph("Level editor, menus and game (MSX2/MSX2+). Source: editor/editor.asm, menu.asm, props.asm, swprops.asm, netui.asm, netset.asm, campaign.asm", SUB))

s.append(Paragraph("Title menu (also F1 in the editor)", H2))
s.append(table([
    ("UP / DOWN", "Select an entry"),
    ("ENTER or SPACE", "Confirm. Entries: Play the campaign, Create levels, Server levels, Network settings, Players (1 / 2 / ONLINE)"),
    ("PLAYERS + ENTER", "Cycles 1 player, 2 players (same MSX), ONLINE (second player over the network)"),
]))

s.append(Paragraph("Editor: moving and drawing", H2))
s.append(table([
    ("Arrow keys", "Move the cursor (repeats while held); the map scrolls horizontally with it"),
    ("SPACE", "Place the selected tile (enemies, coins, doors... are tiles too)"),
    ("X or DEL", "Erase the cell"),
    (", and .", "Previous / next tile"),
    ("P", "Pick the tile under the cursor"),
    ("TAB", "Open or close the block list"),
    ("ENTER on a goblin or bat", "Enemy properties (see below)"),
]))

s.append(Paragraph("Block list (after TAB)", H2))
s.append(table([
    ("Arrow keys", "Move through the blocks"),
    ("ENTER or SPACE", "Choose the block"),
    ("ESC or TAB", "Close the list"),
]))

s.append(Paragraph("Enemy properties (ENTER on a goblin or bat)", H2))
s.append(table([
    ("UP / DOWN", "Select the field: behaviour, speed, patrol radius, health, detection range, sprite"),
    ("LEFT / RIGHT", "Change the value. Behaviour: patrol, sleeper, chaser, coward. Speed 1-3. Radius in tiles (0 = unlimited). "
                     "Health 1-3 head jumps. Detection 1-15 tiles. Sprite: type default, soldier, medic, policeman"),
    ("ENTER or ESC", "Close (an enemy left at the defaults has no record; the level holds at most 16 records)"),
]))

s.append(Paragraph("Level (editor)", H2))
s.append(table([
    ("T", "Test-play the level (the draft is saved first)"),
    ("S", "Save the draft to flash"),
    ("L", "Reload the draft from flash"),
    ("C", "Check that coins and exit are reachable"),
    ("SELECT", "New level (also erases the draft)"),
    ("V", "Validate without playing (development build only)"),
    ("F1", "Open the menu (the draft is saved first)"),
]))
s.append(Paragraph("A level needs a start point and a portal, and must be cleared by its creator in test-play before it can be published.", N))

s.append(Paragraph("Network (editor)", H2))
s.append(table([
    ("U", "Publish the level to the server (after clearing it). Asks for the level name first: type it (15 characters max), BACKSPACE deletes, ENTER publishes, ESC cancels; empty = Draft. A name already on the server is refused"),
    ("D", "Browse the levels on the server"),
    ("N", "Network settings"),
]))

s.append(Paragraph("Server levels (browser)", H2))
s.append(table([
    ("UP / DOWN", "Select a level (6 per page)"),
    ("LEFT / RIGHT", "Previous / next page"),
    ("ENTER", "Download and play the level (the editor work is not touched)"),
    ("ESC", "Back"),
]))

s.append(Paragraph("Network settings (N or menu)", H2))
s.append(table([
    ("TAB, UP / DOWN", "Move between fields: server, port, user, key, network"),
    ("Letters and digits", "Type into the field (BACKSPACE deletes)"),
    ("SPACE on 'Network'", "Toggle automatic (DHCP) / static IP"),
    ("ENTER", "Save to flash"),
    ("ESC", "Cancel"),
]))

s.append(Paragraph("Campaign list", H2))
s.append(table([
    ("UP / DOWN", "Select a level"),
    ("ENTER or SPACE", "Play it ([X] marks cleared levels)"),
    ("ESC", "Back"),
]))

s.append(Paragraph("Playing", H2))
s.append(table([
    ("Player 1", "Cursor keys + SPACE (jump), or joystick 1; UP / DOWN climb ladders"),
    ("Player 2", "Joystick 2, or A (left) D (right) W (up) S (down) + Z (jump)"),
    ("ESC", "Leave the test or the level. Online: ends the game on both machines"),
]))

s.append(Paragraph("Online two-player screen", H2))
s.append(table([
    ("LEFT / RIGHT", "Choose the room 1-9 while waiting (both players must pick the same one)"),
    ("ESC", "Cancel and go back"),
    ("Host: UP / DOWN, ENTER", "The first player in the room picks the level; the guest starts automatically"),
]))

doc = SimpleDocTemplate("docs/EDITOR_KEYS.pdf", pagesize=A4, leftMargin=20*mm, rightMargin=20*mm,
                        topMargin=18*mm, bottomMargin=18*mm, title="IL MANIERO - Complete key legend")
doc.build(s)
