"""Through the Cottonwoods. A fingerpicked porch tune in sixteen bars of 6/8."""
import subprocess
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

# Passengers. A second breath under the melody, resting whenever
# the flute takes a long note. Leave a gap at each end of the bellows.
answers = [
    (57,54), (55,59), (54,57), (57,55),
    (54,59), (59,55), (55,52), (52,57),
    (57,54), (54,57), (59,55), (57,61),
    (59,54), (55,59), (57,55), (54,50)]
for bar, pair in enumerate(answers):
    base = bar*3 + .09
    band.play(base+.48, pair[0], .81, .23, -.23, "reed")
    band.play(base+1.51, pair[1], 1.03 if bar < 15 else .68, .19, -.23, "reed")
band.save("porch_reed")

# Freight. Thumbed bass on the two strong beats, with a walk into
# the next chord at the ends of phrases.
for bar, chord in enumerate(chords):
    base = bar*3 + .04
    band.play(base, chord[0]-12, 1.16, .46, .04, "guitar")
    if bar == 15:
        break
    band.play(base+1.5, chord[1]-12, .76, .35, .04, "guitar")
    if bar in (3, 7, 11, 14):
        band.play(base+2.5, chords[bar+1][0]-10, .37, .27, .04, "guitar")
band.save("porch_bass")

# Tender. Dulcimer droplets, with the two mallets trading places.
for bar, chord in enumerate(chords):
    pattern = [(1,2), (2,3), (4,2), (5,1)] if bar%2 else [(0,1),(2,2),(3,3),(5,2)]
    if bar == 15:
        pattern = [(0,2),(1,3)]
    for tick, index in pattern:
        band.play(bar*3+.07+tick*.5, chord[index]+12, .84,
                  .17 if tick in (2,4) else .16, .32, "hammer")
band.save("porch_drops")

# Verify all eight combinations after decoding, including the quiet
# opening duet and a train prepared in a different order.

def decode(name):
    data = subprocess.check_output(["ffmpeg", "-v", "error", "-i", "audio/"+name+".ogg",
                                    "-f", "f32le", "-"])
    audio = np.frombuffer(data, dtype="<f4")
    assert audio.size == band.SIZE * 2
    return audio

base = decode("porch")
parts = [decode("porch_"+name) * 10**(gain/20) for name, gain in
         (("reed", -10), ("bass", -8), ("drops", -12))]
for mask in range(8):
    mix = base + sum(part for i, part in enumerate(parts) if mask & (1 << i))
    print(mask, "peak", abs(mix).max(), "rms", np.mean(mix**2)**.5)
    assert abs(mix).max() < 1
