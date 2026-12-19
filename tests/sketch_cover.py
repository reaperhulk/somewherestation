"""Draw the gilt lettering and tooling for the depot sketchbook."""
import math
from PIL import Image, ImageDraw, ImageFont

scale = 3
mask = Image.new("L", (768*scale, 512*scale))
pen = ImageDraw.Draw(mask)


def xy(*values):
    return tuple(round(v*scale) for v in values)


def title(y, words, size):
    font = ImageFont.truetype("DejaVuSerif-Bold.ttf", size*scale)
    pen.text(xy(405, y), words, font=font, anchor="mm", fill=255)


for d, width in [(20, 4), (30, 2)]:
    pen.rounded_rectangle(xy(42+d, d, 768-d, 512-d), 15*scale, outline=240, width=width*scale)
for x in (90, 720):
    for y in (48, 464):
        pen.ellipse(xy(x-9, y-9, x+9, y+9), outline=248, width=3*scale)
for y, gap in [(80, 142), (420, 95)]:
    for sign in (-1, 1):
        cx = 405+sign*(gap+24)
        for dy in (-4, 4):
            pen.line(xy(cx+sign*20, y+dy, 405+sign*276, y+dy), fill=224, width=2*scale)
        star = []
        for n in range(16):
            a = n*math.pi/8
            r = 5 if n%2 else 12 if n%4 else 18
            star.append(xy(cx+r*math.cos(a), y+r*math.sin(a)))
        pen.polygon(star, fill=255)
title(80, "V A L L E Y   R A I L W A Y", 18)
title(152, "SKETCHES", 74)
title(421, "1 8 8 7", 39)
for x in (195, 405, 615):
    pen.rounded_rectangle(xy(x-99, 222, x+99, 352), 8*scale, outline=255, width=3*scale)
mask.resize((768, 512), Image.Resampling.LANCZOS).save("art/sketch_cover.png")
