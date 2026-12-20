"""Tile of alluvial layers with embedded pebbles. Red is tone, GB are slopes."""
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

rng = np.random.default_rng(1887)
h, w = 256, 512
y, x = np.mgrid[:h, :w]


def field(sigma):
    noise = gaussian_filter(rng.normal(size=x.shape), sigma, mode="wrap")
    return noise / noise.std()


dust = field(.5)
wash = field((11, 4))
stripes = field((1.4, 22))
# A broad fold, broken ledges and the finer scoured lines in each bed.
v = (y + 6*field(52) + 1.8*field((7, 19)) + .52*field(2)) % h
cuts = np.array([0, 23, 28, 34, 55, 93, 106, 113, 134, 149, 154, 185, 207, 222, h])
bed = np.searchsorted(cuts, v, side="right")-1
depth = np.minimum(v-cuts[bed], cuts[bed+1]-v)
layer = rng.uniform(-1, 1, len(cuts))[bed]
crack = np.exp(-depth*.68)*np.clip(.54+.32*field(14), 0, 1)
stone = np.zeros_like(depth)
tone = np.zeros_like(depth)
for i in range(940):
    cx, cy = rng.integers([w, h])
    a = rng.uniform(1.1, 5.8)
    b = a*rng.uniform(.36, .87)
    dy, dx = np.mgrid[-8:9, -8:9]
    radius = np.hypot(dx/a, (dy+dx*rng.uniform(-.48, .48))/b)
    patch = (cy+dy) % h, (cx+dx) % w
    lift = np.clip(1.2-radius, 0, 1)
    stone[patch] += lift*a*.46
    tone[patch] += lift*rng.uniform(-.23, .37) - .23*np.exp(-((radius-1)*4)**2)

value = .51 + .12*layer + .043*dust + .046*stripes + .05*wash - .36*crack + tone
height = gaussian_filter(stone + .58*layer + .14*dust + .22*stripes + .55*wash - 1.7*crack, .63, mode="wrap")


def slope(axis):
    return .5 + (np.roll(height, 1, axis)-np.roll(height, -1, axis))*.31


data = np.stack([value, slope(1), slope(0)], axis=-1)
Image.fromarray(np.clip(data*255, 0, 255).astype(np.uint8)).save("art/silt.png")
