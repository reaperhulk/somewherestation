"""Print the three Sunday lunch spreads as a single Godot texture."""
from fontTools.ttLib import TTFont
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.roundingPen import RoundingPen

# Bake the lettering into the sheet so Godot can load it without system fonts.
family = "/usr/share/texmf/fonts/opentype/public/lm/lmroman10-"
fonts = [TTFont(family+style+".otf") for style in ["bold", "italic"]]
ink = "#372519"


def typeface(text, x, y, width, pt, style=0, c=ink):
    font = fonts[style]
    shapes = font.getGlyphSet()
    glyphs = [font.getBestCmap()[ord(ch)] for ch in text]
    length = sum(shapes[j].width for j in glyphs)
    scale = min(pt * (1.0 / font["head"].unitsPerEm), width / length)
    x -= scale * length / 2
    pen = SVGPathPen(shapes)
    rounded = RoundingPen(pen, roundFunc=lambda p: round(p, 1))
    for j in glyphs:
        shapes[j].draw(TransformPen(rounded, (scale, 0, 0, -scale, x, y)))
        x += scale * shapes[j].width
    print(f'<path fill="{c}" d="{pen.getCommands()}"/>')


print('<svg xmlns="http://www.w3.org/2000/svg" width="800" height="1440" viewBox="0 0 800 1440">')
print('<path fill="#f7dda6" d="M0 0H800V1440H0Z"/>')
for i,(guest,bread,filling,extra,caption,c,crust,center,sauce) in enumerate([
    ('Red Bluff','Wheat','Ham','Mustard','For my brother','#983522','#db9449','#dc7963','#f2b221'),
    ('Silver Bend','Cornbread','Cheese','Pickle','For my sister','#11574e','#eeaf45','#ed811f','#7e962c'),
    ('Cottonwood','Rye','Egg','Chile','For the school','#36496a','#98532b','#ffedbd','#af2e16')]):
    print(f'<g transform="translate(0 {480*i})">')
    for x in [25,425]:
        print(f'<rect x="{x}" y="21" width="350" height="438" fill="none" stroke="{c}" stroke-width="4"/><rect x="{x+8}" y="29" width="334" height="422" fill="none" stroke="{c}" stroke-width="1.8"/>')
        for dx in (8,342):
            for y in (29,451):
                print(f'<circle cx="{x+dx}" cy="{y}" r="8" fill="{c}"/>')
    typeface("S U N D A Y",200,91,286,40,c=c)
    typeface("LUNCH",200,155,290,73)
    typeface(caption,200,384,300,43,1,c)
    typeface("CIDER  FLATS",200,427,218,24)
    print(f'''<g transform="translate(200 257) rotate(-7) scale(.865)" stroke="{ink}" stroke-width="4" stroke-linejoin="round">
 <path d="M-150 5L0 76L150 5V26L0 98L-150 26Z" fill="{crust}"/>
 <path d="M-153 3L-112 7L-92 -4L-43 5L20 -11L155 4L123 40L99 34L76 52L43 45L12 78L-33 56L-65 64L-92 28L-130 35Z" fill="{sauce}"/>
 <path d="M-137 -20L137 -20Q166 2 128 18Q122 34 89 32Q75 52 36 44Q4 77 -41 39Q-85 49 -100 23Q-159 27 -137 -20Z" fill="{center}"/>
 <path d="M-147 -33L145 -33L145 -6L0 53L-147 -6Z" fill="{crust}"/>
 <path d="M-147 -33Q-153 -62 -105 -61L-65 -82Q-32 -117 4 -102L145 -33L0 26Z" fill="#ffe1a0"/>
 <path d="M-119 -32L-3 -84L119 -33L0 12Z" fill="{crust}" opacity=".48" stroke="none"/>
 <path d="M-52 -44l12 -5m5 17l14 -4m41 -21l11 6m-47 33l13 5m33 -13l12 -6m-37 -9l7 3M1 30v19" stroke-linecap="round"/>
 </g>''')
    typeface('N o .   '+str(i+1),600,91,240,43,c=c)
    for k,v in enumerate([bread,filling,extra]):
        y=160+74*k
        typeface(v,600,y,285,52,0,ink)
        print(f'<path d="M468 {y+14}h264" stroke="{c}" stroke-width="2" opacity=".65"/>')
    print(f'<path d="M484 365h88l28 -12 28 12h88l-88 5-28 12-28 -12Z" fill="{c}"/>')
    typeface(guest,600,427,276,42,1,c)
    print('</g>')
print('</svg>')
