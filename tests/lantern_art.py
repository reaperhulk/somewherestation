"""Etch the three school charts into colored lantern glass."""
from math import cos, sin, pi
from pathlib import Path
import re
from PIL import Image, ImageDraw

art = Image.new("RGB", (768, 256))
lines = Path("star_map.gd").read_text().split("const POINTS := [")[1].split("const OFFSET")[0]
charts = [re.findall(r"Vector2\((\d+),(\d+)\)", line) for line in lines.splitlines() if "Vector2" in line]
assert list(map(len, charts)) == [7, 5, 7]
for i, pairs in enumerate(charts):
    dark, mid = [("#123465", "#2971bb"), ("#145054", "#1a9384"), ("#632142", "#c44f38")][i]
    tile = Image.new("RGB", (512,512), dark)
    d = ImageDraw.Draw(tile)
    for j in range(20):
        def ray(k):
            return (256+400*sin(k*pi/10),256+400*cos(k*pi/10))
        d.polygon([(256,256),ray(j),ray(j+1)], fill=mid if j%2 else dark)
    for inset, color, width in [(49,"#fec05f",13),(69,"#231a22",8),(80,"#ffc367",4)]:
        d.rounded_rectangle((inset,inset,511-inset,511-inset),48,outline=color,width=width)
    for x in (97,415):
        for y in (97,415):
            d.ellipse((x-12,y-12,x+12,y+12),fill="#ffe38a")
    pts = [(round(256+(int(x)-305)*.57),round(256+(int(y)-105)*1.46)) for x,y in pairs]
    paths = [pts]
    if i==0: paths.append([pts[3],pts[6]])
    if i==2: paths.extend([[pts[0],pts[4]],[pts[2],pts[6]]])
    for path in paths:
        d.line(path,"#271a29",15)
        d.line(path,"#ffbf58",8)
    for x,y in pts:
        d.ellipse((x-17,y-17,x+17,y+17),fill="#fff6d3",outline="#48252c",width=3)
        d.polygon([(x-25,y),(x-7,y-7),(x,y-32),(x+7,y-7),(x+25,y),(x+7,y+7),(x,y+32),(x-7,y+7)],"#fff8d2")
    art.paste(tile.resize((256,256),Image.Resampling.LANCZOS),(256*i,0))
art.save("art/lanterns.png")
