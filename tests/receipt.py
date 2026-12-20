"""Typeset the Juniper receipt, with four signature strips and a date case."""
from math import cos, sin, pi
from random import Random

from PIL import Image, ImageDraw, ImageFont

page = Image.new("RGB", (768, 1152), "#f5deb0")
pen = ImageDraw.Draw(page)
navy, rust, rule, gold = "#193538", "#953c24", "#ae7c42", "#c38b39"
serif, bold, script = "DejaVuSerif.ttf", "DejaVuSerif-Bold.ttf", "LiberationSerif-BoldItalic.ttf"


def line(x, y, text, size, color=navy, font=bold, anchor="mm"):
    pen.text((x, y), text, color, font=ImageFont.truetype(font, size), anchor=anchor)


def star(x, y, radius, color):
    points = []
    for n in range(16):
        r = radius if n % 2 == 0 else radius * .37
        points.append((x+r*cos(pi*n/8), y+r*sin(pi*n/8)))
    pen.polygon(points, color)


for offset, shade, weight in [(6, rule, 2), (20, navy, 5), (29, navy, 2), (35, gold, 2)]:
    pen.rectangle((offset, offset, 767-offset, 831-offset), outline=shade, width=weight)
for x in (45, 723):
    for y in (45, 787):
        pen.ellipse((x-17, y-17, x+17, y+17), "#f6dca1", navy, 2)
        star(x, y, 15, rust)
line(384, 79, "S O M E W H E R E     •     1 8 8 7", 24, rust)
line(384, 145, "JUNIPER HALT", 59)
for x in (84, 684):
    star(x, 145, 20, gold)
for y in (197, 203, 294, 580, 586, 741):
    pen.line((61, y, 707, y), rule, 2)
line(384, 244, "Porter’s Receipt", 59, rust, script)
line(104, 326, "ARTICLE", 24, navy, bold, "lm")
line(550, 326, "DAY RETURNED", 24)
pen.line((397, 295, 397, 580), rule, 2)
for i, item in enumerate(["Seed book", "Blue scarf", "Song roll", "Spectacles"]):
    y = 354 + 56*i
    pen.line((61, y, 707, y), rule, 1)
    star(84, y+28, 9, rust)
    line(108, y+26, item, 32, navy, bold, "lm")
    pen.rectangle((413, y+4, 692, y+52), "#f9e6bc")
line(384, 619, "S I G N E D    B Y    T H E    P O R T E R", 20, rust)
line(384, 768, "VALLEY  RAILWAY     •     BAGGAGE  OFFICE", 22)
for i, (name, ink) in enumerate(zip(["Peaches", "Copper", "Tick", "Mica"],
                                    ["#b64714", "#a63b21", "#186160", "#4051a1"])):
    y = 872 + 80*i
    line(129, y-3, name, 61, ink, script)
    for x, tilt in [(303, -.25), (396, .24)]:
        for dx, dy, r in [(0, 10, 17), (-11, 15, 9), (11, 15, 9),
                          (-24, -7, 7), (-9, -20, 8), (9, -20, 8), (24, -7, 7)]:
            u = x+dx*cos(tilt)-dy*sin(tilt)
            v = y+dx*sin(tilt)+dy*cos(tilt)
            pen.ellipse((u-r, v-r, u+r, v+r), ink)
pen.rectangle((468, 835, 767, 995), "#f9e6bc")
for n in range(10):
    line(495 + 60*(n % 5), 873 + 76*(n//5), str(n), 52, "#254456", script)
# Age the paper very lightly, keeping the fine strokes legible at half size.
rng = Random(1887)
for _ in range(23000):
    x, y = rng.randrange(768), rng.randrange(1152)
    pen.point((x, y), tuple(max(0, v-rng.randrange(8, 30)) for v in page.getpixel((x, y))))
page.save("art/porter_receipt.png", optimize=True)
