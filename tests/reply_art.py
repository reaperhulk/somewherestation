"""Engraved stationery for Copy No. 61. Run from the project root with Pillow."""
from pathlib import Path
import ast
from math import sin, cos, pi
from PIL import Image, ImageDraw, ImageFont

source = Path("copy_61.gd").read_text()
letters = ast.literal_eval(source.split("const LETTERS := ")[1].split("\n}")[0]+"}")
script = "/usr/share/fonts/opentype/urw-base35/Z003-MediumItalic.otf"
bold = "DejaVuSerifCondensed-Bold.ttf"
body = "DejaVuSerifCondensed.ttf"
for town, (place, office, signer, color) in enumerate([
        ("Red Bluff", "The Barber Shop", "The barber", "#933126"),
        ("Cottonwood", "District School", "Mrs. Reed", "#145044"),
        ("Silver Bend", "The Infirmary", "The night nurse", "#224265")]):
    paper = "#f6e4c1"
    pen = "#152a42"
    image = Image.new("RGB", (900, 1950), paper)
    d = ImageDraw.Draw(image)

    def text(x, y, word, size, font=bold, ink=color):
        d.text((x, y), word, ink, font=ImageFont.truetype(font, size), anchor="mm")

    def line(*points, width=3, ink=color):
        d.line(points, ink, width)

    # Railroad seal and cancellation
    for radius in [68, 62, 39]:
        d.ellipse((780-radius, 86-radius, 780+radius, 86+radius), outline=color, width=3)
    for i in range(24):
        a = i*pi/12
        x, y = 780+51*cos(a), 86+51*sin(a)
        d.ellipse((x-3, y-3, x+3, y+3), color)
    text(780, 70, "R.R.", 20)
    text(780, 100, "1887", 23)
    for i in range(3):
        line(*[(622+x, 74+i*14+6*sin(x*.054)) for x in range(120)], width=4)
    # Hatched landscape behind the town's emblem
    for y in range(86, 136, 6):
        line((47+(y-86)//3, y), (194-(y-86)//3, y), width=2)
    d.polygon([(47,90),(77,44),(94,44),(100,65),(145,65),(152,33),(168,33),(190,90)], color)
    for x in range(92,155,6):
        line((x,66),(x,90),width=2,ink=paper)
    d.ellipse((109,27,135,53), color)
    if town==0:
        d.polygon([(40,94),(195,94),(169,118),(65,118)],paper,color,4)
        line((70,105),(162,105),width=5)
        line((89,86),(104,64),(141,64),(153,94),width=6)
        line((145,88),(195,124),width=5)
    elif town==1:
        d.rectangle((79,80,161,126),paper,color,4)
        d.rectangle((109,91,131,125),color)
        for x in [88,139]: d.rectangle((x,91,x+12,105),color)
        d.rectangle((111,52,129,78),color)
        d.polygon([(65,84),(120,46),(175,84)], color, paper,3)
        d.polygon([(105,52),(120,32),(135,52)], color)
    else:
        line((42,126),(196,47),width=8,ink=paper)
        line((42,126),(196,47),width=3)
        line((115,89),(115,102),width=5)
        d.rectangle((94,99,137,128),paper,color,4)
        d.rectangle((101,104,130,114),color)
    text(415,57,office,46)
    text(415,119,place.upper(),27,body)
    line((40,154),(860,154),width=4)
    line((40,162),(860,162),width=2)
    text(167,213,"THE PENNY WHISTLE",19)
    text(167,242,"C O P Y    N o .    6 1",17,body)
    text(650,220,signer,65,script,pen)
    row = 0
    for key in sorted(letters):
        if key%3!=town: continue
        for message in letters[key]:
            for size in range(56,39,-1):
                font = ImageFont.truetype(script,size)
                lines = [""]
                for word in message.split():
                    trial = (lines[-1]+" "+word).strip()
                    if d.textlength(trial,font=font)>788: lines.append(word)
                    else: lines[-1] = trial
                if len(lines)<=4: break
            assert len(lines)<=4
            y = 270+280*row
            for i in range(4):
                line((40,y+62+65*i),(860,y+62+65*i),width=2,ink="#bcae93")
                if i<len(lines):
                    baseline = (53,y+58+65*i)
                    x0,y0,x1,y1 = d.textbbox(baseline,lines[i],font=font,anchor="ls")
                    assert 27<x0<x1<872 and y<=y0<y1<y+280, lines[i]
                    d.text(baseline,lines[i],pen,font=font,anchor="ls")
            row += 1
    assert row==6
    image.save("art/reply_%d.png"%town)
