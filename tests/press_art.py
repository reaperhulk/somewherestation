"""Print The Penny Whistle and its nine interchangeable articles. Requires Pillow."""
from pathlib import Path
import json
import math
import random
from PIL import Image, ImageDraw, ImageFont

paper, ink, red = "#fff0cf", "#192426", "#952d1d"
art = Image.new("RGB", (1800, 1120), paper)
d = ImageDraw.Draw(art)
rng = random.Random(1887)
source = Path("traveling_press.gd").read_text()


def rows(name):
    return json.loads(source.split("const "+name+" := ", 1)[1].split("\n]", 1)[0]+"]")


def font(size, style="-Bold"):
    return ImageFont.truetype("DejaVuSerifCondensed"+style+".ttf", size)


def title(x, y, word, width, size, color=ink, style="-Bold"):
    face = font(size, style)
    while d.textlength(word, font=face)>width:
        size -= 1
        face = font(size, style)
    d.text((x, y), word, color, font=face, anchor="mm")


def copy(x, y, text, height):
    for size in range(24, 13, -1):
        face = font(size, "")
        lines = [""]
        for word in text.split():
            trial = (lines[-1]+" "+word).strip()
            if d.textlength(trial, font=face)>250:
                lines.append(word)
            else:
                lines[-1] = trial
        if len(lines)*(size+2)<=height:
            break
    assert len(lines)*(size+2)<=height
    for i, line in enumerate(lines):
        d.text((x+5, y+i*(size+2)), line, ink, font=face, anchor="lt")


def circle(x, y, radius, color):
    d.ellipse((x-radius, y-radius, x+radius, y+radius), color)


def line(a, b, width=4, color=ink):
    d.line((a,b),color,width)


def box(x, y, w, h, color=ink):
    d.rectangle((x,y,x+w,y+h),color)


for y, w in [(30,5),(40,2),(137,3),(181,5),(548,5),(555,2),(1014,2),(1069,5)]:
    box(37,y,826,w)
title(450,86,"The Penny Whistle",810,93)
title(158,158,"VOL. I     •     NO. 1",220,23)
title(450,158,"SOMEWHERE,  1887",332,30,red)
title(749,158,"ONE PENNY",194,23)
# Two-color relief print. Cut the mesas and smoke out of a lined sky.
for y in range(209,435,8):
    line((56,y),(844,y),1,red)
circle(650,323,105,paper)
circle(650,323,91,red)
for x,y,w in [(52,266,124),(157,317,92),(716,288,130),(656,342,77)]:
    d.polygon([(x,449),(x,y+96),(x+w*.22,y+65),(x+w*.28,y+8),
               (x+w*.34,y),(x+w*.8,y),(x+w*.84,y+54),(x+w,y+91),(x+w,449)],ink)
    for j in range(7):
        u = x+w*(.32+j*.035)
        line((u,y+5+rng.randrange(15)),(u-9,y+48+rng.randrange(32)),rng.randrange(1,5),paper)
for x in range(60,843,15):
    line((x,452),(x,438-rng.randrange(29)),8)
box(53,449,794,10)
for x in range(64,839,32):
    line((x,470),(x+7,486),14)
box(52,464,796,5)
box(52,486,796,4)
# Smoke, diamond stack, domes, windowed cab, and tender.
for j in range(13):
    x, y = 252+j*22, 286-min(57,j*9)
    circle(x,y,16+(j*7)%13,paper)
    circle(x+2,y+4,10+(j*7)%13,ink)
for x in [339,412]:
    circle(x,335,26,ink)
    box(x-26,335,52,31)
    box(x-24,330,48,5,paper)
d.polygon([(222,301),(279,301),(265,338),(270,359),(232,359),(236,337)],ink)
box(224,309,54,5,paper)
box(185,351,340,69)
box(189,366,287,5,paper)
for x in [207,291,369,449]:
    box(x,353,6,51,paper)
box(473,302,141,120)
box(460,293,168,12)
for x in [487,550]:
    box(x,317,48,49,paper)
    box(x+22,317,4,49)
box(461,376,146,3,paper)
title(539,397,"7",56,42,paper)
box(624,361,164,69)
title(706,392,"VALLEY",142,27,paper)
box(155,416,647,12)
d.polygon([(160,420),(192,420),(192,462),(119,462)],ink)
for x in [133,146,159,172]:
    line((x,457),(x+22,428),4,paper)
for x,r in [(221,23),(273,23),(375,47),(522,47),(668,23),(749,23)]:
    y = 461-r
    circle(x,y,r+4,paper)
    circle(x,y,r,ink)
    circle(x,y,r-6,paper)
    for k in range(6):
        a = k*math.pi/3
        line((x,y),(x+int(r*math.cos(a)),y+int(r*math.sin(a))),5)
    circle(x,y,10,ink)
    circle(x,y,5,paper)
line((375,428),(522,428),7,red)
title(450,519,"No. 7    •    Cut in pear wood by Alma",758,31,ink,"-BoldItalic")
title(450,1041,"Printed on the Valley Railway",738,32,red,"-BoldItalic")
for x in (312,587):
    line((x,570),(x,997),3)
towns = ["RED BLUFF","COTTONWOOD","SILVER BEND"]
news, notes = rows("NEWS"), rows("FOOT")
for i, headline in enumerate(["A dollar press","In pear wood","The dog report"]):
    title(175+275*i,607,headline,247,36)
    box(50+275*i,637,250,3,red)
    x = 925+280*i
    for town in range(3):
        y = 9+216*town
        title(x+130,y+18,towns[town],252,27,red)
        copy(x,y+41,news[i][town],166)
        y = 665+139*town
        title(x+130,y+16,"FREIGHT  /  "+towns[town],250,22,red)
        copy(x,y+38,notes[i][town],95)
art.save("art/penny_whistle.png",optimize=True)
