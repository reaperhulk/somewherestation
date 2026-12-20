"""Typeset the western platform board. Red holds cream, green holds gold."""
from PIL import Image, ImageDraw, ImageFont

board = Image.new("RGB", (1024, 128))
pen = ImageDraw.Draw(board)
gold = (0, 255, 0)
cream = (255, 0, 0)
for d, width in [(5, 4), (13, 2)]:
    pen.polygon([(d+10, d), (1023-d-10, d), (1023-d, d+10), (1023-d, 117-d),
                 (1013-d, 127-d), (d+10, 127-d), (d, 117-d), (d, d+10)],
                outline=gold, width=width)

# Gather the little needles in pairs along the stem, with three berries.
for side in [1, -1]:
    def point(x, y):
        return (x if side == 1 else 1023-x, y)
    pen.line([point(24, 64), point(116, 64)], fill=gold, width=3)
    for i in range(5):
        x = 50+13*i
        for direction in [-1, 1]:
            h = (14+4*i)*direction
            pen.polygon([point(x, 64), point(x-22, 64+h),
                         point(x-8, 64+h//2)], fill=gold)
    for x, y in [(52, 42), (52, 86), (112, 64)]:
        pen.ellipse(point(x-5*side, y-5)+point(x+5*side, y+5), fill=cream)

letters = "JUNIPER HALT"
font = ImageFont.truetype("DejaVuSerif-Bold.ttf", 78)
tracking = (762-sum(font.getlength(c) for c in letters))/(len(letters)-1)
bounds = font.getbbox("HALT")
y = 63-(bounds[1]+bounds[3])/2
x = 131
for letter in letters:
    pen.text((x+2, y+3), letter, fill=(0, 144, 0), font=font)
    pen.text((x, y), letter, fill=cream, font=font)
    x += font.getlength(letter)+tracking

board.save("art/halt_sign.png")
