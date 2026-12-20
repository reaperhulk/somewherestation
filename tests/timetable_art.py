"""Compose the Gazette broadside and interchangeable railway type."""
from pathlib import Path
from fontTools.ttLib import TTFont
from fontTools.pens.svgPathPen import SVGPathPen

font = TTFont("/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf")
glyphs = font.getGlyphSet()
cmap = font.getBestCmap()
navy, red, ochre, stock = "#142e38", "#963019", "#b77833", "#ffebba"
art = ['<svg xmlns="http://www.w3.org/2000/svg" width="1440" height="1080">']
emit = art.append


def type_at(x, y, text, width, height, ink=navy, space=60):
    names = [cmap[ord(c)] for c in text]
    span = sum(glyphs[n].width + space for n in names) - space
    emit(f'<g transform="translate({x-width/2} {y}) scale({width/span:.6f} {-height/1493:.6f})" fill="{ink}">')
    dx = 0
    for n in names:
        pen = SVGPathPen(glyphs)
        glyphs[n].draw(pen)
        if pen.getCommands():
            emit(f'<path transform="translate({dx} 0)" d="{pen.getCommands()}"/>')
        dx += glyphs[n].width + space
    emit('</g>')


def rule(x, y, width, height, ink):
    emit(f'<rect x="{x}" y="{y}" width="{width}" height="{height}" fill="{ink}"/>')


rule(0, 0, 1440, 1080, stock)
for inset, ink, weight in [(17, navy, 8), (30, ochre, 4), (38, navy, 2)]:
    emit(f'<rect x="{inset}" y="{inset}" width="{900-2*inset}" height="{1000-2*inset}" stroke="{ink}" fill="none" stroke-width="{weight}"/>')
type_at(450, 81, "RED BLUFF GAZETTE", 425, 28, red, 180)
for x in [135, 765]:
    rule(x-77, 65, 154, 4, red)
    emit(f'<path d="M{x-25} 67l25 -14 25 14 -25 14Z" fill="{red}"/>')
type_at(450, 157, "VALLEY RAILWAY", 778, 60, navy)
rule(54, 174, 792, 5, navy)
type_at(450, 219, "TIME  TABLE", 337, 29, red, 180)
type_at(152, 218, "No. 9", 114, 26)
type_at(748, 218, "1887", 118, 26)
rule(54, 233, 792, 3, navy)
rule(48, 245, 804, 88, navy)
rule(48, 333, 155, 540, navy)
type_at(125, 279, "FREIGHT", 133, 19, stock)
type_at(125, 315, "COACH", 111, 19, stock)
for i, name in enumerate(["RED BLUFF", "COTTONWOOD", "SILVER BEND"]):
    type_at(312+216*i, 304, name, 193, 27, stock)
    type_at(125, 432+180*i, name, 136, 25, stock)
    rule(203+216*i, 246, 2, 625, ochre)
    rule(48, 331+180*i, 804, 3, ochre)
rule(48, 873, 804, 5, navy)
type_at(450, 935, "SOMEWHERE    •    ALL TRAINS DAILY", 720, 30, red)
# Two columns of service names fit beside the sheet.
names = ["LOCAL", "SILVER BEND", "SCHOOLHOUSE RUN", "RED BLUFF",
         "VALLEY LIMITED", "CANYON MAIL", "ORCHARD FLYER", "JUNIPER HALT", "CIDER FLATS"]
for i, name in enumerate(names):
    x, y = 1050+246*(i%2), 14+144*(i//2)
    words = name.split()
    for j, word in enumerate(words):
        type_at(x, y+48+42*j+(21 if len(words)==1 else 0), word, min(190, len(word)*28), 32)
    rule(x-57, y+109, 114, 3, ochre)
for i, digit in enumerate("0123456789"):
    type_at(952+46*i, 802, digit, 27, 38, red)
type_at(1010, 884, "DAY", 99, 37, red)
type_at(1242, 884, "DUE", 108, 37, ochre)
emit("</svg>")
Path("art/timetable.svg").write_text("\n".join(art)+"\n")
