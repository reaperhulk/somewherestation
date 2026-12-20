"""Sun on the Wall. Luis takes the planting chart up to the clinic in 3/4."""
import subprocess
import numpy as np
import instruments as band

band.SIZE = round(29.5 * band.RATE)
band.mix = np.zeros((band.SIZE, 2))
# The melody descends one step for each mark on the wall. The cornet
# turns it back up, stretching the last three marks across the cadence.
chords = {"D": (38, 57, 62, 66), "G": (43, 55, 59, 62), "A": (45, 55, 61, 64),
          "b": (47, 54, 59, 62), "e": (40, 55, 59, 64)}
# Eighth notes. A zero extends the previous note.
bars = [
    ("D", 78, 0, 76, 74, 69, 0), ("G", 71, 0, 74, 0, 67, 71),
    ("A", 73, 0, 71, 69, 67, 0), ("D", 66, 0, 0), None,
    ("b", 66, 69, 71, 0, 74, 0), ("G", 71, 0, 67, 0, 69, 71),
    ("e", 76, 0, 74, 71, 67, 0), ("A", 69, 0, 0, 64, 66, 67),
    ("D", 69, 0, 74, 0, 73, 71), ("A", 69, 0, 0), None, None,
    ("G", 67, 0, 69, 71, 74, 0), ("A", 73, 0, 71, 69, 76, 0),
    ("D", 74, 0, 0, 0, 0),
]
for bar, phrase in enumerate(bars):
    if not phrase:
        continue
    at = .14 + 1.8*bar
    chord, *line = phrase
    bass, low, mid, high = chords[chord]
    band.play(at, bass, .69, .34, -.24, "guitar")
    for beat in range(0, len(line), 2):
        if beat and bar != 15:
            band.play(at+.3*beat, low, .34, .17, -.34, "guitar")
            band.play(at+.3*beat+.025, mid, .3, .16, -.32, "guitar")
        if bar in (0, 1, 2, 6, 7, 9, 13, 14):
            band.play(at+.3*beat+.31, (mid, high, low)[beat//2], .38, .18, .51, "hammer")
    for tick, note in enumerate(line):
        if not note:
            continue
        end = next((j for j in range(tick+1, len(line)) if line[j]), len(line))
        length = (end-tick)*.3-.073
        when = at+.3*tick
        if bar < 5 or bar in (7, 8, 13):
            band.play(when+.025, note, length, .15, .23, "flute")
        else:
            band.cornet(when+.018, note-12, length, -.16, .15)
    if bar >= 14:
        band.play(at+.04, 76 if bar == 14 else 78, 1.33, .104, .32, "flute")
band.save("sun_wall")
data = subprocess.check_output(["ffmpeg", "-v", "error", "-i", "audio/sun_wall.ogg", "-f", "f32le", "-"])
decoded = np.frombuffer(data, "<f4").reshape(-1, 2)
assert len(decoded) == band.SIZE and abs(decoded).max() < .96
for start, end in [(7.45, 8.6), (21., 22.5)]:
    assert abs(decoded[round(start*band.RATE):round(end*band.RATE)]).max() < .01
