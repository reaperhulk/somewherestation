"""Bake a seamless bed of fractured stone. R is value, GB are surface slopes."""
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree

size = 512
rng = np.random.default_rng(1887)
y, x = np.mgrid[:size, :size]


def noise(radius):
    field = gaussian_filter(rng.normal(size=x.shape), radius, mode="wrap")
    return field / field.std()


# Warp the boundaries of the periodic cells before beveling their edges.
sites = rng.random((1150, 2)) * size
points = np.stack([x + noise(2)*0.55, y + noise(2)*0.55], axis=-1)
dist, ids = cKDTree(sites, boxsize=size).query(points, k=2)
index = ids[..., 0]
edge = (dist[..., 1] - dist[..., 0]) * 0.5
bevel = np.clip(edge / 2.1, 0, 1)
delta = (points - sites[index] + size/2) % size - size/2
tilt = (delta * rng.uniform(-0.16, 0.16, sites.shape)[index]).sum(axis=2)
face = rng.uniform(0.36, 0.98, len(sites))[index]
dust = noise(0.6)
value = (0.39+0.61*bevel)*face + 0.042*dust + 0.05*noise(24)
height = gaussian_filter(bevel*(1.55 + face + tilt) + dust*0.12, 0.66, mode="wrap")


def slope(axis):
    return 0.5 + (np.roll(height, 1, axis)-np.roll(height, -1, axis))*0.26


data = np.stack([value, slope(1), slope(0)], axis=-1)
Image.fromarray(np.clip(data*255, 0, 255).astype(np.uint8)).save("art/ballast.png")
