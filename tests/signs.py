"""Typeset coverage masks for painted signs on the depot and Main Street."""
from PIL import Image, ImageDraw, ImageFont

mask = Image.new("L", (1024, 768))
pen = ImageDraw.Draw(mask)
for i, text in enumerate(("SOMEWHERE", "FREIGHT", "MERCANTILE", "COPPER HOTEL")):
    y = 192*i + 96
    allowed = 860 if i == 3 else 790
    spacing = 5 if i == 3 else 12
    for size in range(148, 50, -1):
        font = ImageFont.truetype("DejaVuSerif-Bold.ttf", size)
        width = sum(font.getlength(c) for c in text) + spacing*(len(text)-1)
        if width <= allowed:
            break
    start = (1024-width)/2
    for letter in text:
        pen.text((start, y), letter, fill=255, font=font, anchor="lm")
        start += font.getlength(letter)+spacing
    for offset, weight in ((13, 5), (23, 2)):
        pen.rectangle((offset, y-96+offset, 1023-offset, y+95-offset), outline=164, width=weight)
    for x in (56, 968):
        pen.polygon([(x-14,y), (x,y-23), (x+14,y), (x,y+23)], fill=195)
mask.save("art/signs.png", optimize=True)
