"""Paint the mercantile's repeating back wall, eight bottles by four shelves."""
from random import Random
import numpy as np
from PIL import Image, ImageDraw, ImageFont

rng = Random(1887)
font = ImageFont.truetype("DejaVuSerif-Bold.ttf", 9)
stock = [
    ("OIL", (88, 166, 110), "#36533e"),
    ("INK", (58, 108, 167), "#263550"),
    ("TEA", (224, 127, 38), "#852c18"),
    ("SALT", (118, 179, 166), "#27403e"),
    ("RUM", (187, 77, 24), "#6b231b"),
]
wall = Image.new("RGB", (512, 512))
p = ImageDraw.Draw(wall)
for row in range(4):
    top = row * 128
    for y in range(116):
        light = int(53 * np.sin(y * np.pi / 148))
        p.line((0, top+y, 511, top+y), (30+light, 16+light//2, 15+light//4))
    for x in range(0, 512, 96):
        p.line((x, top, x, top+115), "#241713")
    for j, tone in enumerate(["#b97b41", "#734020", "#502c19", "#2b1610"]):
        p.rectangle((0, top+116+3*j, 511, top+118+3*j), tone)
    for col in range(8):
        x = col*64 + rng.randint(28, 36)
        if col % 2:
            p.ellipse((x-2, top+119, x+2, top+123), "#291714")
            p.point((x-1, top+120), "#ffd389")
        if (col, row) in [(3, 1), (6, 3)]:
            continue
        name, tint, ink = rng.choice(stock)
        width = rng.randint(21, 26)
        height = rng.randint(77, 107)
        neck = rng.randint(7, 11)
        y = top+116-height
        p.ellipse((x-width, top+109, x+width, top+117), "#1c100b")
        p.rectangle((x-neck+2, y-7, x+neck-2, y+1), "#a86d38")
        p.line((x-neck+2, y-7, x+neck-2, y-7), "#e3ae68")

        # Cylindrical falloff, two reflected windows and a pool of transmitted
        # light along the heavy heel. Vary the shoulders independently.
        v, u = np.mgrid[:height, -width:width+1]
        start = rng.randint(10, 21)
        radius = np.interp(v, [0, 5, 6, start, start+10, start+15, height-5, height-1],
                           [neck+2, neck+2, neck, neck, width-2, width, width, width-3])
        t = u / radius
        def glow(delta, scale):
            return np.exp(-(delta/scale)**2)
        light = .36 + .57*glow(t-.22, .53) + .64*glow(v-height+8, 3)
        shine = .56*glow(t+.63, .095) + .26*glow(t-.86, .06)
        shine += .65*glow(v-start-8, 2)*glow(t+.35, .44) + .51*glow(v-1, 1)
        rgb = light[..., None]*tint + shine[..., None]*(255, 242, 198)
        glass = Image.fromarray(rgb.clip(0, 255).astype('uint8'))
        wall.paste(glass, (x-width, y), Image.fromarray(abs(t) <= 1))
        a = top+79-height//25
        b = a+26
        for dx in range(-width+2, width-1):
            shade = 1 - .47*(dx/width)**2
            p.line((x+dx, a, x+dx, b), tuple(int(k*shade) for k in (251, 220, 158)))
        p.rectangle((x-width+4, a+2, x+width-4, b-2), outline=ink)
        p.text((x, a+12), name, ink, font=font, anchor="mm")
        p.line((x-7, b-6, x+7, b-6), ink)
wall.save("art/mercantile.png")
