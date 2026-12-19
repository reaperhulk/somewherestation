"""Shared stereo instruments for the specials and lantern show."""
from pathlib import Path
import subprocess
import numpy as np

RATE = 32000
SIZE = RATE * 16
TAU = np.pi * 2
rng = np.random.default_rng(1887)
mix = np.zeros((SIZE, 2))


def play(at, key, length, volume, pan, voice):
    """A slight spread between players. Leave space for the exhaust in the center."""
    first = max(0, round((at + rng.uniform(-.009, .012)) * RATE))
    t = np.arange(min(SIZE - first, round((length + .38) * RATE))) / RATE
    f = 440 * 2 ** ((key - 69 + rng.uniform(-.028, .028)) / 12)
    p = TAU * f * t
    if voice in ("guitar", "hammer"):
        # A stiff string stretches the upper partials. Harder hammers excite
        # a second, slightly sharp course and ring longer than a fingertip.
        hammer = voice == "hammer"
        tone = np.zeros_like(t)
        for n in range(1, 12):
            phase = n * p * (1 + .000034 * n * n)
            motion = np.sin(phase)
            if hammer:
                motion = .61 * motion + .39 * np.sin(phase * 1.003)
            strength = np.sin(2.3 * n) / n ** (1.14 if hammer else 1.32)
            tone += strength * motion * np.exp(-(1.68 + .55 * n) * t)
        tone += .031 * rng.normal(size=len(t)) * np.exp(-115 * t)
        attack = 210
    else:
        vibrato = .00012 * np.minimum(1, 3*t) * np.sin(31*t)
        p += TAU * f * (vibrato + .0013 * np.exp(-29*t))
        if voice == "flute":
            tone = np.sin(p) + .16*np.sin(2*p) + .043*np.sin(3*p)
            tone += .011 * rng.normal(size=len(t)) * (1 + np.exp(-17*t))
            attack = 26
        else:
            tone = np.sin(p) + .41*np.sin(2*p) + .17*np.sin(3*p) + .082*np.sin(4*p)
            tone *= .84 + .16*np.sin(np.pi * np.minimum(t / length, 1))
            attack = 16
    env = (1 - np.exp(-attack*t)) * np.exp(-17*np.maximum(0, t-length))
    mix[first:first+len(t)] += (tone*env*volume)[:, None] * np.sqrt([1-pan, 1+pan])


def save(name):
    # Early reflections from the timber platform, then a softer stereo tail.
    for seconds, gain in ((.037,.14), (.064,.11), (.103,.09), (.183,.07), (.269,.045)):
        n = round(RATE*seconds)
        mix[n:] += mix[:-n, ::-1]*gain
    time = np.arange(SIZE)/RATE
    mix[:] *= (np.minimum(1, time/1.65)*np.minimum(1, (SIZE/RATE-time)/.84))[:, None]
    mix[:] *= .118/np.sqrt(np.mean(mix**2))
    print(name, "peak", abs(mix).max())
    assert abs(mix).max() < .94
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(RATE),
                    "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", "4",
                    "-fflags", "+bitexact", str(Path("audio")/(name+".ogg"))],
                   input=mix.astype("<f4").tobytes(), check=True)
    mix.fill(0)


def cornet(at, key, duration, pan, gain):
    start = round(at * RATE)
    t = np.arange(round((duration+.25)*RATE))/RATE
    freq = 440 * 2**((key-69)/12)
    phase = TAU * freq * (t+.00054*np.exp(-40*t)+.00013*np.sin(32*t)*np.minimum(t*3,1))
    attack = 1-np.exp(-53*t)
    breath = attack*np.exp(-25*np.maximum(0,t-duration))*(1-.21*t)
    tone = sum(np.sin(n*phase)*(breath**(.19*n))/n**1.14 for n in range(1,9))
    mix[start:start+len(t)] += (gain*tone*breath)[:,None]*np.sqrt([1-pan,1+pan])
