"""Typeset coverage masks for painted signs on the depot and Main Street."""
from PIL import Image, ImageDraw, ImageFont

mask = Image.new("L", (1024, 1536))
pen = ImageDraw.Draw(mask)
for i, text in enumerate(("SOMEWHERE", "FREIGHT", "MERCANTILE", "COPPER HOTEL", "TICKETS")):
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

# Two broadsides below the five enamel signs. Light paper is full coverage.
for index in range(2):
    left = index * 512
    mid = left+256
    top = 960
    pen.rectangle((left,top,left+511,1535),fill=246)
    for inset,weight in ((15,8),(29,3)):
        pen.rectangle((left+inset,top+inset,left+511-inset,1535-inset),outline=0,width=weight)
    def line(y, text, size):
        font = ImageFont.truetype("DejaVuSerif-Bold.ttf", size)
        assert font.getlength(text) < 444
        pen.text((mid,top+y),text,fill=0,font=font,anchor="mm")
    line(62,"SOMEWHERE   ·   1887",29)
    for y in (94,193,476):
        pen.line((left+45,top+y,left+467,top+y),fill=0,width=6)
    if index==0:
        line(143,"RAILWAY",78)
        line(234,"DAILY SERVICE",40)
        for j,town in enumerate(("RED BLUFF","COTTONWOOD","SILVER BEND")):
            line(302+j*61,town,43)
        line(507,"PASSENGERS   &   FREIGHT",25)
    else:
        line(143,"RED BLUFF",67)
        pen.ellipse((mid-95,top+219,mid+95,top+409),fill=90)
        pen.polygon([(left+x,top+y) for x,y in (
            (45,397),(112,368),(130,307),(165,302),(176,249),(265,249),
            (278,278),(309,285),(329,356),(370,381),(382,331),(418,331),
            (430,388),(467,405),(467,448),(45,448))],fill=0)
        for x,y in ((163,326),(195,282),(268,324),(396,346)):
            pen.polygon(((left+x,top+y),(left+x+12,top+y),(left+x-8,top+394)),fill=112)
        line(507,"ARIZONA   TERRITORY",30)
mask.save("art/signs.png", optimize=True)
