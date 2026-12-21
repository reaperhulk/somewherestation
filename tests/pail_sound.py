"""Generate the short stream and last drops for Elena's cedar measures."""
import math
import random
import struct
import wave
from pathlib import Path

rng = random.Random(1887)
rate = 44100
samples = [0.] * int(.64 * rate)


def drop(start, pitch, gain, decay):
    # Bubbles ring higher as they collapse. Keep the first milliseconds soft.
    offset = round(rate * start)
    for i in range(min(round(rate * decay * 7), len(samples) - offset)):
        t = i / rate
        phase = math.tau * pitch * t * (1 + .12 * t / decay)
        envelope = min(1., t * 2700) * math.exp(-t / decay)
        samples[offset + i] += gain * envelope * math.sin(phase)


for _ in range(630):
    t = rng.uniform(.012, .44)
    f = 300 * 2 ** rng.uniform(0., 4.2)
    weight = min(1., t * 19, (.46 - t) * 17)
    drop(t, f, weight * (700 / f) ** .24, rng.uniform(.003, .012))
for i in range(15):
    drop(.03 * i, 180 + i * 4, .55, .032)
for t, f in ((.428, 692), (.479, 980), (.548, 1480)):
    drop(t, f, .94, .011)

scale = 23500 / max(map(abs, samples))
with wave.open(str(Path(__file__).parent.parent / 'audio/pail.wav'), 'wb') as output:
    output.setparams((1, 2, rate, 0, 'NONE', ''))
    output.writeframes(b''.join(struct.pack('<h', round(v * scale)) for v in samples))
