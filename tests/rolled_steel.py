"""Tileable material data for No. 7. R polish, GB surface slopes, A spotting."""
import numpy as np
from PIL import Image

rng = np.random.default_rng(1887)
size = 512
freq = np.fft.fftfreq(size)


def field(x, y):
    radius = (freq[None, :] * x)**2 + (freq[:, None] * y)**2
    data = np.fft.fft2(rng.standard_normal((size, size)))
    wave = np.fft.ifft2(data * np.exp(-radius * 12)).real
    return (wave-wave.mean())/wave.std()


# Rolled sheet with small pits and hairline scuffs running with the grain.
scale = field(32, 22)*.57 + field(11, 8)*.28 + field(2, 2)*.15
polish = field(58, 1.2)*.36 + field(8, 1.6)*.24 + scale
pits = np.clip(field(1.6, 1.6)*.6 + scale*.55 - 1.14, 0, 1)
scratches = np.clip(field(29, .8)*.65 - 1.34, 0, 1)
relief = polish*.56 - pits*2 - scratches*1.7
dx, dy = [np.roll(relief, 1, axis)-np.roll(relief, -1, axis) for axis in (1, 0)]
data = np.stack([.52+polish*.19-pits*.3+scratches*.54, .5+dx*.15, .5+dy*.15,
                 .3+scale*.32+pits*.42], axis=-1)
Image.fromarray(np.rint(np.clip(data, 0, 1)*255).astype('uint8')).save("art/rolled_steel.png")
