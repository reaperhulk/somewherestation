"""Print three pairs of opening-day broadsides and their detachable slips."""
from math import cos, sin, pi
from random import Random
from PIL import Image, ImageDraw, ImageFont

sheet = Image.new("RGB", (1152, 1024))
rng = Random(1887)
cream, gold, dark = "#ffeab2", "#f8ad43", "#192d33"
inks = ["#9d3323", "#145649", "#244972"]
for town in range(3):
    for choice in range(2):
        ink = inks[town]
        card = Image.new("RGB", (384, 512), cream)
        pen = ImageDraw.Draw(card)

        def label(y, words, height, color=cream, width=320):
            while True:
                font = ImageFont.truetype("DejaVuSerif-Bold.ttf", height)
                if font.getlength(words) <= width:
                    break
                height -= 1
            pen.text((192, y), words, anchor="mm", font=font, fill=color)

        def dot(x, y, r, color):
            pen.ellipse((x-r, y-r, x+r, y+r), color)

        def line(points, color, width=4):
            pen.line(points, color, width, joint="curve")

        def box(rect, color):
            pen.rectangle(rect, color)

        def poly(points, color):
            pen.polygon(points, color)

        box((9, 9, 374, 409), ink)
        pen.rectangle((16, 16, 367, 401), outline=gold, width=2)
        for x in (28, 355):
            for y in (28, 389):
                dot(x, y, 6, gold)
                dot(x, y, 3, dark)
        label(43, ["RED BLUFF", "COTTONWOOD", "SILVER BEND"][town], 41)
        label(83, "•   O P E N I N G   D A Y   •", 19, gold)
        # A carved arch surrounds a sunburst over the distant escarpment.
        for radius, color in [(147, gold), (143, ink), (139, cream)]:
            dot(192, 252, radius, color)
        for i in range(31):
            angle = pi*i/30
            line([(192, 252), (192+136*cos(angle), 252-136*sin(angle))], gold, 4)
        dot(192, 223, 53, gold)
        dot(192, 223, 44, cream)
        poly([(55, 246),(76, 223),(103, 218),(109, 191),(135, 191),
              (145, 224),(212, 246),(270, 219),(285, 203),(309, 203),
              (329, 238),(329, 300),(55, 300)], ink)
        if town == 0:
            box((108, 222, 274, 294), gold)
            box((198, 214, 272, 294), dark)
            poly([(95, 223), (150, 178), (235, 178), (288, 223)], dark)
            poly([(108, 223), (153, 186), (198, 223)], gold)
            box((141, 152, 165, 186), dark)
            poly([(134, 154), (153, 137), (173, 154)], ink)
            box((150, 160, 156, 173), cream)
            for x in (213, 235, 257):
                box((x, 235, x+9, 264), cream)
                line([(x, 249), (x+9, 249)], dark, 2)
            box((141, 240, 165, 294), ink)
            dot(159, 267, 2, cream)
        elif town == 1:
            for x, y in [(108, 204),(272, 195),(156, 220)]:
                box((x-6, y, x+6, 277), dark)
                for dx, dy in [(-18, 0),(18, 0),(0, -15)]:
                    dot(x+dx, y+dy, 24, ink)
                for dx, dy in [(-24, -4),(18, -15),(-3, -20),(3, 6)]:
                    dot(x+dx, y+dy, 5, gold)
            box((47, 259, 337, 300), dark)
            line([(96, 269),(173, 263),(249, 281),(300, 275)], gold, 6)
            line([(185, 264),(185, 212),(214, 212),(214, 220)], dark, 13)
            for i in range(3):
                line([(214+i*4, 223),(226+i*4, 242),(235+i*4, 272)], cream, 3)
        else:
            box((51, 242, 333, 302), gold)
            for i in range(15):
                x, y = 63+i*17, 252+i%4*11
                line([(x, y),(x+17, y)], cream, 3)
            poly([(89, 247),(283, 247),(255, 270),(113, 270)], dark)
            box((131, 215, 232, 244), cream)
            box((118, 207, 245, 216), ink)
            for x in range(142, 226, 19):
                box((x, 222, x+10, 237), ink)
            line([(193, 208),(193, 152)], dark, 5)
            poly([(193, 152),(247, 162),(193, 173)], inks[0])
        # The visiting town leaves its emblem in the right-hand medallion.
        guest = (town+choice+1)%3
        dot(292, 184, 38, cream)
        dot(292, 184, 34, inks[guest])
        if guest == 0:
            for side in (-1, 1):
                poly([(292+side*2, 199),(292+side*21, 194),
                      (292+side*21, 168),(292+side*2, 173)], cream)
        elif guest == 1:
            for x in (286, 298):
                dot(x, 189, 13, gold)
            line([(292, 180),(289, 164)], cream, 4)
            pen.ellipse((293, 163, 309, 171), cream)
        else:
            line([(277, 194),(277, 170),(304, 165),(304, 189)], cream, 5)
            for x, y in [(272, 196),(299, 191)]:
                dot(x, y, 7, gold)
        box((26, 298, 357, 394), ink)
        box((29, 298, 354, 301), gold)
        label(332, ["SCHOOLHOUSE", "FIRST WATER", "FERRY LAUNCH"][town], 37)
        label(374, ["WITH EDITH", "WITH INÉS", "WITH MR. BELL"][guest], 23, gold)
        box((9, 424, 374, 502), gold)
        pen.rectangle((16, 431, 367, 495), outline=ink, width=2)
        label(448, [["APPLE SEEDS","SHEET MUSIC"],["A WET SCORE","A LEAF PRINT"],
                    ["TICKET NO. 2","A RIVER APPLE"]][town][choice], 27, dark)
        label(480, "TO "+["RED BLUFF","COTTONWOOD","SILVER BEND"][3-town-guest], 20, ink)
        # Broken ink on the press, repeatable across builds.
        for i in range(1450):
            x, y = rng.randrange(12, 372), rng.randrange(12, 502)
            if 402 < y < 430:
                continue
            pen.point((x, y), cream if i%2 else dark)
        sheet.paste(card, (384*town, 512*choice))
sheet.save("art/opening_prints.png")
