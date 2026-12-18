"""Bake periodic grain and microrelief maps for the terrain and timber shaders."""
import numpy as np
from scipy.ndimage import gaussian_filter, map_coordinates
from PIL import Image

N = 1024
rng = np.random.default_rng(1887)
y, x = np.mgrid[:N,:N]

def noise(sigma):
    a = gaussian_filter(rng.normal(size=x.shape),sigma,mode="wrap")
    return (a-a.mean()) / a.std()

def save(name, *channels):
    data = np.clip(np.dstack(channels)*255,0,255).astype(np.uint8)
    Image.fromarray(data).save('art/'+name+'.png')

def normal(a):
    dy,dx = np.gradient(a)
    return 0.5-0.5*dx,0.5-0.5*dy

warp = noise(39)*4.7+noise(16)*0.86+noise(5)*0.4
ty = y+warp
grain = map_coordinates(noise((0.6,13)), [ty,x],mode="grid-wrap",order=1)
rings = np.sin(ty*2*np.pi/15 + 1.3*noise((15,46)))
worn = noise(2)*0.3+noise(9)*0.4+noise(33)*0.3
wood = 0.74+0.058*rings+0.075*grain+0.036*noise(0.4)+0.086*worn
save("timber", wood,*normal(0.19*grain+0.1*rings))
sand = noise(0.58)*0.48+noise(1.42)*0.35+noise(4)*0.2+noise(22)*0.24+noise(60)*0.25
chips = np.zeros_like(sand)
for i in range(10500):
    px,py = rng.integers(0,N,2)
    r = rng.choice([1.6,2.6,4.0,7.0],p=[0.5,0.32,0.15,0.03])
    j,k = np.mgrid[-8:9,-8:9]
    d = (j/(r*rng.uniform(0.57,1.15)))**2+(k/r)**2
    chips[(py+j)%N,(px+k)%N] += np.maximum(0,1-d)**0.5
save("grit",0.61+0.12*sand-0.22*chips,*normal(0.26*sand+0.66*chips))
