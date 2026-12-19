"""Nine Miles Home. Four parts in G for the first nine stamps."""
import subprocess
import numpy as np
import instruments as band

band.SIZE = 14 * band.RATE
band.mix = np.zeros((band.SIZE, 2))
# Eight bars in 3/4. The engine has two seconds for the opening call.
# Sustain the fourth bar through the half-hour bell. Resolve before
# the last wheel joint, with room for the returning station chime.
beat = .47
start = 2.08
chords = [
    (43,50,55,59), (40,47,55,59), (48,52,55,60), (38,45,54,60),
    (43,50,55,59), (48,52,55,60), (38,45,54,60), (43,50,55,59),
]
# (onset, key, duration) in eighths. Each tune carries the phrase
# alone. The high line moves in the gaps between the lower pickups.
reed = [
    [(0,59,3),(3,57,1),(4,55,2)], [(0,55,2),(2,59,2),(4,64,2)],
    [(0,64,3),(3,62,1),(4,60,2)], [(0,57,4)],
    [(0,59,2),(2,62,3),(5,59,1)], [(0,60,2),(2,59,1),(3,57,1),(4,55,2)],
    [(0,54,3),(3,52,1),(4,54,2)], [(0,55,4)],
]
flute = [
    [(1,62,1),(2,67,2),(4,71,2)], [(0,71,3),(3,69,1),(4,67,2)],
    [(0,67,2),(2,69,2),(4,72,2)], [(0,69,2),(2,66,3)],
    [(0,67,4),(4,62,2)], [(0,64,3),(3,67,1),(4,72,2)],
    [(0,69,2),(2,66,2),(4,62,2)], [(0,67,4)],
]
strings = [
    [(0,74,2),(2,71,1),(3,74,1),(4,79,2)], [(0,76,2),(2,71,2),(4,67,2)],
    [(0,72,3),(3,76,1),(4,79,2)], [(0,78,4)],
    [(0,79,2),(2,74,1),(3,71,1),(4,67,2)], [(0,72,2),(2,76,2),(4,79,2)],
    [(0,78,2),(2,76,1),(3,74,1),(4,72,2)], [(0,71,2),(2,67,3)],
]

parts = []


def take():
    parts.append(band.mix.copy()/np.sqrt(np.mean(band.mix**2)))
    band.mix.fill(0)


for bar, (bass, fifth, third, top) in enumerate(chords):
    at = start+bar*3*beat
    band.play(at, bass, 1.12, .37, -.15, "guitar")
    for offset, key, strength in [(0, fifth, .19), (.5, third, .23), (1, top, .26),
                                  (1.5, fifth, .17), (2, third, .22), (2.04, top, .16)]:
        if bar in (3, 7) and offset > 1: continue
        band.play(at+offset*beat+.021, key, .46, strength, -.24, "guitar")
take()

for name, tune, pan in [("reed", reed, -.35), ("flute", flute, .31), ("hammer", strings, .09)]:
    for bar, line in enumerate(tune):
        for onset, key, length in line:
            at = start+(bar*3+onset*.5)*beat+.036
            band.play(at, key, length*beat*.5-.044, .94 if onset==0 else .76, pan, name)
    take()

# Mix before compression. The three bits match the town order in Godot.
# One decoder per train, even on a duet or on the ninth stamp.
for mask in range(1, 8):
    band.mix[:] = parts[0]
    for town, gain in enumerate((-2, -2, -4)):
        if mask & (1 << town):
            band.mix += parts[town+1]*10**(gain/20)
    band.save(f"town_{mask}")
    data = subprocess.check_output(["ffmpeg", "-v", "error", "-i", f"audio/town_{mask}.ogg",
                                    "-f", "f32le", "-"])
    audio = np.frombuffer(data, "<f4").reshape(-1, 2)
    assert audio.shape == band.mix.shape and np.max(abs(audio[:2*band.RATE])) < .001
    peak = np.max(abs(audio))
    rms = np.sqrt(np.mean(audio**2))
    print(mask, "decoded peak", round(float(peak), 3), "rms", round(float(rms), 3))
    assert peak < .96 and .11 < rms < .126
