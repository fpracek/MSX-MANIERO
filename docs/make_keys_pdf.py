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
s.append(Paragraph("IL MANIERO - Editor key legend", H1))
s.append(Paragraph("Level editor (MSX2/MSX2+). Source: editor/editor.asm, menu.asm, props.asm", SUB))

s.append(Paragraph("Moving and drawing", H2))
s.append(table([
    ("Arrow keys", "Move the cursor (repeats while held)"),
    ("SPACE", "Place the selected tile"),
    ("X or DEL", "Erase the cell"),
    (", and .", "Previous / next tile"),
    ("P", "Pick the tile under the cursor"),
    ("TAB", "Open or close the block list"),
    ("ENTER on an enemy", "Enemy properties (AI, speed, patrol radius, health, detection range). Goblin and bat only"),
]))

s.append(Paragraph("Block list (after TAB)", H2))
s.append(table([
    ("Arrow keys", "Scroll through the blocks"),
    ("ENTER or SPACE", "Choose the block"),
    ("ESC or TAB", "Close the list"),
]))

s.append(Paragraph("Level", H2))
s.append(table([
    ("T", "Test-play the level (the draft is saved first)"),
    ("S", "Save the draft to flash"),
    ("L", "Reload the draft"),
    ("C", "Check that coins and exit are reachable"),
    ("SELECT", "New level (also erases the draft)"),
    ("V", "Validate without playing (development build only)"),
]))

s.append(Paragraph("Network", H2))
s.append(table([
    ("U", "Publish the level to the server"),
    ("D", "Browse the levels on the server"),
    ("N", "Network settings"),
]))

s.append(Paragraph("Menu and test-play", H2))
s.append(table([
    ("F1", "Open the menu (the draft is saved first). UP/DOWN to select, ENTER or SPACE to confirm. "
           "Entries: Play the campaign, Create levels, Server levels, Network settings, Players"),
    ("ESC (in test-play)", "Leave the test"),
    ("Player 1", "Cursor keys + SPACE, or joystick 1"),
    ("Player 2", "Joystick 2, or A D W S + Z (jump)"),
]))

doc = SimpleDocTemplate("docs/EDITOR_KEYS.pdf", pagesize=A4, leftMargin=20*mm, rightMargin=20*mm,
                        topMargin=18*mm, bottomMargin=18*mm, title="IL MANIERO - Editor key legend")
doc.build(s)
