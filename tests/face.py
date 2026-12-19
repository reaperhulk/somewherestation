"""Paint the three masks wrapped around the platform head casting."""
from PIL import Image, ImageDraw, ImageFilter, ImageOps

# One pixel per millimetre vertically. The front meridian is column 256.
def layer(base=0):
    return Image.new("L", (256, 256), base)


tone = layer(245)
pen = ImageDraw.Draw(tone)
pen.ellipse((237, 80, 276, 109), fill=176)
pen.ellipse((205, 84, 238, 111), fill=158)
pen.ellipse((227, 132, 258, 148), fill=255)
pen.ellipse((236, 155, 261, 163), fill=137)
pen.ellipse((241, 185, 261, 213), fill=174)
tone = tone.filter(ImageFilter.GaussianBlur(5))
pen = ImageDraw.Draw(tone)
pen.ellipse((247, 136, 252, 139), fill=90)
pen.polygon([(256,150), (251,149), (237,148), (245,153), (256,155)], fill=155)
tone = tone.filter(ImageFilter.GaussianBlur(0.85))

ink, light = layer(), layer()
pen = ImageDraw.Draw(ink)
# Hairline, sideburn, temple, brow.
pen.polygon([(256,25),(218,41),(177,53),(159,105),(140,105),(112,149),
             (55,167),(0,166),(0,0),(256,0)], fill=255)
pen.polygon([(239,83),(227,78),(214,77),(198,85),(215,82),(227,84),(236,87)],fill=240)
pen.line([(238,88),(224,83),(210,84)], fill=85, width=1)
pen.polygon([(239,98),(232,92),(222,90),(213,92),(207,98),
             (212,103),(225,106),(233,104)], fill=252)
pen.line([(207,98),(203,95)], fill=186, width=2)
pen.line([(214,107),(226,109),(232,107)], fill=60, width=1)
pen.line([(256,151),(247,151),(239,149),(236,146)], fill=204, width=2)
# Warm sclera beneath the upper lid. Leave the iris in the ink mask.
eye = ImageDraw.Draw(light)
eye.polygon([(210,98),(217,95),(224,94),(232,96),(236,99),
             (229,103),(220,103),(214,101)],fill=146)
eye.ellipse((216,92,229,105),fill=0)
eye.ellipse((219,94,222,97),fill=241)
light = light.filter(ImageFilter.GaussianBlur(.6))


def reflect(channel):
    whole = Image.new('L',(512,256))
    whole.paste(channel)
    whole.paste(ImageOps.mirror(channel),(256,0))
    return whole


ink = ink.filter(ImageFilter.GaussianBlur(.68))
face = Image.merge("RGB", tuple(map(reflect,(tone,ink,light))))
face.save("art/face.png",optimize=True)
