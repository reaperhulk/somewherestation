"""Regenerate the Valley Railway gold leaf with Pillow and DejaVu Serif."""
import math
from PIL import Image, ImageDraw, ImageFont

# 512 pixels per model unit. Black is the tank enamel, white is gold leaf.
scale = 4
mask = Image.new("L", (1024 * scale, 384 * scale))
pen = ImageDraw.Draw(mask)


def box(*coords):
    return tuple(round(x * scale) for x in coords)


def disc(x, y, r, tone):
    pen.ellipse(box(x-r, y-r, x+r, y+r), fill=tone)


for y in (36, 348):
    for n in range(-9, 10):
        x = 512 + n * 51.2
        disc(x, y, 6, 16)
        disc(x, y-1, 4, 42)
        disc(x-1, y-2, 2, 85)

for inset, width, radius in [(0, 10, 22), (17, 3, 10)]:
    pen.rounded_rectangle(box(21+inset, 56+inset, 1003-inset, 328-inset),
                          radius=radius*scale, outline=236, width=width*scale)

# Raised center to the baseline, with a narrow bronze shade below.
font = ImageFont.truetype("DejaVuSerif-Bold.ttf", 130 * scale)
text = "VALLEY RAILWAY"
letters = Image.new("L", (1300 * scale, 120 * scale))
ImageDraw.Draw(letters).text((0, 0), text, font=font, anchor="lt", fill=255)
letters = letters.crop(letters.getbbox()).resize(box(814, 91), Image.Resampling.LANCZOS)
for dx, dy, tone in [(4, 7, 78), (0, 0, 255)]:
    for i in range(letters.width):
        y = round((127 + 31 * (2 * i / letters.width - 1)**2) * scale)
        strip = letters.crop((i, 0, i+1, letters.height))
        mask.paste(tone, (105*scale+i+dx*scale, y+dy*scale, 105*scale+i+dx*scale+1,
                         y+dy*scale+letters.height), strip)

for side in (-1, 1):
    for y, length, width in [(104, 310, 4), (117, 175, 2), (285, 310, 4), (272, 175, 2)]:
        x = 512 + side * (417 if y < 192 else 35)
        pen.line(box(x, y, x + length * (-side if y < 192 else side), y),
                 fill=221, width=width*scale)

for x, y, radius in [(75, 192, 22), (949, 192, 22), (512, 279, 25)]:
    points = []
    for n in range(16):
        angle = n * math.pi / 8
        r = radius * (0.32 if n % 2 else 0.66 if n % 4 else 1)
        points.append(box(x+r*math.cos(angle), y+r*math.sin(angle)))
    pen.polygon(points, fill=245)
    disc(x, y, 4, 30)

mask.resize((1024, 384), Image.Resampling.LANCZOS).save("art/tender.png")
