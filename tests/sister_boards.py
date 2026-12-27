"""Set three coach nameboards as SVG paths so imports need no installed font."""
from pathlib import Path
from fontTools.pens.transformPen import TransformPen
from fontTools.ttLib import TTFont
from fontTools.pens.svgPathPen import SVGPathPen

font = TTFont("/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf")
glyphs = font.getGlyphSet()
letters = font.getBestCmap()

def lettering(text):
    pen = SVGPathPen(glyphs)
    x = 0
    for letter in text:
        glyph = glyphs[letters[ord(letter)]]
        glyph.draw(TransformPen(pen, (1, 0, 0, 1, x, 0)))
        x += glyph.width + 110
    return f'<path transform="translate(194 92) scale({892/(x-110):.7f} -.037)" d="{pen.getCommands()}"/>'

parts = ['''<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="1280" height="448">
<defs>
<linearGradient id="gold" x2="0%" y2="100%"><stop stop-color="#f9da78"/><stop offset=".3" stop-color="#fff3b1"/><stop offset=".75" stop-color="#e89938"/><stop offset="1" stop-color="#ffd67a"/></linearGradient>
<g id="bluff"><path d="M-39 -22H-12V-27H34V-12H24Q9 3 24 18H30V26H-25V18H-19Q0 -7 -19 -9Z"/></g>
<g id="wood"><path d="M0 -11C-29 -32 -43 5 -14 28Q-9 31 0 27Q14 35 22 20C44 -14 17 -28 0 -11M1 -16Q2 -35 23 -31Q19 -17 1 -16M-3 -14L-11 -30H-5L0 -14Z"/></g>
<g id="bend"><path d="M9 -33A34 34 0 1 0 29 19A29 29 0 0 1 9 -33M20 -25L23 -14 34 -11 23 -8 20 3 17 -8 6 -11 17 -14Z"/></g>
<g id="filigree" fill="none" stroke="url(#gold)" stroke-width="3">
<path d="M0 0H328Q346 -14 358 0T393 0Q410 -10 421 0T459 0Q471 -14 486 0H816"/>
<path d="M374 0Q408 -10 408 0T442 0M408 -6L415 0 408 6 401 0Z"/>
</g>
<g id="edge">
<path d="M0 -46V-28L10 -18M0 46V28L10 18" stroke="#f8c370" stroke-width="3" fill="none"/>
<path d="M0 -13L8 0 0 13 -8 0Z" fill="url(#gold)"/>
</g>
</defs>
<rect width="1280" height="448" fill="#422618"/>''']
for i, (title, color, left, right) in enumerate([
    ("VALLEY LIMITED", "#184c42", "bluff", "wood"),
    ("CANYON MAIL", "#842d20", "bluff", "bend"),
    ("ORCHARD FLYER", "#213e64", "wood", "bend"),
]):
    parts.append(f'''<g transform="translate(0 {128*i})">
<rect x="5" y="5" width="1270" height="118" rx="12" fill="{color}" stroke="url(#gold)" stroke-width="8"/>
<rect x="15" y="15" width="1250" height="98" rx="8" fill="none" stroke="#ffc968" stroke-width="2"/>
<use xlink:href="#filigree" transform="translate(232 26)"/>
<use xlink:href="#filigree" transform="translate(1048 103) rotate(180)"/>
<g id="text{i}" fill="url(#gold)">{lettering(title)}</g>''')
    for x, symbol, flip in [(86,left,1),(1194,right,-1)]:
        parts.append(f'''<g transform="translate({x} 64)">
<circle r="49" fill="{color}" stroke="#ffdb83" stroke-width="5"/>
<circle r="42" fill="none" stroke="#e8a752" stroke-width="2"/>
<use xlink:href="#{symbol}" fill="url(#gold)"/>
<use xlink:href="#edge" transform="translate({flip*78} 0) scale({flip} 1)"/>
</g>''')
    parts.append('</g>')
parts.append('''<rect y="390" width="1280" height="54" fill="#c18839"/></svg>''')
Path("art/sister_boards.svg").write_text("\n".join(parts)+"\n")
