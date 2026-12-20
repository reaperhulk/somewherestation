"""Two Postmarks, a guitar and cornet two-step for the Canyon Mail."""
import subprocess
import numpy as np
import instruments as band

band.SIZE = round(29.5 * band.RATE)
band.mix = np.zeros((band.SIZE, 2))
# Four short subdivisions per bar. Guitar calls across the creek.
# The band takes the same figure up a fifth on the run into the cut.
chords = {"D": (38, 54, 57), "G": (43, 55, 59), "A": (45, 52, 61),
          "b": (47, 54, 62), "e": (40, 55, 59)}
bars = [
    ("D", 62, 66, 69, 66), ("G", 67, 71, 69, 67), ("A", 64, 61, 62, 0),
    None,  # Coach and boxcar reach the dock at different times.
    ("D", 66, 69, 74, 0), ("b", 71, 69, 66, 62),
    ("G", 67, 71, 74, 71), ("A", 73, 76, 74, 73),
    ("b", 74, 0, 71, 69), ("A", 64, 66, 69, 0),
    ("D", 62, 0, 0, 0), None,  # The lift bell.
    ("G", 71, 74, 76, 74), ("e", 71, 67, 64, 0),
    ("A", 69, 67, 66, 64), ("D", 62, 0, 0, 0),
]
for bar, part in enumerate(bars):
    if not part:
        continue
    start = .12 + 1.8 * bar
    chord, *line = part
    bass, middle, high = chords[chord]
    band.play(start, bass, .76, .35, -.36, "guitar")
    if bar == 10:
        band.play(start+.04, 66, .47, .32, .22, "guitar")
        continue
    if bar == 15:
        for j, key in enumerate([50, 54, 57, 62]):
            band.play(start+.054*(j+1), key, 1.51, .28, -.25, "guitar")
        band.cornet(start+.105, 74, 1.34, .28, .122)
        continue
    for tick, key in enumerate(line):
        at = start+.45*tick
        if tick%2:
            band.play(at, middle, .24, .18, -.36, "guitar")
            band.play(at+.021, high, .27, .15, -.36, "guitar")
        elif tick:
            band.play(at, bass+7, .35, .24, -.34, "guitar")
        if not key:
            continue
        held = tick<3 and not line[tick+1]
        if bar in (6, 7, 8, 9, 12, 14):
            band.cornet(at+.03, key, .66 if held else .32, .31, .131)
            if tick in (0, 2):
                band.play(at+.204, key-12, .22, .22, -.51, "hammer")
        else:
            band.play(at+.027, key, .68 if held else .36, .43, .23, "guitar")
band.save("postmarks")
data = subprocess.check_output(["ffmpeg", "-v", "error", "-i", "audio/postmarks.ogg", "-f", "f32le", "-"])
decoded = np.frombuffer(data, "<f4").reshape(-1, 2)
assert len(decoded) == band.SIZE and abs(decoded).max() < .96
for start, end in [(5.7, 7.1), (19.8, 21.2)]:
    assert abs(decoded[round(start*band.RATE):round(end*band.RATE)]).max() < .01
