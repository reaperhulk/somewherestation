"""Three two-colour school prints, with a shared landscape and different walks."""
from math import sin
from random import Random
from PIL import Image, ImageDraw, ImageFont

paper, red, ink, tan = "#ffe4ac", "#a63822", "#43291e", "#d5964a"
sheet = Image.new("RGB", (768, 1152))
for leaf, (title, color) in enumerate(zip(
        ["THE SHADE MAP", "A MAP OF SOUNDS", "THE LONG WAY HOME"],
        ["#22533e", "#225272", "#883420"])):
    rng = Random(1887)
    page = Image.new("RGB", (768, 384), paper)
    draw = ImageDraw.Draw(page)
    def text(x, y, words, height, paint=ink):
        font = ImageFont.truetype("DejaVuSerif-Bold.ttf", height)
        draw.text((x, y), words, font=font, fill=paint, anchor="mm")
    for margin, width in [(12,6),(23,2)]:
        draw.rectangle((margin,margin,767-margin,383-margin), outline=color, width=width)
    for x in (39,729):
        for y in (39,345):
            draw.regular_polygon((x,y,10),4,45,fill=red)
    text(384,60,title,40,color)
    for x in (73,695):
        draw.line((x-22,60,x+22,60),red,3)
        draw.regular_polygon((x,60,12),4,45,fill=red)
    # Mesa silhouettes, exposed strata and river bends.
    for x,y,w in [(37,130,106),(119,99,159),(275,140,63),(446,108,124),(537,142,95)]:
        draw.polygon([(x,191),(x+w*.23,y+28),(x+w*.29,y),(x+w*.72,y),
                      (x+w*.78,y+36),(x+w,191)],fill=tan)
        for j in range(6):
            draw.line((x+w*.32+j*w*.055,y+6,x+w*.31+j*w*.055,y+rng.randint(12,46)),red,3)
        draw.line((x+w*.29,y,x+w*.72,y),red,4)
    for d in (0,7,13):
        draw.line([(657+d+34*sin(y*.052),y) for y in range(92,265)],"#38748b",4)
    for i in range(100):
        x,y = rng.randrange(46,712),rng.randrange(196,306)
        draw.line((x,y,x+9,y-2),tan,2)
    def walk(x):
        return 207+24*sin(x*.017+leaf*2.1)
    for x in range(44,722,15):
        draw.line([(x+j,walk(x+j)) for j in range(10)],ink,5)
    for i, town in enumerate(["RED BLUFF","COTTONWOOD","SILVER BEND"]):
        x = [150,382,613][i]
        y = int(walk(x))
        draw.ellipse((x-56,y-56,x+56,y+56),paper,color,6)
        if leaf==0:
            for dx in (-21,20,0):
                h = y-6-13*(dx==0)
                draw.line((x+dx,h,x+dx,y+29),ink,6)
                draw.ellipse((x+dx-17,h-19,x+dx+17,h+12),color)
            draw.line((x-28,y+29,x+27,y+29),red,5)
        elif leaf==1:
            for r in (32,44):
                draw.arc((x-r,y-r,x+r,y+r),-42,42,color,4)
                draw.arc((x-r,y-r,x+r,y+r),138,222,color,4)
            draw.ellipse((x-8,y+12,x+8,y+28),ink)
            draw.rounded_rectangle((x-17,y-23,x+17,y+14),13,red)
            draw.line((x-23,y+14,x+23,y+14),ink,7)
            draw.line((x,y-31,x,y-20),ink,6)
        else:
            for step in range(4):
                a,b = x-27+step*18,y+21-step*17+step%2*11
                draw.ellipse((a-6,b-10,a+6,b+5),color)
                draw.line((a-5,b+10,a+4,b+10),red,5)
        text(x,298,town,21)
    text(384,334,"C O T T O N W O O D    •    S C H O O L    •    1 8 8 7",17,color)
    for x in [256,512]:
        draw.line((x,22,x,361),"#d19351",2)
        draw.line((x+2,22,x+2,361),"#ffefcc",2)
    for y in range(384):
        for x in range(768):
            grain = rng.randrange(-10,11)
            page.putpixel((x,y),tuple(v+grain for v in page.getpixel((x,y))))
    sheet.paste(page,(0,leaf*384))
sheet.save("art/school_maps.png")
