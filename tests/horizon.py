"""Bake a wraparound relief and cirrus map for the low railway cameras."""
import numpy as np
from scipy.ndimage import gaussian_filter, map_coordinates
from PIL import Image

rng = np.random.default_rng(1887)
W, H = 2048, 256
y, x = np.mgrid[:H, :W]
u = np.arange(W)


def noise(shape, sigma):
    a = gaussian_filter(rng.standard_normal(shape), sigma, mode="wrap")
    return (a - a.mean()) / a.std()


def profile(count, height):
    # Talus at the foot of each butte, steep ledges and a hard cap of sandstone.
    ridge = np.zeros(W)
    for i in range(count):
        center = (i + rng.random()) * W/count
        width = rng.uniform(8, 33)
        h = rng.uniform(.52, 1.12) * height
        d = np.abs((u-center+W/2) % W-W/2) / width
        rise = np.interp(d, [0, .61, .66, .81, .86, 1, 2.55],
                         [1, .98, .87, .85, .54, .47, 0])
        ridge = np.maximum(ridge, h*rise)
    return ridge + 3*noise(W, 20) + noise(W, 2) + .32*noise(W, .5)


land = np.zeros_like(y, dtype=float)
lit = land.copy()
for i, (count, height, base) in enumerate([(22, 47, 148), (14, 29, 158), (12, 15, 165)]):
    edge = base - profile(count, height)
    inside = y >= edge
    land[inside] = (.36, .68, 1)[i]
    slope = np.gradient(gaussian_filter(edge, 2, mode="wrap"))
    strata = noise(y.shape, (.6, 19))*.095 + noise(y.shape, (9, 1.4))*.12
    light = (.36 + .3*slope + strata)*np.exp(-np.maximum(y-edge, 0)/26)
    lit[inside] = light[inside]

# Wind shears the cloud layers into ribbons. Tile both axes during the warp.
warp = 5*noise(y.shape, (32, 105)) + 1.1*noise(y.shape, (4, 20))
haze = noise(y.shape, (9, 65)) + .62*noise(y.shape, (2, 23)) + .28*noise(y.shape, (.75, 6))
sky = map_coordinates(haze, (y+warp, x), order=1, mode="grid-wrap")
cloud = np.clip((sky+.24)*.49, 0, 1)
data = np.dstack([land, np.clip(lit, 0, 1), cloud])
data = gaussian_filter(data, (.84, .84, 0), mode=("nearest", "wrap", "nearest"))
Image.fromarray(np.rint(data*255).astype(np.uint8)).save("art/horizon.png")
