"""Around the Bend, a two-part air in 6/8 for the Juniper excursion."""
import numpy as np
import instruments as band

band.SIZE = 26 * band.RATE
band.mix = np.zeros((band.SIZE, 2))
pulse = 1.6 / 6
# Guitar bass and two open strings, followed by (eighth, pitch, duration).
# A held dominant settles into the arrival bell at 8.74 s. The high
# strings answer while the coach waits. Leave the second bell clear.
score = [
    ((38,50,57), [(2,62,1), (3,66,2), (5,69,1)]),
    ((43,50,59), [(0,71,3), (3,69,1), (4,67,2)]),
    ((38,54,57), [(0,66,2), (2,62,1), (3,64,2), (5,66,1)]),
    ((40,52,55), [(0,67,4), (4,66,1), (5,64,1)]),
    ((45,52,61), [(0,61,2), (2,64,1), (3,69,3)]),
    ((38,50,57), [(0,66,2)]),
    ((43,50,59), [(0,67,2), (3,71,2)]),
    ((45,52,61), [(3,64,2), (5,61,1)]),
    ((38,50,57), [(0,62,2), (2,66,1), (3,69,2), (5,73,1)]),
    ((43,50,59), [(0,74,3), (3,71,2), (5,67,1)]),
    ((42,54,57), [(0,69,2), (2,66,1), (3,62,3)]),
    ((40,52,55), [(0,64,4), (4,66,1), (5,67,1)]),
    ((43,50,59), [(0,71,2), (2,69,1), (3,67,2), (5,64,1)]),
    ((45,52,61), [(0,66,2), (2,64,1), (3,61,2), (5,57,1)]),
    ((38,54,57), [(0,62,4), (4,66,1), (5,64,1)]),
    ((38,50,57), [(0,62,5)]),
]
for bar, ((bass, inner, top), melody) in enumerate(score):
    start = .08 + bar*6*pulse
    if bar not in (6, 7):
        band.play(start, bass, 1.12, .32, -.26, "guitar")
        picking = [inner, top, bass+12, top, inner] if bar not in (5, 15) else [top]
        for i, note in enumerate(picking, 1):
            band.play(start+i*pulse, note, .53, .17, -.33, "guitar")
    for tick, note, duration in melody:
        at = start+tick*pulse+.016
        if bar in (0, 5, 6, 7, 15):
            band.play(at, note, duration*pulse, .28, .37, "hammer")
        else:
            band.play(at, note, duration*pulse-.065, .135, .24, "flute")
    if bar in (8, 9, 11, 12, 14):
        band.play(start+.036, inner+12, .77, .15, -.52, "hammer")
        band.play(start+.84, top+12, .68, .14, -.52, "hammer")
band.save("juniper")
