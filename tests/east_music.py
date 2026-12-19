"""The Schoolhouse Run. A guitar two-step with flute and hammered strings."""
import numpy as np
import instruments as band

band.SIZE = 26 * band.RATE
band.mix = np.zeros((band.SIZE, 2))
# Two eight-bar strains. Let the bridge clatter through a low answer
# in the second strain, then leave space for the school stop bell.
chords = [(43,55,59,62), (48,55,60,64), (43,55,59,62), (38,54,57,62),
          (40,52,55,59), (48,55,60,64), (38,54,57,60), (43,55,59,62)]
tune = [
    [(1,62,1),(2,67,2),(4,71,3),(7,69,1)],
    [(0,67,3),(3,64,1),(4,60,2),(6,64,2)],
    [(0,62,2),(2,59,1),(3,62,1),(4,67,3)],
    [(0,66,4),(5,62,1),(6,64,1),(7,66,1)],
    [(0,67,3),(3,71,1),(4,74,2),(6,71,2)],
    [(0,72,3),(3,71,1),(4,67,3),(7,64,1)],
    [(0,66,2),(2,69,2),(4,62,3),(7,66,1)],
    [(0,67,5)],
    [(0,71,2),(2,74,2),(4,79,3),(7,78,1)],
    [(0,76,3),(3,72,1),(4,67,4)],
    [(0,71,2),(2,69,2),(4,67,2),(6,62,2)],
    [(0,66,3),(3,64,1),(4,62,3)],
    [(2,59,2),(4,64,3)],
    [(0,67,2),(2,64,1),(3,67,1),(4,72,3)],
    [(0,69,2),(2,66,2),(4,62,2),(6,66,2)],
    [(0,67,6)]
]
for bar, phrase in enumerate(tune):
    bass, low, mid, high = chords[bar % 8]
    start = .1 + bar * 1.6
    if bar not in (11, 12):
        band.play(start, bass, .65, .33, -.22, "guitar")
        for tick, key in enumerate([low, mid, high, bass+7, high, mid, low], 1):
            if bar == 15 and tick > 3:
                break
            band.play(start+tick*.2, key, .38, .155, -.38, "guitar")
    if bar in (2, 5, 7, 13, 15):
        band.play(start+.013, mid+12, .58, .17, -.48, "hammer")
        band.play(start+.42, high+12, .7, .14, -.45, "hammer")
    for tick, key, length in phrase:
        hammer = bar in (0, 1, 8, 9, 11, 12)
        band.play(start+.2*tick+.024, key, length*.2-.061,
                  .26 if hammer else .147, .31, "hammer" if hammer else "flute")
band.save("schoolhouse")
