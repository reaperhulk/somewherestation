"""Draw three letterpress playbills and a pair of perforated admissions."""
from math import sin, cos, pi
from PIL import Image, ImageDraw, ImageFont
import numpy as np

S = 3
W, H = 512, 768
navy, red, gold, jade, cream = "#173c3e", "#9f3522", "#e09538", "#206d66", "#ffe2a3"
atlas = Image.new("RGB", (2048, H), cream)


def type_line(text, y, width, height, color, style="SerifCondensed-Bold"):
    font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVu"+style+".ttf", 100*S)
    x0, y0, x1, y1 = font.getbbox(text)
    mask = Image.new("L", (x1-x0, y1-y0))
    ImageDraw.Draw(mask).text((-x0, -y0), text, 255, font)
    mask = mask.resize((width*S, height*S), Image.Resampling.LANCZOS)
    panel.paste(color, (((W-width)//2)*S, y*S), mask)


def poly(points, ink):
    draw.polygon([(int(x*S), int(y*S)) for x, y in points], ink)


def disc(x, y, r, ink):
    draw.ellipse(((x-r)*S, (y-r)*S, (x+r)*S, (y+r)*S), ink)


def band(x, y, w, h, ink):
    draw.rectangle((x*S, y*S, (x+w)*S, (y+h)*S), ink)


def star(x, y, r, ink):
    poly([(x+cos(j*pi/4)*r*(.3 if j%2 else 1), y+sin(j*pi/4)*r*(.3 if j%2 else 1)) for j in range(8)], ink)


for i in range(4):
    panel = Image.new("RGB", (W*S, H*S), cream)
    draw = ImageDraw.Draw(panel)
    if i == 3:
        for j, town in enumerate(["RED BLUFF", "COTTONWOOD"]):
            y = j*192
            ink = [red, navy][j]
            band(0, y, W, 192, ink)
            band(7, y+7, 498, 178, cream)
            band(14, y+14, 484, 164, ink)
            for x in [30, 482]:
                for k in range(6):
                    disc(x, y+30+k*26, 5, cream)
            type_line(town, y+34, 392, 62, cream)
            type_line("ADMIT ONE", y+116, 228, 33, cream)
            for x in [91, 421]:
                star(x, y+132, 19, gold)
        atlas.paste(panel.resize((W, H), Image.Resampling.LANCZOS), (i*W, 0))
        continue
    ink = [navy, red, navy][i]
    for margin, color in [(9, ink), (18, cream), (23, ink), (27, cream)]:
        band(margin, margin, W-2*margin, H-2*margin, color)
    type_line("SOMEWHERE   •   1887", 44, 341, 29, ink)
    for x in [56,456]:
        star(x, 58, 18, red)
    band(41, 89, 430, 6, ink)
    type_line(["A RIVER", "THE MOON", "A SPUR FOR"][i], 114, [367,422,424][i], 66, red)
    type_line(["OF BLUE", "THIEF", "SUNDAY"][i], 193, [421,347,424][i], 78, navy)
    band(41, 291, 430, 312, ink)
    band(47, 297, 418, 300, cream)
    band(51, 301, 410, 292, navy if i==1 else gold)
    if i == 0:
        disc(256, 389, 70, cream)
        for k in range(8):
            band(51, 385+10*k, 410, 2+k//2, gold)
        poly([(51,461),(120,380),(143,380),(151,362),(184,362),(190,410),(222,453),
              (301,450),(346,392),(371,392),(376,369),(428,369),(444,411),(460,417),(460,570),(51,570)],red)
        poly([(51,412),(108,453),(143,451),(192,482),(345,474),(405,436),(460,415),(460,592),(51,592)],navy)
        poly([(238,451),(313,451),(239,479),(365,508),(246,592),(72,592),(303,515),(197,480)],cream)
        poly([(264,456),(293,455),(218,480),(346,510),(211,592),(122,592),(317,514),(204,480)],jade)
        for x in [96,404]:
            band(x, 420, 9, 110, navy)
            band(x-25, 430, 59, 6, navy)
    if i == 1:
        disc(299, 435, 122, cream)
        disc(348, 405, 97, navy)
        for x,y,r in [(97,375,18),(174,329,11),(410,522,10),(393,368,14),(327,426,8),(145,451,11)]:
            star(x,y,r,gold)
        poly([(51,569),(170,530),(263,543),(460,524),(460,592),(51,592)],jade)
        poly([(142,420),(198,445),(259,421),(250,489),(262,536),(199,579),(141,534),(151,490)],red)
        for x in [174,226]:
            disc(x,473,26,cream)
            disc(x,473,15,navy)
            disc(x-4,469,4,cream)
        poly([(192,494),(208,494),(200,511)],gold)
        for x in [175,197,219]:
            star(x,531,10,cream)
    if i == 2:
        disc(252,444,133,cream)
        for x in [85,418]:
            star(x,397,21,cream)
            star(x,487,13,red)
        poly([(115,539),(172,446),(143,449),(194,401),(174,400),(229,351),(284,360),
              (308,323),(311,366),(358,424),(336,450),(284,423),(316,538)],navy)
        poly([(283,361),(319,403),(288,393),(225,459),(271,389)],red)
        disc(306,385,6,cream)
        band(115,535,276,11,red)
        poly([(97,521),(145,551),(245,566),(349,551),(409,519),(389,550),(338,573),
              (251,585),(162,574),(119,552)],navy)
    type_line("THE VALLEY PLAYERS", 625, 416, 40, ink)
    band(41,683,430,4,red)
    type_line(["Rain on Tin", "The Orchard Owl", "Six Half Gourds"][i], 698, 318, 32, red, "Serif-BoldItalic")
    atlas.paste(panel.resize((W, H), Image.Resampling.LANCZOS), (i*W, 0))

# Uneven ink transfer and paper tooth, quantized to keep the atlas small.
rng = np.random.default_rng(1887)
pixels = np.array(atlas).astype(float)
grain = rng.normal(0, 5, (H, 2048, 1))
pixels += grain
pixels[rng.random((H, 2048)) < .013] = [247, 203, 138]
Image.fromarray(pixels.clip(0,255).astype("uint8")).quantize(96).save("art/playbills.png")
