"""Bake six original botanical cutouts for the instanced foliage shader."""
from PIL import Image, ImageDraw
from math import sin, cos, pi
from random import Random

rng = Random(1887)
u = rng.uniform
S = 512
atlas = Image.new("RGBA", (S*3, S*2))

def shade(rgb, f):
    return tuple(max(0, min(255, int(v*f))) for v in rgb)

def at(p, a, length):
    return (p[0]+sin(a)*length, p[1]-cos(a)*length)

def leaf(p, a, r, width, color):
    # Pointed elliptical pads with a pale sunward rim.
    outline = [at(at(p,a,r*cos(i*pi/10)),a+pi/2,width*sin(i*pi/10)) for i in range(20)]
    draw.polygon(outline, color)
    draw.line(outline[10:]+outline[:1],shade(color,1.24),max(1,int(width/9)))

def blossom(p, color, r):
    for k in range(6):
        leaf(at(p,k*pi/3,r*0.61),k*pi/3,r*0.63,r*0.44,color)
    draw.ellipse((p[0]-r*0.32,p[1]-r*0.32,p[0]+r*0.32,p[1]+r*0.32),(255,190,56))

def cottonwood():
    for j in range(32):
        a=u(-pi,pi)
        p=at((256,256),a,u(65,182))
        draw.line([(256,270),p],(117,76,31),4)
        for i in range(75):
            q=at(p,u(-pi,pi),u(4,52))
            leaf(q,u(-pi,pi),u(6,15),u(4,9),shade(rng.choice([(245,164,38),(233,147,27),(255,201,67)]),u(0.54,1.1)*(1.22-q[1]/830)))

def shrub(flowers):
    for j in range(55):
        a=u(-1.14,1.14)
        start=(u(220,292),503)
        p=at(start,a,u(145,230)+155*cos(a)**4)
        draw.line([start,p],(98,74,50),5)
        for k in range(9):
            q=at(p,a,-k*13)
            t=a+u(0.3,1.12)*(-1)**k
            q2=at(q,t,u(25,63))
            draw.line([q,q2],(131,121,77),3)
            for i in range(4):
                leaf(at(q2,u(-pi,pi),u(2,13)),t+u(-1,1),u(7,19),u(4,8),shade((134,146,98),u(0.64,1.32)*(1.36-q[1]/535)))
        if flowers and j%2:
            blossom(at(p,a,15),rng.choice([(255,176,24),(250,204,60),(255,241,167)]),u(7,15))

def grass():
    for j in range(238):
        a=u(-1,1)
        p=(u(201,311),503)
        q=at(p,a,u(78,216)+164*cos(a)**5)
        mid=at(p,a*0.6,120)
        draw.polygon([(p[0]-6,503),mid,q,(mid[0]+7,mid[1]),(p[0]+6,503)],shade((187,144,77),u(0.56,1.34)))
        if j%6==0:
            leaf(q,a,22,4,(245,206,123))

def pear(p,a,r,n):
    q=at(p,a,r*0.88)
    c=shade((89,135,88),u(0.73,1.17))
    leaf(q,a,r,r*0.56,c)
    for j in range(40):
        pos=at(at(q,a,u(-r*0.71,r*0.71)),a+pi/2,u(-r*0.36,r*0.36))
        draw.line([pos,at(pos,a,4)],(201,188,103),2)
    if n:
        for angle in [-0.55,0.55]:
            pear(at(q,a+angle,r*0.76),a*0.72+angle,r*0.8,n-1)
    else:
        blossom(at(q,a,r),(234,72,97),17)

def yucca():
    for j in range(65):
        a=u(-1.44,1.44)
        p=(254,473)
        q=at(p,a,u(154,225)+157*cos(a)**5)
        mid=at(p,a*0.83,135)
        draw.polygon([p,mid,q,at(mid,a+pi/2,21)],shade((110,139,86),u(0.56,1.13)))
        draw.line([mid,q],(210,192,97),3)

for idx, plant in enumerate([cottonwood,lambda:shrub(False),grass,lambda:shrub(True),lambda:pear((256,480),0,73,3),yucca]):
    tile=Image.new('RGBA',(S,S))
    draw=ImageDraw.Draw(tile)
    plant()
    atlas.paste(tile,((idx%3)*S,(idx//3)*S))
atlas.save("art/valley.png")
