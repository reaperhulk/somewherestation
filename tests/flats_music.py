"""Creek and Spout, a 6/8 ride with a rest at the Cider Flats tank."""
import numpy as np
import instruments as band

band.SIZE = round(36.6*band.RATE)
band.mix = np.zeros((band.SIZE,2))
# D mixolydian. Start each half of the ride on the same picking figure.
chords = {
    "D": (38,45,54,57,62),
    "G": (43,50,55,59,62),
    "C": (36,43,52,55,60),
    "A": (45,52,55,57,61),
    "B": (35,42,50,54,59),
}
# A negative pitch is the little hammered response from across the creek.
bars = [
    ("D", [0,0,-69,-74,0,-76]),
    ("D", [78,0,76,74,0,69]),
    ("G", [71,74,0,79,0,78]),
    ("D", [76,74,0,-69,-66,-62]),
    ("C", [72,0,74,76,0,79]),
    ("G", [83,81,79,74,0,71]),
    ("A", [76,0,73,69,-73,-76]),
    ("D", [74,0,0,0,0,0]),
    (None, []),
    ("D", [0,0,0,-62,-66,-69]),
    ("G", [71,0,74,79,0,81]),
    ("D", [78,76,74,-78,0,-76]),
    ("B", [71,0,69,66,0,71]),
    ("C", [72,76,79,0,76,72]),
    ("A", [73,0,76,81,0,0]),
    ("G", [0,0,0,-71,-74,-79]),
    ("A", [76,78,76,73,0,69]),
    ("D", [74,0,0,0,0,0]),
]
for i, (chord, notes) in enumerate(bars):
    if chord is None:
        continue
    start = 2*i + .065
    for j, degree in enumerate((0,2,4,1,3,2)):
        if i==7 and j>1 or i==9 and j<3 or i==17 and j>3:
            continue
        band.play(start+j/3, chords[chord][degree], .69 if j%3==0 else .38,
                  .30 if j%3==0 else .2, -.31, "guitar")
    for j, pitch in enumerate(notes):
        if not pitch:
            continue
        at = start+j/3
        if pitch<0:
            band.play(at,-pitch,.52,.14,.38,"hammer")
        else:
            span = next((k-j for k in range(j+1,6) if notes[k]),6-j)
            band.play(at,pitch,span*.30,.155,.1,"flute")
    if i in (1,3,5,10,12,14,17):
        band.play(start+.36,chords[chord][4],.8,.091,.42,"hammer")
band.save("flats")
