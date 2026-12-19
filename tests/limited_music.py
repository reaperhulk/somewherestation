"""The Valley Limited. A 24-bar relay in G, quarter note = 75."""
import numpy as np
import instruments as band

band.SIZE = 39*band.RATE
band.mix = np.zeros((band.SIZE, 2))
# Two beats, four eighth notes over 1.6 s per measure.
chords = {
    "G": (43,55,59,62), "D": (38,54,57,62), "C": (48,55,60,64),
    "E": (40,52,55,59), "A": (45,52,57,60),
}
changes = "GCGD" "GCDG" "ECAD" "GCGD" "ECAD" "GCDG"
melody = [
    [59,62,67,69], [72,71,67,64], [62,59,55,59], [57,62],
    [], [60,64,67], [69,66,62,57], [59,62,67],
    [64,67,71,74], [72,71,67,64], [69,72,76,72], [74,69,66],
    [71,74,79,81], [84,83,79,76], [74,71,67,71], [69,74,78],
    [79,76,71,67], [72,76,79,76], [72,69,64], [],
    [], [64,67,72,71], [69,66,62,66], [67],
]
for i,notes in enumerate(melody):
    at = .22 + i*1.6
    bass, *chord = chords[changes[i]]
    if i not in (4, 19):
        for beat in range(2 if i != 23 else 1):
            t = at+.8*beat
            band.play(t,bass if not beat else chord[0],.52,.34,-.17,"guitar")
            for j,key in enumerate(chord):
                band.play(t+.36+j*.023,key,.35,.13,-.19,"guitar")
    for j,key in enumerate(notes):
        hold = 1.18 if i==23 else .54 if j==len(notes)-1 and j<3 else .28
        lead = "harmonica" if i<8 or (8<=i<12 and i%2==0) else "flute"
        pan = -.39 if lead=="harmonica" else .38
        band.play(at+.4*j,key,hold,.146,pan,lead)
        if i>=21 or (12<=i<18 and j%2==0):
            band.play(at+.4*j+.02,key-12,hold,.079,-.4,"harmonica")
band.save("limited")
