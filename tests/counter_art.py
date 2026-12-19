"""Set the eight letterpress forms and strike the service bell."""
from pathlib import Path
from fontTools.ttLib import TTFont
from fontTools.pens.svgPathPen import SVGPathPen
import numpy as np
import wave

font = TTFont("/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf")
glyphs = font.getGlyphSet()
cmap = font.getBestCmap()
art = ['<svg xmlns="http://www.w3.org/2000/svg" width="2048" height="512" viewBox="0 0 2048 512">']
emit = art.append
paths = {}
def type_line(x, y, width, height, text, ink):
    if text not in paths:
        offset, lines = 0, []
        for char in text:
            glyph = glyphs[cmap[ord(char)]]
            pen = SVGPathPen(glyphs)
            glyph.draw(pen)
            if char != ' ':
                lines.append(f'<path transform="translate({offset} 0)" d="{pen.getCommands()}"/>')
            offset += glyph.width + 80
        paths[text] = (offset, "".join(lines))
    length, commands = paths[text]
    emit(f'<g fill="{ink}" transform="translate({x-width/2} {y}) scale({width/length:.6f} {-height/1500:.6f})">{commands}</g>')

for i, ink in enumerate(["#204638","#8b311e"]):
    for j, town in enumerate(["SELECT TOWN","RED BLUFF","COTTONWOOD","SILVER BEND"]):
        emit(f'<g transform="translate({j*512} {i*256})">')
        paper = ["#ffe4ae","#f8c493"][i]
        emit(f'<rect width="512" height="256" fill="{paper}"/>')
        for k in [12,19]:
            emit(f'<rect x="{k}" y="{k}" width="{512-2*k}" height="{256-2*k}" rx="11" fill="none" stroke="{ink}" stroke-width="{5 if k==12 else 2}"/>')
        emit(f'<path d="M30 78H404M30 163H404M30 168H404" stroke="{ink}" stroke-width="3"/>')
        for y in range(20,240,15):
            emit(f'<circle cx="416" cy="{y}" r="3" fill="{ink}"/>')
        type_line(217,62,305,24,"SOMEWHERE RAILWAY",ink)
        type_line(217,140,344,42,town,ink)
        type_line(217,211,254,22,["PASSENGERS","FREIGHT"][i],ink)
        for x in (51,383):
            emit(f'<path d="M{x} 183l10 17 -10 17 -10 -17Z" fill="{ink}"/>')
        emit('<g transform="translate(470 128) rotate(-90)">')
        type_line(0,0,140,26,"1887",ink)
        emit('</g></g>')
emit('</svg>')
Path('art/counter.svg').write_text('\n'.join(art)+'\n')

rate = 44100
t = np.arange(rate*2)/rate
tone = sum(a*np.sin(2*np.pi*f*t)*np.exp(-d*t) for f,a,d in [
    (1210,1,2.8),(1214,.64,3.3),(2243,.48,5.3),(3420,.22,7),(4599,.18,11)])
tone += .22*np.random.default_rng(1887).normal(size=t.size)*np.exp(-220*t)
tone *= (1-np.exp(-3000*t))*np.minimum(1,(2-t)*12)
with wave.open("audio/counter.wav","wb") as out:
    out.setparams((1,2,rate,len(t), "NONE",""))
    out.writeframes(np.round(tone/max(abs(tone))*26000).astype("<i2").tobytes())
