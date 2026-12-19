"""Print nine two-color freight labels into one mipmapped texture."""
from PIL import Image, ImageDraw, ImageFont
from math import sin, cos, pi

sheet = Image.new("RGB",(768,1024))
for i, title in enumerate(("STAKES","ROOF TIN","PRESS","POSTS","DESKS","SAPLINGS","MUSIC","PIPES","CLINIC")):
    town = i//3
    ink = ["#8f2c1c","#18523d","#24496a"][town]
    paper = "#ffdfa0"
    card = Image.new("RGB",(256,256),ink)
    d = ImageDraw.Draw(card)
    for inset, stroke in ((6,4),(13,1)):
        d.rectangle((inset,inset,255-inset,255-inset),outline=paper,width=stroke)
    for x in (22,233):
        for y in (22,233):
            d.ellipse((x-4,y-4,x+4,y+4),fill=paper)

    def text(y, string, size, color=paper):
        font = ImageFont.truetype("DejaVuSerif-Bold.ttf",size)
        assert font.getlength(string)<210
        d.text((128,y),string,anchor="mm",fill=color,font=font)

    text(37,("RED BLUFF","COTTONWOOD","SILVER BEND")[town],23)
    text(208,title,31)
    d.ellipse((67,62,189,184),outline=paper,width=3)
    d.ellipse((73,68,183,178),fill=paper)
    if i==0:
        for a in range(0,360,45):
            rad = pi*a/180
            def pt(t,r):
                return (128+cos(rad+t)*r,123+sin(rad+t)*r)
            d.polygon([(128,123),pt(-.75,11),pt(0,48 if a%90==0 else 33),pt(.75,11)],fill=ink)
        d.ellipse((122,117,134,129),fill=paper)
    elif i==1:
        d.rectangle((99,117,157,153),fill=ink)
        d.line([(87,123),(128,89),(169,123)],fill=ink,width=9)
        d.rectangle((122,130,135,153),fill=paper)
    elif i==2:
        text(118,"E",82,ink)
    elif i==3:
        for x in (103,128,153):
            d.polygon([(x-6,157),(x-6,100),(x,92),(x+6,100),(x+6,157)],fill=ink)
        for y in (111,138):
            d.line((88,y,168,y),fill=ink,width=6)
    elif i==4:
        for side in (-1,1):
            d.polygon([(128+side*3,106),(128+side*39,96),(128+side*39,142),(128+side*3,152)],fill=ink)
            for y in (116,126,136):
                d.line((128+side*10,y,128+side*33,y-7),fill=paper,width=2)
    elif i==5:
        for x in (117,139):
            d.ellipse((x-23,106,x+23,157),fill=ink)
        d.line((128,121,124,86),fill=ink,width=6)
        d.ellipse((133,85,155,99),fill=ink)
    elif i==6:
        d.polygon([(107,148),(107,99),(157,88),(157,137),(152,137),(152,104),(112,113),(112,148)],fill=ink)
        for x,y in [(101,148),(146,137)]:
            d.ellipse((x-11,y-8,x+11,y+8),fill=ink)
    elif i==7:
        for x,y in ((111,138),(145,138),(128,106)):
            d.ellipse((x-16,y-16,x+16,y+16),outline=ink,width=6)
    else:
        d.rectangle((94,107,162,151),fill=ink)
        d.rectangle((113,94,143,111),outline=ink,width=5)
        d.rectangle((113,125,143,133),fill=paper)
        d.rectangle((124,114,132,144),fill=paper)
    sheet.paste(card,(256*town,256*(i%3)))
# Brass balance plates in the lower three rows. Keep a gutter for mipmaps.
font = ImageFont.truetype("DejaVuSerif-Bold.ttf",30)
for i, pounds in enumerate((70,160,460,150,100,100,18,340,250)):
    plate = Image.new("RGB",(256,64),"#7d471e")
    d = ImageDraw.Draw(plate)
    for y in range(12,52):
        t = (y-12)/40
        d.line((9,y,246,y),fill=(int(249-44*t),int(203-69*t),int(115-60*t)))
    d.rectangle((9,12,246,51),outline="#502810",width=2)
    d.line((11,49,11,14,244,14),fill="#ffeb9f",width=2)
    for x in (24,231):
        d.ellipse((x-6,27,x+6,39),fill="#5f351b")
        d.ellipse((x-5,26,x+5,36),fill="#f6c576")
        d.line((x-3,34,x+3,28),fill="#562a19",width=2)
    text = "2 × %d LB"%pounds
    assert font.getlength(text)<188
    d.text((128,33),text,font=font,anchor="mm",fill="#361e16")
    sheet.paste(plate,(256*(i//3),768+64*(i%3)))
# Two small envelopes for the right batten. Keep a gutter on each side.
for i in range(2):
    card = Image.new("RGB",(96,64),"#502810")
    d = ImageDraw.Draw(card)
    d.rectangle((8,6,87,57),fill="#f4cb84" if i else "#6e4832",outline="#311c16",width=3)
    ink = "#74381a" if i else "#ffda89"
    d.line((11,53,48,23,84,53),fill=ink,width=3)
    d.polygon([(11,10),(84,10),(48,39)],fill="#ffe2a2" if i else "#6e4832")
    d.line((11,10,48,39,84,10),fill=ink,width=4)
    if i:
        d.ellipse((36,23,60,47),fill="#9f1d13",outline="#671510",width=2)
        d.arc((40,27,56,43),180,290,fill="#ffac54",width=3)
    sheet.paste(card,(96*i,960))
sheet.save("art/brands.png",optimize=True)
