"""Small ink masks for the station sorting tray. Run from the project root."""
from math import sin, cos, tau
from PIL import Image, ImageDraw, ImageFont

sheet = Image.new("L", (512, 1024))
draw = ImageDraw.Draw(sheet)


def line(x, y, text, size):
    draw.text((x, y), text, fill=255, anchor="mm",
              font=ImageFont.truetype("DejaVuSerif-Bold.ttf", size))


for i, sender in enumerate(("MARTA", "TOMÁS", "RAMÓN", "EDITH", "ELENA")):
    x, y = i % 2 * 256, i // 2 * 96
    draw.rectangle((x+7, y+6, x+248, y+89), outline=255, width=4)
    line(x+128, y+47, sender, 45)
for edge in (8, 17):
    draw.rectangle((edge, 288+edge, 511-edge, 511-edge),
                   outline=255, width=5 if edge==8 else 2)
line(256, 345, "WHAT BECAME", 37)
line(256, 404, "of our Parcels", 46)
line(256, 461, "•   RED BLUFF   •", 23)

# Two engraved views. The shader prints a sender's existing label on
# the right half so all ten addresses share the same two plates.
for town, name in enumerate(("COTTONWOOD", "SILVER BEND")):
    y = 512 + 256*town
    for e in (7,14):
        draw.rectangle((e,y+e,511-e,y+255-e),outline=235,width=3 if e==7 else 1)
    draw.line((248,y+28,248,y+228),fill=192,width=2)
    line(131,y+47,name,24)
    line(375,y+54,"•   TO   •",22)
    line(375,y+196,"RED BLUFF",25)
    draw.line((291,y+162,460,y+162),fill=190,width=2)
    draw.line((39,y+211,223,y+211),fill=190,width=3)
    cx, cy = 159, y+134
    for i in range(45):
        a = i*tau/45
        draw.line([(cx+r*cos(a),cy+r*sin(a)) for r in (25,57)],fill=145,width=2)
    draw.ellipse((cx-22,cy-22,cx+22,cy+22),outline=195,width=2)
    hills = [(32,180),(32,152),(61,130),(115,157),(157,144),(194,115),(229,135),(229,182)]
    draw.polygon([(x,y+z) for x,z in hills],fill=141)
    if town:
        for x,z,w in [(50,105,54),(111,130,15),(184,152,28)]:
            draw.polygon([(x-16,y+189),(x,y+z),(x+w,y+z),(x+w+17,y+189)],fill=250)
            for k in range(3, w-5, 6):
                draw.line((x+k,y+z+5,x+k-9,y+181),fill=111,width=2)
    else:
        for x,z,r in [(54,137,17),(92,99,28),(130,152,13),(198,157,16)]:
            draw.line((x,y+z,x,y+192),fill=255,width=6)
            for dx,dz in [(0,0),(-.5,.7),(.5,.9),(0,1.2)]:
                a,b = x+dx*r,y+z+dz*r
                draw.ellipse((a-r*.78,b-r,a+r*.78,b+r),fill=246)
            draw.line((x-9,y+z+10,x,y+z+r*2),fill=125,width=3)
    for j in range(4):
        z = y+183+j*6
        draw.line((34+6*j,z,228-8*j,z),fill=239-23*j,width=3)

sheet.save("art/parcel_type.png")
