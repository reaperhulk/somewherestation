"""Three town shelves and a spare empty bay for undiscovered blends."""
from PIL import Image, ImageDraw, ImageFont
import numpy as np

W, H = 128, 208
atlas = Image.new("RGB", (4*W, 4*H))
towns = ["RED\nBLUFF", "COTTON\nWOOD", "SILVER\nBEND"]
inks = ["#8d2822", "#255438", "#23496b"]
labels = [["Printer’s\nGold", "Hot\nType", "The Night\nEdition"],
          ["Bee\nSupper", "The Long\nLadder", "Ember\nCake"],
          ["River\nLight", "Bend in\nthe Ice", "Second\nWhistle"]]
font = ImageFont.truetype("DejaVuSerif-Bold.ttf", 15)
small = ImageFont.truetype("DejaVuSerif-Bold.ttf", 13)
y, x = np.mgrid[:H, :W]
u = x-64
light = .24+.85*np.sin(y*.014) + .035*np.sin(x*.57+np.sin(y*.043))
bay = Image.fromarray((light[..., None]*(99, 53, 31)).astype('uint8'))
pen = ImageDraw.Draw(bay)
for top, color in [(186, "#381909"), (190, "#df9c51"), (193, "#8f4821"),
                   (200, "#683417"), (205, "#36180f")]:
    pen.rectangle((0, top, W, H), color)
for row in range(4):
    for col in range(4):
        cell = bay.copy()
        p = ImageDraw.Draw(cell)
        if row<3 and col==0:
            p.rounded_rectangle((7, 70, 120, 145), 9, inks[row], "#efbe71", 4)
            p.multiline_text((64, 108), towns[row], "#ffe9bb", font, anchor="mm", align="center")
        elif row<3:
            # Blown glass with a flared lip, heavy base and wax seal.
            r = np.interp(y, [28, 37, 40, 66, 80, 88, 176, 184],
                          [23, 23, 17, 17, 43, 49, 49, 43])
            t = u/r
            shade = .36+.77*np.exp(-((t-.28)/.68)**2)+.8*np.exp(-((y-175)/5)**2)
            gleam = .7*np.exp(-((t+.68)/.085)**2)+.31*np.exp(-((t-.87)/.06)**2)
            gleam += .45*np.exp(-((y-82)/3)**2-(t/.7)**2)
            flavor = [(226, 161, 44), (201, 66, 24), (221, 102, 22)][col-1]
            rgb = shade[..., None]*flavor + gleam[..., None]*(255, 230, 183)
            p.ellipse((9, 178, 119, 189), "#1d100b")
            cell.paste(Image.fromarray(rgb.clip(0,255).astype('uint8')), (0,0),
                       Image.fromarray((abs(t)<=1) & (y>=28) & (y<=184)))
            p.rounded_rectangle((40, 19, 88, 39), 5, inks[row], "#ffce70", 2)
            p.line((47, 24, 54, 24), "#fff4ca", 3)
            p.ellipse((49, 47, 79, 77), inks[row], "#ffd777", 2)
            p.text((64, 61), str(row*3+col), "#fff4ca", font, anchor="mm")
            p.rectangle((19, 96, 109, 159), "#fbe0ad", inks[row], 4)
            p.multiline_text((64, 128), labels[row][col-1], inks[row], small,
                             align="center", anchor="mm", spacing=1)
        atlas.paste(cell, (col*W, row*H))
atlas.save("art/cider_window.png")
