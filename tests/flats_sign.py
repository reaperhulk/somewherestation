"""Cider Flats packing house. Two masks for cream letters and gold leaf."""
from PIL import Image, ImageDraw, ImageFont

board = Image.new("RGB", (1024, 160))
pen = ImageDraw.Draw(board)
cream, gold, clear = (255, 0, 0), (0, 255, 0), (0, 0, 0)
for d, width in [(5, 4), (14, 2)]:
    pen.polygon([(d+12, d), (1011-d, d), (1023-d, 12+d), (1023-d, 147-d),
                 (1011-d, 159-d), (d+12, 159-d), (d, 147-d), (d, 12+d)],
                outline=gold, width=width)

for x in (82, 941):
    for side in (-1, 1):
        center = x + side*13
        pen.ellipse((center-27, 60, center+27, 122), fill=cream)
    pen.line([(x-1, 74), (x-5, 48), (x-12, 40)], fill=gold, width=6)
    pen.polygon([(x+1, 59), (x+9, 40), (x+35, 34), (x+25, 52)], fill=gold)
    pen.arc((x-32, 68, x+1, 109), 164, 262, fill=clear, width=5)
    for y in (39, 116):
        pen.regular_polygon((x-45, y, 7), 4, rotation=45, fill=gold)
        pen.regular_polygon((x+45, y, 7), 4, rotation=45, fill=gold)

font = ImageFont.truetype("DejaVuSerif-Bold.ttf", 90)
text = "CIDER FLATS"
tracking = (718 - sum(font.getlength(c) for c in text))/(len(text)-1)
x = 153
for c in text:
    pen.text((x+3, 117), c, fill=(0, 120, 0), font=font, anchor="ls")
    pen.text((x, 112), c, fill=cream, font=font, anchor="ls")
    x += font.getlength(c)+tracking
left, top, right, bottom = board.getchannel("R").crop((140, 0, 884, 160)).getbbox()
assert 24 < top < 60 and 100 < bottom < 136
board.save("art/flats_sign.png")
