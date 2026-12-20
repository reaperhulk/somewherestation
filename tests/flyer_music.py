"""A Pocketful of Seeds, a 6/8 air for the Orchard Flyer."""
import subprocess
import numpy as np
import instruments as band

band.SIZE = round(29.5 * band.RATE)
band.mix = np.zeros((band.SIZE, 2))
chords = {"G": (43, 59, 62), "C": (48, 55, 64), "D": (50, 57, 66),
          "e": (40, 55, 59), "a": (45, 60, 64)}
# The clinic's rising phrase returns inverted in the school flute.
# Rest for both platform bells, whichever car leads.
bars = [
    ("G", 67, 0, 69, 71, 74, 0), ("C", 76, 0, 74, 72, 0, 67),
    ("D", 69, 71, 72, 69, 0, 66), ("G", 67),
    None,
    ("e", 64, 0, 67, 71, 0, 69), ("a", 69, 0, 71, 72, 76, 0),
    ("D", 74, 0, 72, 69, 66, 0), ("G", 74, 0, 72, 71, 67, 0),
    ("C", 64, 67, 69, 72, 0, 71), ("D", 69),
    None, None,
    ("G", 74, 0, 72, 71, 67, 0), ("D", 69, 71, 72, 69, 0, 66),
    ("G", 67),
]
for bar, part in enumerate(bars):
    if not part:
        continue
    start = .14 + bar*1.8
    chord, *line = part
    bass, middle, high = chords[chord]
    for tick, pitch in enumerate(line):
        at = start + tick*.3
        band.play(at, (bass, middle, high, bass+7, high, middle)[tick],
                  .56 if tick%3 == 0 else .32, .32 if tick%3 == 0 else .19, -.33, "guitar")
        if not pitch:
            continue
        length = .49 if tick+1 < len(line) and not line[tick+1] else .225
        if len(line) == 1:
            length = 1.36 if bar == 15 else .71
            band.play(at+.054, high, length, .28, -.2, "guitar")
        if bar < 8:
            band.cornet(at+.023, pitch, length, .28, .138)
        else:
            band.play(at+.017, pitch, length, .143, .32, "flute")
            if bar >= 13 and tick%3 == 0:
                band.cornet(at+.035, pitch-12, length, -.14, .111)
band.save("flyer")
data = subprocess.check_output(["ffmpeg", "-v", "error", "-i", "audio/flyer.ogg", "-f", "f32le", "-"])
decoded = np.frombuffer(data, "<f4").reshape(-1, 2)
assert len(decoded) == band.SIZE and abs(decoded).max() < .96
for start, end in [(7.45, 8.6), (21., 22.5)]:
    assert abs(decoded[round(start*band.RATE):round(end*band.RATE)]).max() < .01
