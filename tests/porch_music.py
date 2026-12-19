"""Through the Cottonwoods. A fingerpicked porch tune in sixteen bars of 6/8."""
import numpy as np
import instruments as band

band.SIZE = 48 * band.RATE
band.mix = np.zeros((band.SIZE, 2))
# Open D, G, B minor and A shapes. Keep an open A ringing across changes.
chords = [(38,45,54,57), (43,50,55,59), (38,45,54,57), (45,52,55,61),
          (47,54,59,62), (43,50,55,59), (40,47,55,62), (45,52,57,61),
          (38,45,54,57), (42,49,54,57), (43,50,55,59), (45,52,55,61),
          (47,54,59,62), (43,50,55,59), (45,52,55,61), (38,45,54,62)]
# Eighth-note offset, pitch and duration. The second player answers the
# opening guitar phrase a fourth up, then leaves the last chord alone.
tune = [
    [(1,62,2),(3,66,1),(4,69,2)], [(0,71,3),(4,67,1),(5,66,1)],
    [(0,64,1),(1,62,3),(5,57,1)], [(0,61,3),(3,64,2)],
    [(1,66,1),(2,69,1),(3,71,2)], [(0,74,2),(2,71,1),(3,67,2)],
    [(0,64,3),(3,62,1),(4,59,1)], [(0,61,1),(1,64,1),(2,69,3)],
    [(1,69,2),(3,66,1),(4,62,2)], [(0,61,2),(2,62,1),(3,66,2)],
    [(0,67,2),(2,71,1),(3,74,2)], [(0,73,1),(1,71,1),(2,69,3)],
    [(0,66,2),(3,62,1),(4,59,2)], [(0,62,2),(3,67,1),(4,66,1)],
    [(0,64,3),(3,61,2)], [(0,62,4)]]
for bar, chord in enumerate(chords):
    base = bar*3 + .06
    for tick, index in enumerate(([0,2,3,1,3,2], [0,3,2,1,2,3])[bar%2]):
        if bar == 15 and tick >= 3:
            break
        band.play(base+tick*.5, chord[index], 1.32, .34 if tick%3==0 else .21, -.42, "guitar")
    for tick, key, beats in tune[bar]:
        flute = 4 <= bar < 8 or 10 <= bar < 14
        band.play(base+tick*.5+.028, key, beats*.47, .125 if flute else .42,
                  .36, "flute" if flute else "guitar")
band.save("porch")
