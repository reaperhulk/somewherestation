"""Set the nine numbered cells punched by counter.gd."""
from pathlib import Path
from fontTools.ttLib import TTFont
from fontTools.pens.svgPathPen import SVGPathPen

art = []
emit = art.append
font=TTFont('/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf')
glyphs=font.getGlyphSet()
ink='#173b35'
red='#9c3921'
gold='#cf8b36'
cream='#ffe2a4'


def letters(x,y,s,w,h,color=ink,space=95):
    names=[font.getBestCmap()[ord(c)] for c in s]
    size=sum(glyphs[n].width+space for n in names)-space
    emit(f'<g transform="translate({x-w/2} {y}) scale({w/size:.6f} {-h/1493:.6f})" fill="{color}">')
    a=0
    for n in names:
        pen=SVGPathPen(glyphs)
        glyphs[n].draw(pen)
        if pen.getCommands():emit(f'<path transform="translate({a} 0)" d="{pen.getCommands()}"/>')
        a+=glyphs[n].width+space
    emit('</g>')


emit('''<svg xmlns="http://www.w3.org/2000/svg" width="600" height="800">
<rect width="600" height="800" fill="#ffe2a4"/>
<path d="M16 16H584V784H16Z M31 31H569V769H31Z" fill="none" stroke="#173b35" stroke-width="5"/>
<path d="M40 40H560V760H40Z" fill="none" stroke="#c48a3c" stroke-width="4"/>
<path d="M55 52H545V130H55Z" fill="#173b35"/>
<path d="M54 150H139L165 170 139 190H54L80 170ZM546 150H461L435 170 461 190H546L520 170Z" fill="#9c3921"/>
<path d="M57 205H543M57 214H543M57 695H543M57 704H543" stroke="#173b35" stroke-width="4"/>
<path d="M220 226V680M380 226V680M58 375H542M58 525H542" stroke="#c48a3c" stroke-width="3"/>''')
letters(300,106,'VALLEY RAILWAY',417,33,cream)
letters(300,182,'CONDUCTOR',254,28,red,155)
for i,name in enumerate(['LOCAL','BEND','SCHOOL','BLUFF','LIMITED','MAIL','FLYER','HALT','FLATS']):
    x=140+160*(i%3); y=292+150*(i//3)
    emit(f'<circle cx="{x}" cy="{y}" r="46" fill="none" stroke="{gold}" stroke-width="5"/><circle cx="{x}" cy="{y}" r="37" fill="none" stroke="{red}" stroke-width="2"/>')
    letters(x,y+12,str(i+1),24,33,red)
    letters(x,y+69,name,min(132,len(name)*22),19)
letters(300,744,'PASS   •   1887',267,23,red,230)
emit('</svg>')
Path("art/conductor.svg").write_text("\n".join(art)+"\n")

# Same registration on both halves. The shader chooses the stamped or
# empty half per cell. Turning the ticket over reverses the columns.
from math import cos, sin, tau
art.clear()
blue = '#193856'
paper = '#f9edc9'
emit('<svg xmlns="http://www.w3.org/2000/svg" width="1200" height="800">')
for stamped in (0, 1):
    emit(f'<g transform="translate({600*stamped} 0)">')
    emit(f'<rect width="600" height="800" fill="{paper}"/>')
    emit(f'<rect x="13" y="13" width="574" height="774" fill="{blue}"/>')
    emit(f'<rect x="28" y="28" width="544" height="744" fill="none" stroke="{gold}" stroke-width="5"/>')
    emit(f'<rect x="46" y="206" width="508" height="486" fill="{paper}"/>')
    emit('<path d="M220 220V677M380 220V677M55 375H545M55 525H545" stroke="#b18b56" stroke-width="3"/>')
    letters(300, 93, 'VALLEY RAILWAY', 360, 26, cream, 240)
    letters(300, 166, 'RETURN', 276, 49, paper, 175)
    for x in (99,501):
        emit(f'<path transform="translate({x} 149)" d="M0 -34L7 -8 36 0 7 8 0 34 -7 8 -36 0 -7 -8Z" fill="{gold}"/>')
    for i, name in enumerate(['SCHOOL','BEND','LOCAL','MAIL','LIMITED','BLUFF','FLATS','HALT','FLYER']):
        x, y = 140+160*(i%3), 292+150*(i//3)
        if stamped:
            points = []
            for j in range(32):
                angle = tau*j/32
                r = 42 if j%2 else (54 if j%4 else 63)
                points.append(f'{x+r*cos(angle):.1f},{y+r*sin(angle)*.84:.1f}')
            emit(f'<polygon points="{" ".join(points)}" fill="{gold}" stroke="{red}" stroke-width="5"/>')
            emit(f'<circle cx="{x}" cy="{y}" r="39" fill="{blue}" stroke="{cream}" stroke-width="4"/>')
        else:
            emit(f'<circle cx="{x}" cy="{y}" r="42" fill="none" stroke="#a28b6c" stroke-width="4"/>')
        letters(x, y+69, name, min(132,len(name)*22), 19, blue)
    letters(300, 744, 'SECOND CROSSINGS', 403, 24, cream, 155)
    emit('</g>')
emit('</svg>')
Path("art/return_pass.svg").write_text("\n".join(art)+"\n")
