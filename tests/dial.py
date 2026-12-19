"""Paint the enamel dial in one texture for the close camera."""
import sys
from math import sin, cos, tau
from PIL import Image, ImageDraw, ImageFont

juniper = "--juniper" in sys.argv
dial = Image.new("RGBA", (512,512))
pen = ImageDraw.Draw(dial)
ink, red, gold = "#22202a", "#902e1a", "#ab762b"


def circle(radius, color, width=1, fill=None):
    pen.ellipse((256-radius,256-radius,256+radius,256+radius),
                outline=color, width=width, fill=fill)


def point(i, r):
    return 256+r*sin(i*tau/60), 256-r*cos(i*tau/60)


circle(255, "#54351f", 5, "#ffefd3")
circle(250, gold, 6)
circle(238, ink, 2)
circle(212, ink, 2)
circle(124, gold, 2)
circle(118, gold)
for minute in range(60):
    hour = minute%5==0
    pen.line((point(minute,214 if hour else 219),point(minute,235)),
             fill=red if hour else ink, width=8 if hour else 3)
    if juniper and minute == 35:
        x, y = point(minute, 168)
        star = []
        for i in range(10):
            r = 29 if i%2 == 0 else 13
            star.append((x+r*sin(i*tau/10), y-r*cos(i*tau/10)))
        pen.polygon(star, fill=red, outline=gold, width=2)
    elif hour:
        pen.text(point(minute,168),str(minute//5 or 12),fill=ink,anchor="mm",
                 font=ImageFont.truetype("DejaVuSerif-Bold.ttf",58))
name = "JUNIPER" if juniper else "SOMEWHERE"
line = "H A L T" if juniper else "R A I L W A Y"
for y, text, size in [(181,name,19),(207,line,16),(336,"1887",24)]:
    pen.text((256,y),text,fill=red,anchor="mm",
             font=ImageFont.truetype("DejaVuSerif-Bold.ttf",size))
circle(41, gold, 4)
dial.save("art/juniper_dial.png" if juniper else "art/dial.png",optimize=True)
