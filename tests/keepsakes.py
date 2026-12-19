"""Paint the Copper Hotel's nine souvenir plaques and three town ribbons."""
from math import cos, pi, sin
from PIL import Image, ImageDraw, ImageFont

sheet = Image.new("RGB", (768, 384), "#59351e")
gold, ivory = "#dda44b", "#ffe8ae"
ink, rust, teal = "#322026", "#a64224", "#205255"
for i in range(9):
    card = Image.new("RGB", (256, 112), ink)
    d = ImageDraw.Draw(card)
    if i < 3:
        # Rosa's sepia prints, under a scalloped mountain skyline.
        d.rectangle((5, 6, 250, 106), ivory)
        d.ellipse((185, 12, 227, 54), gold)
        d.polygon([(4, 60),(33, 53),(65, 37),(76, 40),(93, 54),(140, 49),
                   (165, 60),(200, 43),(219, 45),(252, 60),(252, 108),(4, 108)], gold)
        if i == 0:
            d.polygon([(0, 4),(72, 4),(80, 19),(88, 46),(108, 85),(0, 95)], rust)
            d.line((14, 30, 86, 30), ivory, 4)
            for x in (92, 123):
                d.line((x, 103, x+25, 29), ink, 6)
            for j in range(5):
                d.line((96+4*j, 92-j*13, 127+4*j, 92-j*13), ink, 4)
            d.ellipse((139, 20, 157, 41), ink)
            d.line((129, 24, 167, 24), ink, 5)
            d.line((148, 38, 145, 65, 131, 84), ink, 13)
            d.line((146, 44, 120, 30, 86, 30), ink, 6)
            for y in (87, 96):
                d.line((150, y, 246, y), rust, 4)
        elif i == 1:
            for x in range(10, 240, 40):
                d.rectangle((x, 65, x+11, 110), rust)
            d.line((4, 79, 250, 79), rust, 9)
            d.polygon([(48, 98),(72, 46),(94, 30),(80, 8),(99, 15),(109, 32),
                       (117, 9),(130, 11),(123, 34),(164, 59),(159, 75),(144, 78),
                       (103, 61),(94, 98)], ink)
            d.ellipse((113, 40, 121, 48), ivory)
            d.ellipse((164, 61, 192, 90), rust)
            d.line((177, 63, 185, 45), teal, 6)
            d.ellipse((176, 48, 206, 56), teal)
        else:
            for x in (68, 128, 188):
                d.ellipse((x-10, 25, x+10, 45), ink)
                d.line((x-20, 31, x+20, 31), ink, 5)
                d.rectangle((x-12, 44, x+11, 73), ink)
                d.polygon([(x+2, 50),(x+26, 32),(x+26, 58)], rust)
                for dx in (-7, 7):
                    d.line((x+dx, 71, x+dx, 90), ink, 8)
                    d.line((x+dx, 90, x+dx+9, 90), rust, 5)
            d.line((11, 96, 242, 96), teal, 5)
    elif i < 6:
        # A bell, a tune in a fiddle case and crossed bows.
        d.rectangle((4, 4, 251, 107), teal)
        for y in range(32, 82, 12):
            d.line((15, y, 241, y), gold, 2)
        if i == 3:
            d.ellipse((118, 72, 138, 94), rust)
            d.ellipse((119, 11, 137, 28), ivory)
            d.ellipse((100, 20, 156, 70), gold)
            d.polygon([(100, 48),(156, 48),(168, 80),(88, 80)], gold)
            d.line((87, 78, 169, 78), ivory, 7)
            d.line((112, 36, 108, 63), ivory, 6)
        elif i == 4:
            for x, y in [(55, 79),(93, 66),(136, 51),(177, 63)]:
                d.ellipse((x-14, y-9, x+10, y+8), ivory)
                d.line((x+8, y, x+8, y-40), ivory, 5)
            d.line((63, 39, 101, 26), ivory, 8)
        else:
            for a, b in [(21, 91),(91, 21)]:
                d.line((47, a, 209, b), ivory, 4)
                d.line((47, a, 120, 42, 209, b), rust, 7)
                d.line((40, a, 68, a+(b-a)*0.14), gold, 10)
    else:
        # Nell's pieced stair, blossom and river patterns.
        for x in range(10):
            for y in range(4):
                a, b = 8+24*x, 8+24*y
                d.rectangle((a,b,a+23,b+23), teal)
                color = [rust, ivory, "#67b3bc"][i-6]
                if i == 6:
                    match = (x+y)%4 in (0,1)
                elif i == 7:
                    match = (x%4 in (1,2)) == (y in (1,2))
                else:
                    match = y == round(1.5+1.35*sin(x*pi/4))
                if match:
                    d.rectangle((a,b,a+23,b+23), color)
                d.polygon([(a,b),(a+23,b+23),(a,b+23)], gold if match else ink)
    for n, c, width in [(1, ink, 7),(5, gold, 6),(9, ivory, 2),(11, ink, 2)]:
        d.rectangle((n,n,255-n,111-n), outline=c, width=width)
    for x in (17,238):
        d.ellipse((x-5,51,x+5,61), ink)
        d.ellipse((x-4,51,x+3,58), gold)
    sheet.paste(card, (i%3*256, i//3*112))
for i, town in enumerate(("RED BLUFF","COTTONWOOD","SILVER BEND")):
    ribbon = Image.new("RGB",(256,48),[rust, "#14513b", "#173766"][i])
    d = ImageDraw.Draw(ribbon)
    font = ImageFont.truetype("DejaVuSerif-Bold.ttf", 26)
    assert font.getlength(town)<239
    d.text((128, 22), town, font=font, anchor="mm", fill=ivory)
    d.rectangle((3,1,252,45), outline=gold, width=4)
    sheet.paste(ribbon, (256*i,336))
sheet.save("art/keepsakes.png")
