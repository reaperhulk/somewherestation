"""Brass at Sundown. Regenerate after dock_music.py from the project root."""
from itertools import permutations
import wave
import numpy as np
import instruments as band

# Keep these downbeats in step with BrassRack. Bake the actual strikes
# into the stereo recording so dropped frames never disturb the rhythm.
beat = .52
band.SIZE = 20 * band.RATE
band.mix = np.zeros((band.SIZE, 2))
pipes = []
for i in range(3):
    with wave.open(f"audio/dock_{i}.wav", "rb") as sample:
        assert sample.getframerate() == band.RATE and sample.getnchannels() == 1
        pipes.append(np.frombuffer(sample.readframes(sample.getnframes()), "<i2") / 32768)

# Bass and inner guitar voices. Leave open fifths underneath the brass.
chords = [(38, 50, 57), (43, 55, 59), (47, 54, 62), (45, 52, 61),
          (43, 50, 59), (40, 52, 55), (38, 54, 57), (42, 54, 62),
          (43, 55, 59), (45, 52, 61), (38, 50, 57), (38, 54, 62)]
for a, b, c in permutations(range(3)):
    band.rng = np.random.default_rng(1887)
    for bar, (bass, inner, high) in enumerate(chords):
        start = (1 + bar * 3) * beat
        band.play(start, bass, 1.38, .35, -.38, "guitar")
        for offset in ([.07] if bar == 11 else [beat, 2 * beat]):
            band.play(start + offset, inner, .82, .21, -.33, "guitar")
            band.play(start + offset + .028, high, .79, .17, -.33, "guitar")
    # In the second half the pipes mirror the first phrase. The flute
    # fits the same contour to each new chord, then settles back to D.
    for bar, notes in [(0,(a,b,c)), (2,(b,c,a)), (6,(c,b,a)), (10,(a,b,c))]:
        for tick, pipe in enumerate(notes):
            first = round((1 + 3*bar + tick)*beat*band.RATE)
            band.mix[first:first+len(pipes[pipe])] += pipes[pipe][:,None]*[.37-.04*pipe,.29+.04*pipe]
    for bar, order, scale in [(1,(a,b,c),(59,62,67)), (3,(b,c,a),(61,64,69)),
                              (7,(c,b,a),(62,66,69))]:
        for tick, i in enumerate(order):
            band.play((1 + 3*bar + tick)*beat+.035, scale[i], .43, .121, .35, "flute")
    for tick, key, length in [(12,71,1.4),(13.5,69,.46),(14,67,.88),(15,64,2.25),
                              (24,67,1.7),(26,71,.88),(27,69,1.2),(28.5,64,.45),
                              (29,61,.86),(33,62,2.35)]:
        band.play((1+tick)*beat+.025, key, length*beat, .124, .35, "flute")
    band.save(f"brass_{a}{b}{c}")
