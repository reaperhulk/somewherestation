"""Ticket bay, 400 pixels per metre. Back wall above the counter layer."""
from random import Random
from PIL import Image, ImageDraw, ImageFont
import numpy as np

rng = Random(1887)
wall = Image.new("RGBA", (512, 512), "#613322")
p = ImageDraw.Draw(wall)
font = ImageFont.truetype("DejaVuSerif-Bold.ttf", 10)

# Numbered pigeonholes, hand-filed mail and brass label holders.
for row in range(5):
    for column in range(4):
        x, y = 128*column, 4+row*101
        p.rectangle((x+4,y,x+124,y+81), "#241512")
        for k in range(6):
            p.rectangle((x+5+k,y+2+k,x+123-k,y+80-k), outline=(43+5*k,21+3*k,14+2*k))
        for j in range(rng.randrange(4)):
            w = rng.randint(65, 91)
            a = x+rng.randint(12, 116-w)
            b = y+rng.randint(23, 32)+j*7
            tone = rng.choice(["#ca9761","#e7bc80","#f7d8a3","#bd8156"])
            p.rectangle((a-2,b-3,a+w+2,y+79), "#3b1e17")
            p.rectangle((a,b,a+w,y+79), tone)
            if rng.randrange(2):
                p.line([(a,b),(a+w//2,b+23),(a+w,b)],"#896240",2)
                p.ellipse((a+w//2-5,b+19,a+w//2+5,b+29),"#9e2921")
            else:
                p.rectangle((a+w-15,b+3,a+w-4,b+16),"#485f53",outline="#fff0bc")
                for line in range(3):
                    p.line((a+12,b+18+line*6,a+rng.randrange(31,54),b+17+line*6),"#71482e",2)
        p.line((x,y+81,x+127,y+81),"#c18a54",3)
        p.line((x+1,y+1,x+1,y+78),"#9f6335",2)
        p.rounded_rectangle((x+36,y+84,x+92,y+100),3,"#906035","#e1a753")
        p.rectangle((x+43,y+86,x+85,y+98),"#e7c08b")
        p.text((x+64,y+92),str(1+row*4+column),"#301713",font=font,anchor="mm")
        for u in (39,89):
            p.ellipse((x+u-1,y+91,x+u+1,y+93),"#3a2015")

desk = Image.new("RGBA", wall.size)
p = ImageDraw.Draw(desk)
p.rectangle((0,288,511,511),"#47221a")
for j, color in enumerate(["#e5ae68","#b57946","#5a2b19","#855434"]):
    p.rectangle((0,288+4*j,511,291+4*j),color)

# Two cloth-bound ledgers with gilt rules and a ribbon marker.
for x,y,w,cover in [(34,263,135,"#80402b"),(49,238,129,"#254645")]:
    p.rectangle((x,y,x+w,y+24),cover)
    p.rectangle((x+11,y+4,x+w-3,y+20),"#eac483")
    for k in (8,14,17):
        p.line((x+11,y+k,x+w-3,y+k),"#bd8757")
    p.rounded_rectangle((x-2,y,x+23,y+24),5,cover)
    p.line((x+4,y+3,x+19,y+3),"#ecb457",2)
    p.line((x+4,y+20,x+19,y+20),"#df984e",2)
p.polygon([(139,251),(148,251),(151,276),(146,272),(140,276)],"#ac2821")

# Faceted ink bottle, dipping pen and a fan of railway tickets.
for j in range(5):
    x = 366+(j%3)*9
    y = 284-5*j
    p.rectangle((x,y,x+98,y+4),"#d2a46f",outline="#774b2a")
p.line((361,252,428,141),"#3b2519",6)
p.line((361,252,428,141),"#d4975d",2)
p.rounded_rectangle((335,245,377,287),7,"#192729","#966135",2)
p.rectangle((344,238,368,249),"#394447")
p.rectangle((340,235,371,240),"#c98736")
p.line((344,252,344,278),"#87a397",3)

# Cut-glass chimney and turned brass lamp, with highlights on the left.
p.polygon([(238,104),(274,104),(272,143),(285,176),(282,196),(273,207),
           (239,207),(230,196),(227,176),(240,143)],(255,198,102,69))
for side in (-1,1):
    p.line([(256+18*side,104),(256+16*side,143),(256+29*side,176),
            (256+26*side,196),(256+17*side,207)],(255,225,164,172),3)
p.ellipse((236,100,276,108),outline=(255,237,190,200),width=2)
p.line([(245,114),(245,143),(233,176),(236,188)],(255,241,187,193),3)
for y,r in [(206,22),(211,26),(216,19),(221,29),(226,33),(231,31),(236,26),
            (241,14),(246,11),(251,8),(256,7),(261,8),(266,13),(271,19),(276,28),(281,36)]:
    for dx in range(-r,r+1):
        k = dx/r
        light = 0.35+0.4*(1-k*k)+0.46*np.exp(-((k+0.46)*6)**2)
        p.line((256+dx,y,256+dx,y+5),tuple(int(c*light) for c in (205,129,49)))
    p.line((256-r,y,256+r,y),"#e8af59" if y%2 else "#915325")
p.rectangle((251,195,261,205),"#4c2e1e")
p.line((284,223,299,223),"#bd8239",4)
p.ellipse((295,218,304,227),"#efbb5a")
atlas = np.vstack((np.asarray(wall),np.asarray(desk))).copy()
noise = np.random.default_rng(1887).normal(0,4,(1024,512,1))
atlas[:,:,:3] = np.clip(atlas[:,:,:3]+noise,0,255)
Image.fromarray(atlas).save("art/office.png")
