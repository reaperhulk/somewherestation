"""Typeset the newsstand atlas. Run from the project root with Pillow and DejaVu."""
import random
import re
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

rng = random.Random(1887)
stock = "#efdfb6"
ink = "#2c211e"
gold = "#f2c775"
red = "#78261c"
atlas = Image.new("RGB", (1024, 1536), stock)
pen = ImageDraw.Draw(atlas)


def line(x, y, width, size, text, color=ink, face="Serif-Bold"):
    while True:
        font = ImageFont.truetype(f"DejaVu{face}.ttf", size)
        if font.getlength(text) <= width:
            break
        size -= 1
    pen.text((x, y), text, fill=color, font=font, anchor="mm")


def border(x, y, w, h, color):
    for inset, weight in [(7, 4), (15, 1)]:
        pen.rectangle((x+inset, y+inset, x+w-inset, y+h-inset), outline=color, width=weight)


def star(x, y, radius, color):
    pen.regular_polygon((x, y, radius), 4, fill=color)
    pen.regular_polygon((x, y, radius), 4, rotation=45, fill=color)


towns = ["RED BLUFF", "COTTONWOOD", "SILVER BEND"]
titles = [
    ["Young Printers", "Orchard Revived", "Stars Over the Bluff"],
    ["A Leaf in May", "The Bees Arrive", "Lantern Walk"],
    ["Railway March", "Peaches for All", "On Star Time"],
]
for town, name in enumerate(towns):
    x = town * 256
    border(x, 0, 256, 384, ink)
    line(x+128, 36, 203, 17, name)
    line(x+128, 68, 211, 42, "Gazette")
    pen.line((x+21, 95, x+235, 95), fill=ink, width=4)
    line(x+128, 120, 208, 18, "VALLEY EDITION", red)
    for col in range(3):
        left = x+23+col*73
        for j in range(32):
            y = 145+j*7
            pen.line((left, y, left+rng.randint(39 if j%6==5 else 58, 64), y), fill=ink, width=3)
    for site, title in enumerate(titles[town]):
        left, top = town*336, 576+site*144
        border(left, top, 336, 144, ink)
        line(left+168, top+39, 284, 21, name, red)
        line(left+168, top+86, 290, 32, title)
        pen.line((left+94, top+117, left+242, top+117), fill=ink, width=3)

pen.rectangle((768, 0, 1023, 383), fill=red)
border(768, 0, 256, 384, gold)
line(896, 86, 192, 21, "THE VALLEY", gold)
line(896, 136, 201, 42, "Gazette", gold)
star(896, 220, 38, gold)
line(896, 315, 180, 32, "1887", gold)
pen.rectangle((0, 384, 1023, 575), fill="#18323b")
border(0, 384, 1024, 192, gold)
line(512, 478, 734, 104, "G A Z E T T E", stock)
for x in [84, 940]:
    star(x, 480, 29, gold)

# Match the insertion order of the three NEWS dictionaries and WRITERS.
news = Path("second_uses.gd").read_text().split("const NEWS :=")[1].split("func neighbors")[0]
titles = re.findall(r'^\s*\d+:\["([^"]+)"', news, re.M)
writers = Path("correspondence.gd").read_text().split("const WRITERS :=")[1].split("]")[0]
names = re.findall(r'"([^"]+)"', writers)
assert len(titles)==45 and len(names)==9
for i, text in enumerate(titles+["A letter from "+name for name in names]+["HOME EDITION"]):
    x, y = i%4*256, 1024+i//4*36
    if i==54:
        pen.rectangle((x,y,x+255,y+35),fill=red)
        for dx in (31,225):
            star(x+dx,y+18,7,gold)
    line(x+128,y+17,167 if i==54 else 230,22 if i<45 else 17,text,
         ink if i<45 else (gold if i==54 else red))
    for dx in (7,249):
        pen.line((x+dx,y,x+dx,y+35),fill=ink,width=3)

atlas.save("art/press.png", optimize=True)
