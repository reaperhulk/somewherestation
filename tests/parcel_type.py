"""Small ink masks for the station sorting tray. Run from the project root."""
from PIL import Image, ImageDraw, ImageFont

sheet = Image.new("L", (512, 512))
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
sheet.save("art/parcel_type.png")
