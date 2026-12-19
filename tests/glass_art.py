"""Three leaded glass motifs for each of the Main Street doors."""
from math import pi, sin, cos
from random import Random
from PIL import Image, ImageDraw

rng = Random(1887)
lead = "#231f2a"
gold = "#fad890"
atlas = Image.new("RGB", (768, 768))
for shop in range(3):
    for color, (light, mid, deep) in enumerate([
        ("#ffe575", "#f9a32f", "#be4616"),
        ("#a0e084", "#21b984", "#076757"),
        ("#63cffe", "#3879dd", "#30228c"),
    ]):
        tile = Image.new("RGB", (512,512), lead)
        d = ImageDraw.Draw(tile)

        def pt(k, radius):
            a = k*pi/12
            return (256+radius*sin(a),256-radius*cos(a))

        def piece(points, paint, width=9):
            d.polygon(points, fill=paint)
            d.line(points+[points[0]],fill=lead,width=width,joint="curve")

        def disk(r, paint, x=256, y=256):
            d.ellipse((x-r,y-r,x+r,y+r),fill=paint,outline=lead,width=9)

        for k in range(0,24,3):
            piece([pt(k,0),pt(k,380),pt(k+3,380)], mid if k%2 else deep)
        for inset, width, ink in [(6,21,lead),(23,15,light),(35,7,lead)]:
            d.rectangle((inset,inset,511-inset,511-inset),outline=ink,width=width)
        for x in (51,461):
            for y in (51,461):
                disk(27, gold, x,y)
        if shop==0:
            piece([pt(k,216) for k in range(0,24,6)], light)
            piece([pt(k,187) for k in range(0,24,6)], mid)
        elif shop==1:
            for k in range(0,24,3):
                piece([pt(k,15),pt(k-2,134),pt(k,214),pt(k+2,134)],light if k%2 else mid)
        else:
            piece([pt(k,218 if k%3==0 else 142) for k in (1.5*i for i in range(16))],gold)
        disk(149, deep)
        disk(127, mid)
        if color==0:
            for k in range(0,24,2):
                piece([pt(k-1,61),pt(k,116),pt(k+1,61)],light,5)
            disk(78,gold)
        elif color==1:
            piece([(256,140),(324,234),(315,298),(256,368),(197,298),(188,234)],light)
            d.line([(256,189),(256,364)],fill=lead,width=7)
            for side in (-1,1):
                for y in (252,299):
                    d.line([(256,y+16),(256+side*51,y-26)],fill=lead,width=7)
        else:
            piece([pt(k,123 if k%6==0 else 43) for k in range(0,24,3)],"#ffefd3")
        # Irregular ripples from hand-blown sheet glass.
        pixels = tile.load()
        for y in range(512):
            for x in range(512):
                wave = sin(x*.069+1.2*sin(y*.034))+sin(y*.094+x*.027)
                tint = 0.95+0.036*wave+0.081*sin((x+y)*.014)+rng.uniform(-.064,.064)
                pixels[x,y] = tuple(min(255,round(c*tint)) for c in pixels[x,y])
        atlas.paste(tile.resize((256,256),Image.Resampling.LANCZOS),(color*256,shop*256))
atlas.save("art/glass.png")
