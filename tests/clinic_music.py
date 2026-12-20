"""Window Light, a cradle song for the clinic at Silver Bend."""
import subprocess
import numpy as np
import instruments as band

band.SIZE = 17 * band.RATE
band.mix = np.zeros((band.SIZE, 2))

# Six eighths to a bar, with the low thumb rocking against the open A.
# The reply starts after the later freight bell and settles back into D.
bars = [
    ((50,57,62,66), (69, 66, 64)),
    ((47,54,59,62), (62, 66, 69)),
    ((43,50,59,62), (71, 69, 66)),
    ((45,52,57,61), (64, 61, None)),
    ((47,54,59,62), (66, 69, 71)),
    ((43,50,59,62), (74, 71, 69)),
    ((45,52,57,62), (67, 66, 64)),
    ((50,57,62,66), (62, None, None)),
]
for i, (chord, tune) in enumerate(bars):
    start = (.28 if i < 4 else 8.94) + (i % 4)*1.72
    beat = 1.72/6
    for j, string in enumerate([0,1,2,3,2,1]):
        if i in (3,7) and j >= 4:
            break
        band.play(start+j*beat, chord[string], .55 if j==0 else .34,
                  .33 if j%3==0 else .20, -.37, "guitar")
    for j, key in enumerate(tune):
        if key is None:
            continue
        at = start + (0,3,5)[j]*beat
        duration = 1.37 if i==7 else (.76,.46,.19)[j]
        band.play(at, key, duration, .115, .12, "flute")
    # A single felted hammer picks out the upper chord on the return.
    if i >= 4:
        for j in (0,3):
            band.play(start+j*beat+.03, chord[2+j//3]+12, .53, .085, .46, "hammer")
band.save("window_light")

data = subprocess.check_output(["ffmpeg","-v","error","-i","audio/window_light.ogg","-f","f32le","-"])
samples = np.frombuffer(data,"<f4").reshape(-1,2)
assert len(samples)==band.SIZE and abs(samples).max()<.96
quiet = samples[round(7.45*band.RATE):round(8.80*band.RATE)]
print("Bell window peak", abs(quiet).max())
assert abs(quiet).max()<.015
for section in (samples[:7*band.RATE], samples[9*band.RATE:]):
    assert .08 < np.sqrt(np.mean(section**2)) < .16
